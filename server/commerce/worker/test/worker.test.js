import assert from 'node:assert/strict';
import {generateKeyPairSync, randomBytes} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {DatabaseSync} from 'node:sqlite';
import test from 'node:test';
import {hashToken, PACKAGE} from '../../functions/src/service.js';
import {D1CommerceStore} from '../src/d1-store.js';
import {createWorker} from '../src/index.js';

const migration = readFileSync(new URL('../migrations/0001_commerce.sql', import.meta.url), 'utf8');
const request = {package_name: PACKAGE, product_id: 'sugarfall_bakery_ability', purchase_token: 'sample_token'};
const {privateKey, publicKey} = generateKeyPairSync('rsa', {modulusLength: 2048});
const credentials = JSON.stringify({type: 'service_account', client_email: 'verifier@demo.iam.gserviceaccount.com',
  private_key: privateKey.export({type: 'pkcs8', format: 'pem'})});
const initialTime = Date.parse('2026-12-05T02:00:00Z');

function makeDatabase(t, migrate = true) {
  const sqlite = new DatabaseSync(':memory:');
  t.after(() => sqlite.close());
  if (migrate) sqlite.exec(migration);
  const prepare = sql => ({
    bind(...args) {
      return {
        run() { return {meta: sqlite.prepare(sql).run(...args)}; },
        first() { return sqlite.prepare(sql).get(...args) || null; },
      };
    },
    first() { return sqlite.prepare(sql).get() || null; },
  });
  return {
    sqlite, prepare,
    async batch(statements) {
      sqlite.exec('BEGIN');
      try {
        const results = statements.map(statement => statement.run());
        sqlite.exec('COMMIT');
        return results;
      } catch (error) {
        sqlite.exec('ROLLBACK');
        throw error;
      }
    },
  };
}

function fixture(t, fetcher, migrate = true) {
  let time = initialTime;
  const db = makeDatabase(t, migrate);
  const env = {COMMERCE_DB: db, COMMERCE_SESSION_KEY: randomBytes(32).toString('base64url'),
    GOOGLE_SERVICE_ACCOUNT: credentials};
  const logs = [];
  const worker = createWorker({fetcher, now: () => time, logFailure: entry => logs.push(entry)});
  function call(path, {body, token, from = '198.51.100.1', type = 'application/json'} = {}) {
    return worker.fetch(new Request('https://example.com' + path, {method: body === undefined ? 'GET' : 'POST',
      headers: {'Content-Type': type, 'CF-Connecting-IP': from, ...(token ? {Authorization: 'Bearer ' + token} : {})},
      ...(body === undefined ? {} : {body: typeof body === 'string' ? body : JSON.stringify(body)})}), env);
  }
  return {db, env, call, logs, setTime: value => { time = value; }};
}

test('SQLite lease conditions admit one owner and fence stale writers', async t => {
  const db = makeDatabase(t);
  const store = new D1CommerceStore(db);
  const hash = hashToken(request.purchase_token);
  const options = {purchaseOptionId: 'early-unlock', acknowledged: false};
  const results = await Promise.allSettled([store.acquire(hash, request, 'one', initialTime),
    store.acquire(hash, request, 'two', initialTime)]);
  assert.equal(results.filter(result => result.status === 'fulfilled').length, 1);
  assert.equal(results.find(result => result.status === 'rejected').reason.code, 'purchase_busy');
  await store.acquire(hash, request, 'three', initialTime + 90000);
  await assert.rejects(store.grant(hash, 'one', request, options, initialTime + 90000), {code: 'purchase_busy'});
  await store.release(hash, 'one');
  assert.equal(db.sqlite.prepare('SELECT lease_id FROM commerce_purchases').get().lease_id, 'three');
  await store.grant(hash, 'three', request, options, initialTime + 90001);
  await store.confirmAcknowledgement(hash, 'three', initialTime + 90002);
  await store.release(hash, 'three');
  await assert.rejects(store.acquire(hash, {...request, product_id: 'remove_ads'}, 'four', initialTime + 90003),
    {code: 'purchase_record_mismatch'});
  const row = db.sqlite.prepare('SELECT * FROM commerce_purchases').get();
  assert.equal(row.acknowledged, 1);
  assert.equal(row.lease_id, null);
  assert.equal(row.token_hash, hash);
  assert.ok(!JSON.stringify(row).includes(request.purchase_token));
  await store.acquire(hashToken('unknown'), request, 'five', initialTime + 90003);
  await store.deny(hashToken('unknown'), 'five', 'purchase_not_found', initialTime + 90004);
  await store.release(hashToken('unknown'), 'five');
  assert.equal(db.sqlite.prepare('SELECT COUNT(*) AS count FROM commerce_purchases').get().count, 1);
});

