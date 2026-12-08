import {CommerceError} from '../../functions/src/errors.js';

const LEASE_MS = 90000;
const MINUTE_MS = 60000;
const DAY_MS = 86400000;

export class D1CommerceStore {
  constructor(db) { this.db = db; }

  async checkSchema() {
    const result = await this.db.prepare(`SELECT COUNT(*) AS count FROM sqlite_schema
      WHERE type = 'table' AND name IN ('commerce_purchases', 'commerce_rate_limits')`).first();
    return result?.count === 2;
  }

  async limitBucket(key, limit, now) {
    const windowStart = Math.floor(now / MINUTE_MS) * MINUTE_MS;
    const result = await this.db.prepare(`
      INSERT INTO commerce_rate_limits (bucket_key, window_start_ms, requests) VALUES (?, ?, 1)
      ON CONFLICT(bucket_key) DO UPDATE SET window_start_ms = excluded.window_start_ms,
        requests = CASE WHEN excluded.window_start_ms > commerce_rate_limits.window_start_ms
          THEN 1 ELSE commerce_rate_limits.requests + 1 END
      WHERE excluded.window_start_ms > commerce_rate_limits.window_start_ms OR
        (excluded.window_start_ms = commerce_rate_limits.window_start_ms AND commerce_rate_limits.requests < ?)
    `).bind(key, windowStart, limit).run();
    if (result.meta.changes !== 1) throw new CommerceError('rate_limited', 429, true);
  }

  rateLimit(uidHash, now) {
    return this.limitBucket(`session:${uidHash}`, 30, now);
  }

  async acquire(key, request, lease, now) {
    const result = await this.db.prepare(`
      INSERT INTO commerce_purchases (token_hash, lease_id, lease_until_ms) VALUES (?, ?, ?)
      ON CONFLICT(token_hash) DO UPDATE SET lease_id = excluded.lease_id,
        lease_until_ms = excluded.lease_until_ms
      WHERE (commerce_purchases.lease_id IS NULL OR commerce_purchases.lease_until_ms <= ?)
        AND (commerce_purchases.product_id IS NULL OR
          (commerce_purchases.package_name = ? AND commerce_purchases.product_id = ?))
    `).bind(key, lease, now + LEASE_MS, now, request.package_name, request.product_id).run();
    if (result.meta.changes === 1) return;
    const row = await this.db.prepare('SELECT package_name, product_id FROM commerce_purchases WHERE token_hash = ?')
      .bind(key).first();
    if (row?.product_id && (row.package_name !== request.package_name || row.product_id !== request.product_id)) {
      throw new CommerceError('purchase_record_mismatch', 409);
    }
    throw new CommerceError('purchase_busy', 409, true);
  }

  async writeWithLease(key, lease, now, changes, args) {
    const result = await this.db.prepare(`UPDATE commerce_purchases SET ${changes}
      WHERE token_hash = ? AND lease_id = ? AND lease_until_ms > ?`)
      .bind(...args, key, lease, now).run();
    if (result.meta.changes !== 1) throw new CommerceError('purchase_busy', 409, true);
  }

  grant(key, lease, request, {purchaseOptionId, acknowledged}, now) {
    return this.writeWithLease(key, lease, now, `package_name = ?, product_id = ?, purchase_option_id = ?,
      status = 'granted', acknowledged = ?, first_verified_at_ms = COALESCE(first_verified_at_ms, ?),
      verified_at_ms = ?, reason = NULL`,
    [request.package_name, request.product_id, purchaseOptionId, Number(acknowledged), now, now]);
  }

  deny(key, lease, reason, now) {
    return this.writeWithLease(key, lease, now, "status = 'denied', acknowledged = 0, reason = ?, verified_at_ms = ?",
      [reason, now]);
  }

  confirmAcknowledgement(key, lease, now) {
    return this.writeWithLease(key, lease, now, 'acknowledged = 1, verified_at_ms = ?', [now]);
  }

  release(key, lease) {
    // Drop provisional records so unknown/PENDING tokens do not remain as a ledger.
    // Both statements fence on this request's lease; the batch is atomic in D1.
    return this.db.batch([
      this.db.prepare('DELETE FROM commerce_purchases WHERE token_hash = ? AND lease_id = ? AND product_id IS NULL')
        .bind(key, lease),
      this.db.prepare('UPDATE commerce_purchases SET lease_id = NULL, lease_until_ms = 0 WHERE token_hash = ? AND lease_id = ?')
        .bind(key, lease),
    ]);
  }

  cleanup(now) {
    return this.db.batch([
      this.db.prepare(`DELETE FROM commerce_rate_limits WHERE bucket_key IN
        (SELECT bucket_key FROM commerce_rate_limits WHERE window_start_ms < ? LIMIT 10000)`)
        .bind(now - DAY_MS),
      this.db.prepare(`DELETE FROM commerce_purchases WHERE token_hash IN
        (SELECT token_hash FROM commerce_purchases WHERE product_id IS NULL AND lease_until_ms < ? LIMIT 10000)`)
        .bind(now - DAY_MS),
    ]);
  }
}
