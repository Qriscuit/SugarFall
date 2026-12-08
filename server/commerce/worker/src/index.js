import {CommerceError} from '../../functions/src/errors.js';
import {GooglePlay} from '../../functions/src/google-play.js';
import {createCommerceService, validateRequest} from '../../functions/src/service.js';
import {D1CommerceStore} from './d1-store.js';
import {publisherAuth, readBoundedJson, readServiceAccount} from './google-auth.js';
import {validSessionKey, workerSessions} from './sessions.js';

const MAX_BODY_BYTES = 8192;
const TOKEN_PATTERN = /^Bearer [A-Za-z0-9._-]{1,256}$/;
const ROUTES = new Map([['/healthz', 'GET'], ['/v1/session', 'POST'], ['/v1/verify-purchase', 'POST']]);

async function readBody(request) {
  if (!/^application\/json(?:\s*;|$)/i.test(request.headers.get('content-type') || '')) {
    throw new CommerceError('json_required', 415);
  }
  if (Number(request.headers.get('content-length') || 0) > MAX_BODY_BYTES) {
    throw new CommerceError('request_too_large', 413);
  }
  try {
    return await readBoundedJson(request.body, MAX_BODY_BYTES);
  } catch (error) {
    if (error instanceof RangeError) throw new CommerceError('request_too_large', 413);
    throw new CommerceError('invalid_request');
  }
}

function getConfiguration(env) {
  const credentials = readServiceAccount(env.GOOGLE_SERVICE_ACCOUNT);
  const testSetting = env.COMMERCE_ALLOW_TEST_PURCHASES;
  if (!env.COMMERCE_DB?.prepare || !env.COMMERCE_DB?.batch || !credentials ||
      !validSessionKey(env.COMMERCE_SESSION_KEY) || ![undefined, 'false', 'true'].includes(testSetting)) return null;
  return {credentials, allowTestPurchases: testSetting === 'true'};
}

export function createWorker({fetcher = fetch, now = () => Date.now(), logFailure = console.warn} = {}) {
  return {
    async fetch(request, env) {
      const id = crypto.randomUUID();
      const url = new URL(request.url);
      const headers = new Headers({'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'X-Request-Id': id});
      const respond = (body, status = 200) => Response.json(body, {status, headers});
      let upstream;
      const fetchGoogle = async (target, options) => {
        upstream = {upstream_service: target === 'https://oauth2.googleapis.com/token' ? 'google_oauth' : 'google_play'};
        const response = await fetcher(target, options);
        upstream.upstream_status = response.status;
        return response;
      };
      try {
        const method = ROUTES.get(url.pathname);
        if (!method || url.search || url.hash) throw new CommerceError('not_found', 404);
        if (url.protocol !== 'https:') throw new CommerceError('https_required', 400);
        if (request.method !== method) {
          headers.set('Allow', method);
          throw new CommerceError('method_not_allowed', 405);
        }

        const config = getConfiguration(env);
        if (url.pathname === '/healthz') {
          let ready = false;
          if (config) {
            try { ready = await new D1CommerceStore(env.COMMERCE_DB).checkSchema(); }
            catch { /* Do not expose database diagnostics on the public health endpoint. */ }
          }
          return respond({ready}, ready ? 200 : 503);
        }
        if (!config) throw new CommerceError('verification_unavailable', 503, true);

        const body = await readBody(request);
        const sessions = workerSessions(env.COMMERCE_SESSION_KEY, {now});
        const store = new D1CommerceStore(env.COMMERCE_DB);
        const address = request.headers.get('CF-Connecting-IP');
        if (url.pathname === '/v1/session') {
          if (!body || typeof body !== 'object' || Array.isArray(body) || Object.keys(body).length) {
            throw new CommerceError('invalid_request');
          }
          await store.limitBucket(`issue-ip:${await sessions.hashAddress(address)}`, 30, now());
          return respond(await sessions.issue());
        }

        const authorization = request.headers.get('authorization');
        if (!authorization || !TOKEN_PATTERN.test(authorization)) throw new CommerceError('unauthenticated', 401);
        const verifiedSession = await sessions.verifyIdToken(authorization.slice(7));
        validateRequest(body);
        await store.limitBucket(`verify-ip:${await sessions.hashAddress(address)}`, 120, now());

        const service = createCommerceService({auth: {verifyIdToken: async () => verifiedSession}, store,
          play: new GooglePlay(publisherAuth(config.credentials, {fetcher: fetchGoogle, now})),
          allowTestPurchases: config.allowTestPurchases, now});
        return respond(await service(authorization, body));
      } catch (error) {
        const safe = error instanceof CommerceError ? error : new CommerceError('verification_unavailable', 503, true);
        if (safe.status >= 500) logFailure({request_id: id, code: safe.code, ...upstream});
        if (safe.retryable) headers.set('Retry-After', safe.status === 429 ? '60' : '5');
        return respond({verified: false, acknowledged: false, purchase_state: safe.purchaseState,
          error: safe.code, retryable: safe.retryable, request_id: id}, safe.status);
      }
    },

    async scheduled(_controller, env) {
      try { await new D1CommerceStore(env.COMMERCE_DB).cleanup(now()); }
      catch { logFailure({code: 'commerce_cleanup_failed'}); }
    },
  };
}

export default createWorker();