test('SQLite rate limits use distinct bounded buckets and clean up old rows', async t => {
  const db = makeDatabase(t);
  const store = new D1CommerceStore(db);
  const results = await Promise.allSettled(Array.from({length: 9}, () => store.limitBucket('first', 5, initialTime)));
  assert.equal(results.filter(result => result.status === 'fulfilled').length, 5);
  assert.ok(results.filter(result => result.status === 'rejected').every(result => result.reason.code === 'rate_limited'));
  await store.limitBucket('second', 5, initialTime);
  await store.limitBucket('first', 5, initialTime + 60000);
  await assert.rejects(store.limitBucket('first', 5, initialTime), {code: 'rate_limited'});
  await store.acquire('crash', request, 'unfinished', initialTime);
  await store.cleanup(initialTime + 86490001);
  assert.equal(db.sqlite.prepare('SELECT COUNT(*) AS count FROM commerce_rate_limits').get().count, 0);
  assert.equal(db.sqlite.prepare('SELECT COUNT(*) AS count FROM commerce_purchases').get().count, 0);
});

test('Worker fails closed on missing configuration, malformed requests, or invalid sessions', async t => {
  const {env, call, setTime} = fixture(t, () => assert.fail('Google should not be called'), false);
  assert.deepEqual(await (await call('/healthz')).json(), {ready: false});
  env.COMMERCE_DB.sqlite.exec(migration);
  const health = await call('/healthz');
  assert.equal(health.status, 200);
  assert.equal(health.headers.get('cache-control'), 'no-store');
  assert.deepEqual(await health.json(), {ready: true});
  assert.equal((await call('/v1/session', {body: {extra: true}})).status, 400);
  assert.equal((await call('/v1/session', {body: '{}', type: 'text/plain'})).status, 415);
  assert.equal((await call('/v1/session', {body: ' '.repeat(9000)})).status, 413);
  assert.equal((await call('/v1/session?extra=1', {body: {}})).status, 404);
  assert.equal((await call('/v1/session')).status, 405);
  const session = await (await call('/v1/session', {body: {}})).json();
  assert.equal(session.expires_in, 3600);
  assert.match(session.session_token, /^v1\.[a-f0-9-]+\.[0-9]+\.[A-Za-z0-9_-]+$/);
  const tampered = session.session_token.replace(/\.([A-Za-z0-9_-])(?=[A-Za-z0-9_-]{42}$)/,
    (_, ch) => '.' + (ch === 'A' ? 'B' : 'A'));
  assert.notEqual(tampered, session.session_token);
  assert.equal((await call('/v1/verify-purchase', {body: request, token: tampered})).status, 401);
  setTime(initialTime + 3600000);
  assert.equal((await call('/v1/verify-purchase', {body: request, token: session.session_token})).status, 401);
  env.GOOGLE_SERVICE_ACCOUNT = undefined;
  assert.equal((await call('/v1/session', {body: {}})).status, 503);
});

