import {Buffer} from 'node:buffer';
import {ANDROID_PUBLISHER_SCOPE} from '../../functions/src/google-play.js';

const TOKEN_URL = 'https://oauth2.googleapis.com/token';
const KEY_PATTERN = /^-----BEGIN PRIVATE KEY-----\s+([A-Za-z0-9+/=\s]+)-----END PRIVATE KEY-----\s*$/;
const EMAIL_PATTERN = /^[a-z0-9_-]+@[a-z0-9.-]+\.gserviceaccount\.com$/;
let cachedAccessToken;

export function readServiceAccount(value) {
  if (typeof value !== 'string' || value.length > 8192) return null;
  try {
    const credentials = JSON.parse(value);
    if (credentials?.type !== 'service_account' || typeof credentials.client_email !== 'string' ||
        !EMAIL_PATTERN.test(credentials.client_email) || typeof credentials.private_key !== 'string') return null;
    const key = KEY_PATTERN.exec(credentials.private_key);
    return key ? {email: credentials.client_email, key: key[1], raw: value} : null;
  } catch {
    return null;
  }
}

export async function readBoundedJson(body, limit) {
  if (!body) throw new SyntaxError('missing_json');
  const reader = body.getReader();
  const decoder = new TextDecoder('utf-8', {fatal: true});
  let bytes = 0;
  let text = '';
  try {
    while (true) {
      const {value, done} = await reader.read();
      if (done) break;
      bytes += value.length;
      if (bytes > limit) throw new RangeError('json_too_large');
      text += decoder.decode(value, {stream: true});
    }
    return JSON.parse(text + decoder.decode());
  } finally {
    try { await reader.cancel(); } catch { /* The network request can already be closed. */ }
    reader.releaseLock();
  }
}

async function createAssertion(credentials, timestamp) {
  const header = Buffer.from(JSON.stringify({alg: 'RS256', typ: 'JWT'})).toString('base64url');
  const body = Buffer.from(JSON.stringify({iss: credentials.email, scope: ANDROID_PUBLISHER_SCOPE,
    aud: TOKEN_URL, iat: timestamp, exp: timestamp + 300})).toString('base64url');
  const message = `${header}.${body}`;
  const key = await crypto.subtle.importKey('pkcs8', Buffer.from(credentials.key, 'base64'),
    {name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256'}, false, ['sign']);
  const signature = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(message));
  return `${message}.${Buffer.from(signature).toString('base64url')}`;
}

export function publisherAuth(credentials, {fetcher = fetch, now = () => Date.now()} = {}) {
  async function accessToken() {
    const timestamp = Math.floor(now() / 1000);
    if (cachedAccessToken?.credential === credentials.raw && cachedAccessToken.expires > timestamp + 60) {
      return cachedAccessToken.token;
    }
    const assertion = await createAssertion(credentials, timestamp);
    const body = new URLSearchParams({grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion});
    // Keep credentials at the pinned origin. The non-2xx check below rejects redirects.
    const response = await fetcher(TOKEN_URL, {method: 'POST', body, redirect: 'manual',
      signal: AbortSignal.timeout(10000)});
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error('google_oauth_unavailable');
    }
    const token = await readBoundedJson(response.body, 8192);
    if (!token || typeof token.access_token !== 'string' || token.access_token.length > 4096 ||
        !/^[\x21-\x7e]+$/.test(token.access_token) || token.token_type !== 'Bearer' ||
        !Number.isInteger(token.expires_in) || token.expires_in < 1 || token.expires_in > 3600) {
      throw new Error('google_oauth_invalid');
    }
    // Cache resolved primitive credentials only. In-flight I/O stays with its request.
    cachedAccessToken = {credential: credentials.raw, token: token.access_token, expires: timestamp + token.expires_in};
    return token.access_token;
  }

  return {getClient: async () => ({
    async request({method, url, data, timeout}) {
      const parsed = new URL(url);
      if (parsed.origin !== 'https://androidpublisher.googleapis.com' ||
          !parsed.pathname.startsWith('/androidpublisher/v3/applications/') || parsed.search || parsed.hash) {
        throw new Error('google_publisher_origin_invalid');
      }
      const token = await accessToken();
      const response = await fetcher(url, {method, redirect: 'manual', signal: AbortSignal.timeout(timeout),
        headers: {Authorization: `Bearer ${token}`, ...(data === undefined ? {} : {'Content-Type': 'application/json'})},
        ...(data === undefined ? {} : {body: JSON.stringify(data)})});
      if (!response.ok) {
        try { await response.body?.cancel(); } catch { /* Preserve the authoritative Google status. */ }
        const error = new Error('google_publisher_unavailable');
        error.response = {status: response.status};
        throw error;
      }
      if (method === 'POST') {
        await response.body?.cancel();
        return {data: null};
      }
      return {data: await readBoundedJson(response.body, 65536)};
    },
  })};
}
