# Sugarfall purchase verification

Sugarfall uses a Cloudflare Worker and D1 to verify the three permanent ability unlocks and Remove automatic ads. The studio account has provisioned the production Worker and the D1 schema and binding. Deploying the verifier code, binding the production secrets, granting the Google service identity Play access, and testing a Play-installed purchase remain release checks. [Worker setup](worker/README.md) · [Account status](../../PLINKO/docs/monetization/ACCOUNT_SETUP.md).

The public package is `com.sungati.sugarfall`. Products `sugarfall_bakery_ability`, `sugarfall_gelato_ability` and `sugarfall_crystal_ability` use the permanent `early-unlock` purchase option. Product `remove_ads` uses the permanent `remove-ads` option. Rentals, preorders, discounted offer IDs, consumed items, multi-quantity purchases, missing fields and refunded quantities fail verification. These products are non-consumable.

## HTTP contract

Start with `POST /v1/session` over HTTPS using `Content-Type: application/json` and the body `{}`. The Worker returns `session_token` and `expires_in`. Then send `POST /v1/verify-purchase` to the same origin with `Content-Type: application/json` and `Authorization: Bearer <session_token>`.

```json
{
  "package_name": "com.sungati.sugarfall",
  "product_id": "sugarfall_bakery_ability",
  "purchase_token": "<token from native Google Play owned-purchases query or callback>"
}
```

The three request fields are mandatory. Extra fields are rejected. The body is limited to 8 KiB and purchase tokens to 4,096 printable ASCII characters. The Worker checks the session signature and expiry.

Only a successful Google verification, durable delivery and confirmed acknowledgement produce HTTP 200:

```json
{
  "package_name": "com.sungati.sugarfall",
  "product_id": "sugarfall_bakery_ability",
  "purchase_token": "<same token>",
  "verified": true,
  "acknowledged": true,
  "purchase_state": "purchased",
  "purchase_option_id": "early-unlock",
  "verified_at": 0,
  "revalidate_after_seconds": 300
}
```

`verified_at` is the server's Unix time in milliseconds; the example zero is not a real verification. Errors return a non-200 status and `verified:false`, `acknowledged:false`, an error code, retryable flag and request ID. Treat pending payment as pending, never owned. Do not accept any result from a local save or purchase-dictionary boolean as this response. Bind the response to the exact package, product and token of the outstanding request.

## Ownership and restore policy

The purchase token is a **bearer credential**. The player can restore after reinstall with a fresh anonymous Worker session once Google verifies the Play token again. The session gives the Worker a way to authenticate and throttle requests. The Play token remains the ownership proof for this release.

Keep tokens private and send them only in HTTPS request bodies. D1 stores `SHA256(token)` and transaction state. Each token maps to one durable record. Conditional writes serialize concurrent verification and fence expired requests.

The app queries native Play owned purchases on launch, on restore and on foreground return, verifies supported products with this endpoint, and refreshes every 240 seconds. The last successful result may remain in memory for at most 300 seconds. A transient verification/network failure can retain that bounded memory grace. Missing Play ownership or an authoritative rejection, refund or revocation removes the entitlement. A cold start restores from Play inventory and fresh verification. Automatic ads in a billing-configured build require fresh confirmed absence of ad removal.

An active run already pins its starting ability state, so a refresh failure does not change airborne gameplay midway. Apply entitlement changes at the game's existing safe boundary. Preserve the exact paid pending checkpoint for a later verified retry. Earned campaign access remains independent of paid access and can remain offline.

Restore is polling: every endpoint call performs a fresh Google GET. A canceled/refunded/consumed purchase marks its token record denied. No RTDN, Pub/Sub webhook, scheduled refund poll or administrative grant endpoint is exposed. A dormant/offline app has no immediate push revocation guarantee. The backend cannot poll stored tokens because it intentionally does not retain their plaintext. This policy must be implemented and tested in the native/Godot adapter before enabling purchases.

Omit `obfuscatedAccountId` and `obfuscatedProfileId` for anonymous purchases. The Worker rejects unexpected external account or profile IDs. A future stable-account design would need a trusted server identity mapping before accepting those identifiers.

## Verification and acknowledgement

The Worker uses its server-only Google service account to obtain short-lived OAuth access with the Android Publisher scope. It calls Google's `purchases.productsv2.getproductpurchasev2` for the fixed package and verifies the product line, exact option, purchased state, quantity, refundable quantity, unconsumed state and acknowledgement state.

It commits the permanent token entitlement in D1 **before** calling `purchases.products.acknowledge`. After acknowledgement it re-reads Google and returns success only after Google confirms acknowledgement. A retry of the same request can complete an interrupted acknowledgement. The client reconciles through Play inventory after a restart. A previously acknowledged purchase still gets fresh verification.

The Worker limits session issuance to 30 per minute per address and verification to 30 per minute per session and 120 per minute per address. It hashes address identifiers with the server session key. A 90-second token lease and 10-second individual Google request timeouts bound verification work. Tune quotas and monitor rejection rates before broad release. Application logs use a generated request ID and safe error code. Keep invocation logs and platform tracing disabled because Google requires the purchase token in the Publisher URL path.

## Local tests

Use Node.js 22.13 or newer. From the repository root:

```text
node --test server/commerce/worker/test/worker.test.js
node --test server/commerce/functions/test/commerce.test.js
```

The Worker tests exercise the D1 migration and conditional writes in local SQLite and substitute Google responses. The shared tests exercise purchase validation, acknowledgement and restore. The Firebase Functions wrapper, Firestore rules and emulator fixtures are retained from the earlier local prototype. The Worker imports the shared purchase core without importing Firebase Auth, Firestore or the Functions runtime.

## Deployment handoff

1. Deploy the Worker with `nodejs_compat`, the `COMMERCE_DB` binding and the scheduled cleanup. The [migration](worker/migrations/0001_commerce.sql) defines the schema provisioned in the production D1 database.
2. The Google Play Android Developer API is enabled in `sungati-sugarfall-commerce`. Give the dedicated service account the required purchase and acknowledgement permissions in Play Console for `com.sungati.sugarfall`. Use the Worker secret bindings for the verifier credential and session signing key. [Worker setup](worker/README.md).
3. Activate the permanent products and options above in Play Console. Use the separate test Worker and test D1 database for license-test purchases. Use `COMMERCE_ALLOW_TEST_PURCHASES=true` there and keep the production Worker set to `false`.
4. Check the intended Worker's HTTPS origin and connect the Play build through `billing.worker_url`. Verify readiness and session issuance, then complete a real Play-installed license purchase, duplicate callback, reinstall restore, pending and cancelled payment, acknowledgement retry, refund and revocation, and offline expiry. Review production ownership and privacy behavior on the exact candidate. [Account checklist](../../PLINKO/docs/monetization/ACCOUNT_SETUP.md).

## Primary references

- [Google purchase v2 fields](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.productsv2)
- [Purchase v2 GET](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.productsv2/getproductpurchasev2)
- [Product acknowledgement](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.products/acknowledge)
- [Google purchase verification and replay guidance](https://developer.android.com/google/play/billing/security)
- [Cloudflare Worker configuration](https://developers.cloudflare.com/cf/projects/cloudflare-config/)
- [D1 conditional writes and transactions](https://developers.cloudflare.com/d1/sql-api/sql-statements/)
