# Sugarfall launch privacy policy

The [shared privacy page](https://sungati.com/privacy/) was updated on December 8, 2026. The [website patch](SUNGATI_PRIVACY_13_PLUS.patch) records the copy served by the dedicated Cloudflare Worker for the privacy page. It describes Sugarfall’s intended 13+ Google Play audience, the existing purchase verification service and the planned age safeguards for public ads. Carpet Cleaner’s development-build and audience statements remain in the shared policy.

---

# Sugarfall Privacy Policy

**Effective date** December 8, 2026

Sungati Entertainment is a gaming brand of T & D Technologies. T & D Technologies handles information as described here when you play Sugarfall, use its optional features or contact us. For privacy questions, contact [sungatientertainment@gmail.com](mailto:sungatientertainment@gmail.com).

## Information stored on your device

Sugarfall stores game progress, virtual currency, upgrades and settings such as sound and reduced motion on your device. You can play without creating a Sungati account.

The app can store a short-lived purchase verification session credential on your device. It is separate from the game save and authenticates later verification requests.

## Visiting our website

Cloudflare hosts and protects the website. It processes connection information, such as IP addresses, browser or device information, requested pages and request times, to deliver pages and prevent abuse. We use Cloudflare Web Analytics to measure site traffic and page performance. The website does not serve advertisements.

## Age and country checks planned for the public release

Sugarfall’s public Google Play release is intended for players aged **13 and older**. To apply local age and privacy rules, the launch build will ask for age information and a country. It will process those answers on your device and retain the age band there. The app will not send your date of birth to us or to ad providers.

If a release receives age information from Google Play to meet local requirements, the app will use it only to apply legally required age safeguards. It will not send the information to our purchase verification service or ad providers, or use it for advertising or analytics.

## Advertising and privacy choices

Sugarfall uses Google AdMob in builds with advertising. Google’s advertising SDK may process information such as IP addresses, device or advertising identifiers, app and ad interactions, and diagnostics. Google uses this information to deliver and measure ads, prevent fraud and personalize ads where permitted. Limited and non-personalized ads can also involve data processing. [Google Privacy Policy](https://policies.google.com/privacy) · [How Google uses information from apps that use its services](https://policies.google.com/technologies/partner-sites)

In the planned public release, teens may choose to watch a rewarded ad in a supported country once the age and privacy checks are met. Those ads will use restricted, non-personalized delivery without remarketing. Eligible adults may get optional rewarded ads and automatic ads between eligible game results after the app checks any required privacy choices. Ads will stay off when age or country is unknown, the applicable rules have not been reviewed, or a required authorization is missing.

Sugarfall uses Google’s User Messaging Platform to request privacy choices where applicable. When the provider makes those choices available, use **Settings → Ad privacy choices** to review or change them. The options depend on your region and the applicable settings.

## Purchases and verification

Sugarfall offers optional purchases through Google Play. Google processes payment under its own terms and privacy policy. The game receives the product identifier, purchase token and purchase status needed to verify or restore a purchase.

When you buy or restore a purchase, the game sends its app package name, product identifier and purchase token over HTTPS to our verification service on Cloudflare Workers. The service checks the transaction with Google Play. It stores a hash of the purchase token in Cloudflare D1, along with the package, product, purchase option, verification and acknowledgement status, and verification times. These records support purchase delivery, restoration and fraud prevention.

The service processes your IP address and stores a keyed hash of the address and a hash of the session identifier to limit repeated requests. [Cloudflare Privacy Policy](https://www.cloudflare.com/privacypolicy/)

## Information you send us and service providers

If you contact us, we receive the email address, message and any information or attachments you choose to send. We use them to respond and investigate the issue. Please do not send passwords, purchase tokens or complete payment-card details.

Google Play handles app distribution, payments and purchase verification. Google AdMob and its advertising partners process information for advertising when ads are enabled. Google provides the email service for our published contact address. Cloudflare hosts and protects our website, runs our purchase verifier and stores its verification records.

## Retention, deletion and security

Resetting local progress, clearing app storage or uninstalling the game can remove game data from your device. Google Play manages its purchase records separately.

We keep purchase verification records to provide and restore purchase access, resolve purchase problems and prevent abuse. The verification service is configured to clean up rate-limit records and unfinished verification records older than one day. We keep support messages while needed to respond and handle related issues.

Email [sungatientertainment@gmail.com](mailto:sungatientertainment@gmail.com?subject=Privacy%20data%20request) to ask about access to or deletion of records we control. Include the game name and describe your request. Please leave passwords, purchase tokens and full payment-card details out of your message.

We use HTTPS for purchase verification and limit access to verification records and support messages. Google Play, AdMob and Cloudflare handle information under their own policies. Their privacy policies describe where they process information and the safeguards they use.

## Questions about a young person’s information

If you are a parent or guardian with a question about a young person’s information, email [sungatientertainment@gmail.com](mailto:sungatientertainment@gmail.com).

## Changes and contact

When we update this policy, the date at the top will show the latest revision. For privacy questions or requests, email [sungatientertainment@gmail.com](mailto:sungatientertainment@gmail.com).

---

## Publication and release verification

- **Website publication.** The shared HTTPS page carries the December 8 revision and discloses Cloudflare Web Analytics. Use the same canonical URL in Settings and Play Console. [Shared privacy page](https://sungati.com/privacy/) · [App configuration](../../data/monetization_config.json)
- **Public app acceptance.** Internal build 57 does not establish the new safeguards. Keep the plan future-facing until the Play-installed public candidate passes age, country, consent, privacy options and ad-request checks. Confirm Play age bands and countries, the published AdMob messages, the in-game privacy link and Data safety answers against that candidate. Keep teen ads disabled in markets still under review. [Privacy release review](PRIVACY_RELEASE_REVIEW.md) · [Google UMP guidance](https://developers.google.com/admob/android/next-gen/privacy/gdpr) · [Play Age Signals terms](https://developer.android.com/google/play/age-signals/overview#terms-service) · [Google Mobile Ads disclosure guidance](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure)
- **Privacy requests and retention.** Confirm the controller and privacy contact in Play. Define and test how to verify and match purchase-related access or deletion requests without asking for a purchase token. Document retention and any necessary refund, dispute or legal exceptions for completed records, diagnostics and support messages. The Worker’s one-day cleanup threshold applies to rate limits and unfinished verification only. [Worker data handling](../../../server/commerce/worker/README.md) · [D1 cleanup](../../../server/commerce/worker/src/d1-store.js) · [Play User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311)
