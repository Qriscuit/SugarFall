# Sugarfall Commerce Worker

The Android game obtains an anonymous session from this Worker and sends Google Play purchase tokens to it for verification. Google Play supplies the ownership result. The Worker persists transaction status in Cloudflare D1 before it acknowledges a purchase.

## Routes

| Route | Request | Result |
| --- | --- | --- |
| GET /healthz | No body | 200 when the Worker has required bindings and both D1 tables. Otherwise 503. It reports configuration readiness without a Google API call. |
| POST /v1/session | JSON object with no fields | A signed anonymous session token and its expiry in seconds. The lifetime is one hour. |
| POST /v1/verify-purchase | Bearer session plus the existing package name, product ID and purchase token fields | The existing purchase proof on success. Errors carry a safe code, purchase state and retryability. |

The session groups calls for rate limiting. Google Play verifies each purchase token to determine the entitlement. A fresh session can restore an existing verified Play purchase. The game sends no user account information to the Worker.

The Worker limits session issuance by address and verification by session and address. D1 stores keyed hashes for address limits, hashes for session limits, and one purchase record per verified token hash. It stores no plaintext address or purchase token. The hourly cleanup attempts to remove rate-limit entries and interrupted provisional leases older than a day. Keep Cloudflare request invocation logs and tracing disabled because the Google API puts a purchase token in the URL path. Application logs record error codes, request IDs and, when available, the Google service name and HTTP status.

## Production configuration

The project uses the Cloudflare CLI configuration in this directory. The production Worker and D1 database are both named **sugarfall-commerce**. Test mode uses **sugarfall-commerce-test** for both so it has separate data and can accept Google Play license-test purchases. Deploy the test Worker only with credentials and product access intended for testing.

| Binding | Value |
| --- | --- |
| COMMERCE_DB | Dedicated D1 database. Apply [the SQL migration](migrations/0001_commerce.sql) before enabling purchase traffic. |
| COMMERCE_SESSION_KEY | Worker secret consisting of 32 fresh random bytes encoded as unpadded base64url. Rotation invalidates previous sessions. |
| GOOGLE_SERVICE_ACCOUNT | Worker secret containing the Google service-account JSON. Use a dedicated identity authorized for Sugarfall only. |
| COMMERCE_ALLOW_TEST_PURCHASES | Set to the string false in production. The test Worker uses true. |

Use the service account associated with the project where the Google Play Developer API is enabled. Grant it the Google Play purchase permissions for package **com.sungati.sugarfall**. Store its credential only as a server secret. Keep it out of Git, the Android package, logs and chat. Enable **nodejs_compat** for the module, disable preview URLs, and schedule cleanup at minute 17 of each hour. Verify HTTPS readiness and the session route before configuring the app Worker URL. Verify acknowledgement and restore with a Play-installed build and an authorized license tester.

## Local verification

Run the following in the repository root with Node.js 22.13 or later. The tests run the migration and guarded D1 SQL against in-memory SQLite and make no real Google calls.

~~~powershell
node --test server/commerce/worker/test/worker.test.js
node --test server/commerce/functions/test/commerce.test.js
~~~

For manual module deployment, bundle **src/index.js** as browser-targeted ESM and keep Node built-ins external. The dashboard editor needs a single bundled module and the **nodejs_compat** flag. The Worker uses manual redirect mode and rejects non-2xx Google responses to keep credentials at the configured origins. Keep the Cloudflare CLI configuration and dashboard bindings in agreement.

- [Cloudflare Worker configuration](https://developers.cloudflare.com/cf/projects/cloudflare-config/)
- [D1 atomic SQL statements](https://developers.cloudflare.com/d1/sql-api/sql-statements/)
- [Google Play service-account setup](https://developers.google.com/android-publisher/getting_started)