test('Worker signs the Google OAuth assertion and acknowledges only after durable delivery', async t => {
  let acknowledged = false;
  let revoked = false;
  let tokenRequests = 0;
  let purchases = 0;
  const publicCryptoKey = await crypto.subtle.importKey('spki', publicKey.export({type: 'spki', format: 'der'}),
    {name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256'}, false, ['verify']);
  const {call, db, logs} = fixture(t, async (url, options) => {
    assert.equal(options.redirect, 'manual');
    if (url === 'https://oauth2.googleapis.com/token') {
      tokenRequests++;
      const [header, body, signature] = options.body.get('assertion').split('.');
      const claims = JSON.parse(Buffer.from(body, 'base64url'));
      assert.equal(claims.scope, 'https://www.googleapis.com/auth/androidpublisher');
      assert.equal(claims.aud, 'https://oauth2.googleapis.com/token');
      assert.equal(claims.exp - claims.iat, 300);
      assert.equal(await crypto.subtle.verify('RSASSA-PKCS1-v1_5', publicCryptoKey,
        Buffer.from(signature, 'base64url'), new TextEncoder().encode(header + '.' + body)), true);
      return Response.json({access_token: 'mock-access-token', token_type: 'Bearer', expires_in: 3600});
    }
    purchases++;
    assert.equal(new URL(url).origin, 'https://androidpublisher.googleapis.com');
    assert.equal(options.headers.Authorization, 'Bearer mock-access-token');
    if (options.method === 'POST') {
      const row = db.sqlite.prepare('SELECT status, acknowledged FROM commerce_purchases').get();
      assert.equal(row.status, 'granted');
      assert.equal(row.acknowledged, 0);
      acknowledged = true;
      return new Response(null, {status: 204});
    }
    return revoked ? new Response(null, {status: 410}) : Response.json({purchaseStateContext: {purchaseState: 'PURCHASED'},
      acknowledgementState: acknowledged ? 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED' : 'ACKNOWLEDGEMENT_STATE_PENDING',
      productLineItem: [{productId: request.product_id, productOfferDetails: {purchaseOptionId: 'early-unlock',
        quantity: 1, refundableQuantity: 1, consumptionState: 'CONSUMPTION_STATE_YET_TO_BE_CONSUMED'}}]});
  });
  const {session_token: token} = await (await call('/v1/session', {body: {}})).json();
  const first = await call('/v1/verify-purchase', {body: request, token});
  assert.equal(first.status, 200);
  assert.deepEqual(await first.json(), {...request, verified: true, acknowledged: true, purchase_state: 'purchased',
    purchase_option_id: 'early-unlock', verified_at: initialTime, revalidate_after_seconds: 300});
  assert.equal(purchases, 3);
  assert.equal(tokenRequests, 1);
  const row = db.sqlite.prepare('SELECT status, acknowledged FROM commerce_purchases').get();
  assert.equal(row.status, 'granted');
  assert.equal(row.acknowledged, 1);
  revoked = true;
  const next = await call('/v1/verify-purchase', {body: request, token});
  assert.equal(next.status, 403);
  assert.equal((await next.json()).purchase_state, 'revoked');
  assert.equal(purchases, 4);
  assert.equal(tokenRequests, 1);
  assert.equal(db.sqlite.prepare('SELECT status FROM commerce_purchases').get().status, 'denied');
  assert.equal(logs.length, 0);
});

test('Worker logs the Google service and status without including the purchase token in a failure log', async t => {
  const {call, logs, setTime} = fixture(t, async (url, options) => {
    if (url === 'https://oauth2.googleapis.com/token') {
      return Response.json({access_token: 'diagnostic-access-token', token_type: 'Bearer', expires_in: 3600});
    }
    assert.equal(options.headers.Authorization, 'Bearer diagnostic-access-token');
    return Response.json({message: `Invalid purchase token: ${request.purchase_token}`}, {status: 400});
  });
  setTime(initialTime + 7200000);
  const {session_token: token} = await (await call('/v1/session', {body: {}})).json();
  const response = await call('/v1/verify-purchase', {body: request, token});
  assert.equal(response.status, 503);
  const {request_id: id, error} = await response.json();
  assert.equal(error, 'verification_unavailable');
  assert.deepEqual(logs, [{request_id: id, code: error, upstream_service: 'google_play', upstream_status: 400}]);
});
