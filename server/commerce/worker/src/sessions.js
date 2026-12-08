import {Buffer} from 'node:buffer';
import {CommerceError} from '../../functions/src/errors.js';

const SESSION_SECONDS = 3600;
const SESSION_PATTERN = /^v1\.([a-f0-9-]{36})\.([0-9]{10})\.([A-Za-z0-9_-]{43})$/;

export function validSessionKey(value) {
  return typeof value === 'string' && /^[A-Za-z0-9_-]{43}$/.test(value) &&
    Buffer.from(value, 'base64url').toString('base64url') === value;
}

export function workerSessions(secret, {now = () => Date.now()} = {}) {
  const encoder = new TextEncoder();
  let key;
  async function getKey() {
    if (!key) {
      key = await crypto.subtle.importKey('raw', Buffer.from(secret, 'base64url'),
        {name: 'HMAC', hash: 'SHA-256'}, false, ['sign', 'verify']);
    }
    return key;
  }

  return {
    async hashAddress(address) {
      if (typeof address !== 'string' || !/^[0-9A-Fa-f:.]{3,45}$/.test(address)) {
        throw new CommerceError('network_identity_unavailable', 503, true);
      }
      const hash = await crypto.subtle.sign('HMAC', await getKey(), encoder.encode(`address:${address}`));
      return Buffer.from(hash).toString('hex');
    },

    async issue() {
      const expiry = Math.floor(now() / 1000) + SESSION_SECONDS;
      const signed = `v1.${crypto.randomUUID()}.${expiry}`;
      const signature = await crypto.subtle.sign('HMAC', await getKey(), encoder.encode(`session:${signed}`));
      return {session_token: `${signed}.${Buffer.from(signature).toString('base64url')}`, expires_in: SESSION_SECONDS};
    },

    async verifyIdToken(token) {
      const match = typeof token === 'string' && SESSION_PATTERN.exec(token);
      const current = Math.floor(now() / 1000);
      if (!match || Number(match[2]) <= current || Number(match[2]) > current + SESSION_SECONDS) {
        throw new CommerceError('unauthenticated', 401);
      }
      const message = encoder.encode(`session:v1.${match[1]}.${match[2]}`);
      const authentic = await crypto.subtle.verify('HMAC', await getKey(), Buffer.from(match[3], 'base64url'), message);
      if (!authentic) throw new CommerceError('unauthenticated', 401);
      return {uid: match[1]};
    },
  };
}
