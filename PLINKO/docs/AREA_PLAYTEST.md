# Area acceptance playtest

## Play code 54 update attempt on Pixel 6 Pro, 7 December 2026

At 7:51 p.m. ET, the official Play opt-in page displayed **You’re a tester** on the Pixel 6 Pro. Google Play still served the existing RC7/code 48 build. Console showed **Sugarfall 0.8.0-rc13-billing-qa**/code 54 active and available on Internal testing. Publishing overview showed no Internal release change awaiting review.

App Bundle Explorer generated device-specific APK splits for Google Pixel 6 Pro (`raven`), Android 17/API 37. All five selected files declared version code 54 and had the same Android 17 signing certificate SHA-256 as installed code 48. The selected files were the base, install-time assets, ARM64, English and `xxxhdpi` splits. At 7:53:26 p.m. ET, ADB updated the package in place with those Play-signed files, leaving the existing app data in place. On launch, Play's installer check displayed **Get this game from Play**.

The Play Store remediation and official tester download had yet to deliver code 54 at that checkpoint. The exact App Bundle Explorer link returned **Item not found**. Internal App Sharing remained unconfigured and showed a terms acceptance step. [Internal release evidence](GOOGLE_PLAY_PIPELINE.md#4-upload-the-aab-and-release-to-the-intended-test-track).

At 8:00:45 p.m. ET, the native Play Store **Update from Play** action completed the in-place update. Android reported `com.sungati.sugarfall`, `versionCode=54`, `versionName=0.8.0-rc13-billing-qa`, installer `com.android.vending` and package-manager **Retain data**. The game opened at Bakery tray 1, with 0 coins and the Mabel intro. The package-manager result establishes data retention for the update. The session had no earlier in-game progress snapshot for comparison.

On the same build, Jam Burst opened a Google Play test checkout with **Test card, always approves** and **This is a test order, you will not be charged.** Play showed **Payment successful**. Console Order management recorded the permanent `early-unlock` test order as **Processed** at 8:02:40 p.m. ET and **Refunded** at 8:07:41 p.m. ET, for INR 0.00. Play showed a purchase verification preference sheet after payment. Its selection was left as displayed.

After a forced relaunch and manual **Restore**, the game initially remained on **Restoring Google Play purchases.** During the observation window, QA D1 showed no purchase row or acknowledgement for this test order and no receipt verification rate counter. No additional HTTP 401 was observed for the receipt. Code 54 has no timeout for the native restore callback. A missing callback can leave the restore state waiting. The cause of this instance remains unconfirmed. [QA environment and verification records](monetization/ACCOUNT_SETUP.md#cloudflare-verification).

After the refund, the game was relaunched cold at 8:09:16 p.m. ET. **Settings → Purchases → Restore** completed with **Purchases checked.** Play had no active Jam Burst order at that point. Play delivery, launch and empty-inventory restore passed. At this checkpoint, verification, entitlement delivery, acknowledgement and restore of an owned purchase remained open.

A separate Godot 4.6.3 test loaded the code 54 billing controller with a fake Play client. The client dropped the restore callback, disconnected, reconnected and retried. The controller stayed in the failed phase with `_query_outstanding` set and issued only one native query. This reproduces the missing-callback latch in isolation. The reason the device attempt stalled remains unconfirmed.

## Code 54 licensed retry and code 55 restore fix, 7 December 2026

At about 9:13 p.m. ET the tester completed the Google Play prompt in the code 54 Jam Burst test checkout. The no-charge purchase succeeded, and the Pixel showed **Owned**. QA D1 recorded one granted and acknowledged row, first verified at 21:13:37.595 ET with its most recent verification before restart at 21:13:38.618 ET. Play Order management still showed the order **Processed** after the earlier attempt's refund window had elapsed. This verifies checkout, entitlement delivery and acknowledgement for Jam Burst on the QA build.

A cold restart at 21:14:16 ET showed Jam Burst **Pending**. Global Restore remained on **Restoring Google Play purchases.** QA showed no new receipt verification counter for that restart. No new charge occurred. Restore of an owned purchase remained open.

A deliberately delayed request in Godot reproduced the startup failure. When `Node.reparent` moves the game at the studio-to-game handoff, its `HTTPRequest` leaves the scene tree and the pending request is cancelled without receiving the `request_completed` signal. The fix configures and binds billing during profile initialization, then starts it after the game is reparented and assigned as `current_scene`. Direct launches of the main scene start billing immediately. Pre-handoff resume skips billing refresh.

Code 55 validation passed 299 startup profile assertions in a clean OpenGL run, 83 native billing assertions and 74 purchase checkpoint assertions. The Worker verifier passed 86 combined assertions with source and exact compiled RC13 coverage. The signed follow-up `0.8.0-rc14-billing-qa`/code 55 passed 707 exact-artifact checks. After processing the upload, Play Console showed the release **Available to internal testers**. The Pixel initially still showed code 54 through the Store. [Code 55 artifact evidence](../builds/rc14-billing-qa-55/out/billing-qa-evidence.json) · [Internal release details](https://play.google.com/console/u/0/developers/7818917256944922697/app/4972824843363559628/tracks/4700032646742686841/releases/3/details).

## Play code 55 Jam Burst restore on Pixel 6 Pro, 7 December 2026

At 21:39:05 ET, Google Play updated Sugarfall in place on the Pixel 6 Pro running Android 17/API 37. Android reported `com.sungati.sugarfall`, code 55, version `0.8.0-rc14-billing-qa` and installer `com.android.vending`. The package's `firstInstallTime` matched the pre-update value.

The 21:39:15 ET cold launch showed Jam Burst **Owned** before its natural campaign unlock. QA D1 still held one granted purchase with acknowledgement set to 1 and first verification at 21:13:37.595 ET. Automatic restore advanced the same row's `verified_at` to 21:39:18.039 ET.

At 21:40:07 ET, **Settings → Purchases → Restore** returned **Purchases checked.** QA reverified the same acknowledged grant at 21:40:07.220 ET. No second purchase, charge or HTTP 401 appeared during this flow. The test used the existing licensed Jam Burst order and QA credential. On-device cold-start and manual restore passed for that order. Production credential and real-payment acceptance, a fresh install, declined and pending payments, and the three other SKUs remain open. [Code 55 artifact evidence](../builds/rc14-billing-qa-55/out/billing-qa-evidence.json) · [Internal release details](https://play.google.com/console/u/0/developers/7818917256944922697/app/4972824843363559628/tracks/4700032646742686841/releases/3/details).

## Play code 56 paid Jam Burst on Pixel 6 Pro, 7 December 2026

The signed `0.8.0-rc15-billing-production`/code 56 AAB passed 707 checks and was available through Internal testing. It uses the production Worker. Its SHA-256 is `bc8347b093ebf12a9524aefe5640a14eb47bc67043b18e7218f820f49e180bf6`. At about 22:04 ET, the production Worker returned HTTP 200 and `ready:true`. The Jam Burst-specific production D1 check found zero purchase rows and zero grants before the test. [Exact code 56 artifact](../builds/rc15-billing-production-56/out/billing-qa-evidence.json) · [Internal release details](https://play.google.com/console/u/0/developers/7818917256944922697/app/4972824843363559628/tracks/4700032646742686841/releases/4/details).

At 22:31:21 ET, Google Play updated the owner profile in place on the Pixel 6 Pro running Android 17. The package's `firstInstallTime` matched its pre-update value. At 22:33:21 ET, the isolated buyer profile completed a fresh Play installation of code 56 before checkout.

The tester completed the real Jam Burst purchase. Play Order management showed one `early-unlock` order **Processed** at 22:35:22 ET. The price was US$2.99 plus US$0.20 tax, for a US$3.19 total. The production Worker recorded a single granted and acknowledged purchase with first verification at 22:35:39.751 ET and a subsequent verification at 22:36:10.841 ET.

The 22:37:03 ET cold launch on the same buyer profile showed **Owned**. Production D1 advanced `verified_at` on that same grant to 22:37:06.218 ET. **Settings → Purchases → Restore** returned **Purchases checked.** and advanced verification on the same acknowledged grant to 22:37:42.942 ET. The flow completed with one charge, one grant and no HTTP 401.

After testing, the original two-account License testing list was reselected and the temporary single-account list was unselected. Reloading Console confirmed both selections. The Sugarfall Internal tester list stayed selected. This pass covers paid Jam Burst checkout, verification, acknowledgement, cold-start ownership and manual restore on the same buyer profile. Reinstall after purchase, pending and declined payments, refunds, ad removal, other products and public approval remain open. [Commerce account setup](monetization/ACCOUNT_SETUP.md) · [Release checklist](RELEASE_READINESS_CHECKLIST.md).

## Ad startup failure reproduced on Play code 56

The Pixel 6 Pro launched the Play-installed `0.8.0-rc15-billing-production` in the owner profile. After a Bakery campaign attempt, the optional rewarded placement stayed on **Checking ad privacy**. The game initialized the AdMob provider while startup held the main scene. Moving that scene to the root shut down the provider before it became ready.

The fix starts ads after the loading-screen handoff and preserves saved ad timing and reward receipts. Direct launches still start immediately. Two new startup assertions failed against frozen code 56 and passed with the fix. The fixed source passed 305 startup, 80 AdMob provider, 54 native ad integration and 36 Remove Ads checks. This records the device failure and isolated regression tests. Ad playback and a Play purchase of Remove Automatic Ads require a new signed candidate. [Startup test](../tests/startup_profile_qa.gd) · [Release checklist](RELEASE_READINESS_CHECKLIST.md).

## Play code 57 ads and purchase catalog on Pixel 6 Pro

At 23:17:44 ET on 7 December, Google Play updated the owner profile in place to `0.8.0-rc16-ads-qa`, code 57. Android reported `com.android.vending` as installer and retained `firstInstallTime` from code 56. The signed AAB uses the QA purchase verifier. AdMob test mode targets this version. [Exact artifact](../builds/rc16-ads-qa-57/out/billing-qa-evidence.json) · [Internal release](https://play.google.com/console/u/0/developers/7818917256944922697/app/4972824843363559628/tracks/4700032646742686841/releases/5/details).

After a Bakery attempt, the rewarded placement showed **Tap to retry ad privacy**. Google UMP explicitly reported that no forms were configured for Sugarfall. One retry received 502 and a later retry returned the same missing-form error. The client withheld ad playback. US and European forms were subsequently saved in AdMob as drafts. No ad played and no reward was granted in this device check.

**Settings → Purchases → Restore purchases** returned **Purchases checked.** Remove Automatic Ads still showed **Store unavailable**. At 23:25:20 ET, a fresh Google Play Billing catalog query returned `PRODUCT_NOT_FOUND` (`3`) for `remove_ads`, `sugarfall_gelato_ability` and `sugarfall_crystal_ability`, even though Play Console showed their new permanent options active. Google cites catalog propagation as one possible cause of this status for newly created products. No purchase window opened and no charge occurred. [Play Billing product statuses](https://developer.android.com/reference/com/android/billingclient/api/UnfetchedProduct.StatusCode).

After AdMob published the app-specific US opt-out form, code 57 loaded it. **Settings → Ad privacy choices** displayed **My data preferences**. The test selected **Don't sell or share my data**. An optional rewarded ad displayed Google's **Test Ad** label and the game raised the result from 32 to 48 coins with **Bonus added**. A later result stayed at 37 coins when the confirmation was cancelled before opening an ad. One test creative opened an 18+ Play listing. AdMob's Sugarfall-specific controls now show **Dating** blocked. Verify actual delivery filters and close behavior with the final teen settings. This pass covers the US privacy UI, rewarded test playback, and in-game credit. It leaves other consent regions and ad removal open.

The 13th repeated Bakery attempt triggered an automatic interstitial with Google's **Test Ad** label. Closing it returned the player to the same campaign result with 32 coins and its optional reward still on offer. The fresh catalog query at 23:45:19 ET still returned `PRODUCT_NOT_FOUND` for all three new products. Play Console showed the ad-removal purchase option active at INR 990.00 in India and US$8.99 in the United States.

On 8 December (ET), all four products appeared after applying a temporary US configuration in Play Billing Lab. Remove Automatic Ads showed INR 990.00. Around 00:18, the checkout displayed Google's **Test instrument** and **will not be charged**. Returning to Sugarfall showed **Purchased**. The QA D1 row for `remove_ads` / `remove-ads` was `granted` and acknowledged, first verified at 00:18:29. After force-stop and cold launch the game still showed **Purchased**. Manual Restore at 00:21:08 showed **Restoring Google Play purchases**, then **Purchased**. QA D1 reverified the same acknowledged grant at 00:21:08.

After the purchase, 14 repeated Bakery attempts reached results without an automatic ad. The optional bonus still played a labeled **Test Ad** and credited 17 coins, raising the result from 34 to 51. The game showed **Bonus added** and collected the result once. Billing Lab was reset to its default country. A fresh catalog query at 00:28:48 returned all four product IDs with no missing statuses. The cause of the earlier catalog failure remains unconfirmed. This test covers the Internal build, no-charge checkout and QA verification service. A paid production Remove Automatic Ads checkout and the other two ability purchases remain open.

## Play code 58 privacy and protected play on Pixel 6 Pro

The signed `0.8.0-rc17-privacy-qa`, code 58, passed all 715 exact-artifact checks, including Android plugin registration and permission checks. Play showed **Available to internal testers**. The AAB SHA-256 is `4fb8cb9af9bb47d6d06c75826c1b43377f9db433ed821f01da35f6a74d43cd1d`. At 00:29:17 ET on 8 December, the Pixel 6 Pro owner profile updated in place with `com.android.vending` as installer. [Exact artifact](../builds/rc17-privacy-qa-58/out/privacy-qa-evidence.json) · [Internal release](https://play.google.com/console/u/0/developers/7818917256944922697/app/4972824843363559628/tracks/4700032646742686841/releases/6/details)

First launch showed **Age and country**. The test used Back without entering or saving age information, completed a Bakery tray and reached **Collect** without a rewarded-ad option. Settings showed **Age and country** and **Privacy policy**. The link opened the canonical HTTPS policy in the phone browser. Remove Automatic Ads still showed **Purchased**. At 00:30:53, manual Restore showed **Restoring Google Play purchases** and returned to **Purchased**. The QA D1 record showed the grant was acknowledged and reverified at 00:30:53. The phone was returned to the owner's Home screen. [Published policy](https://sungati.com/privacy/)

This check covers the Play-installed privacy link, play when age is unknown, and retained purchase ownership after the update. The teen rewarded allowlist is empty pending individual market review. Teen and adult market-specific ad acceptance, public declarations and Production remain open.

## Play code 59 owner handoff on Pixel 6 Pro

On 8 December, Play reused the signed Production bundle `0.8.0-rc18` (code 59) on the existing Internal track. The Production release continued to show **Not yet sent for review**. Google Play delivered code 59 to the owner Pixel profile at 01:35:12 ET after its **Update from Play** prompt. ADB confirmed version code 59, package `com.sungati.sugarfall`, and installer `com.android.vending`. Sugarfall opened to Mabel's first-run intro. [Internal release](https://play.google.com/console/u/0/developers/7818917256944922697/app/4972824843363559628/tracks/4700032646742686841/releases/7/details).

The owner profile reported Sugarfall uninstalled during the earlier storefront checks, with code 58 still installed for a secondary profile. The owner install showed zero coins at launch. The previously visible owner progress did not appear. No Sugarfall reset or app-data clear was performed. Owner playtest, save investigation and live purchase acceptance on code 59 are open. The live purchase verifier rejects license-test purchases. [Release checklist](RELEASE_READINESS_CHECKLIST.md).

## Play RC7 on Pixel 6 Pro, 5 December 2026

The owner joined Internal testing, installed Sugarfall from Google Play and reported playing it successfully. The device identified the app as **0.8.0-rc7, code 48**, package `com.sungati.sugarfall`, installed through `com.android.vending`. A separate USB smoke on the Pixel 6 Pro with Android 17 cold-started to Bakery tray 1 and showed readable Settings without developer controls. Returning from the background preserved the same visible tray and coin balance. The USB smoke did not start a run, inspect or reset the save, play an ad, purchase anything or change settings. The owner play session is separate evidence. Install-over acceptance, live ad and billing tests, 16 KB runtime and sustained performance remain open. RC9 and later candidates have not been Play-tested by this session.

## Pixel 6 Pro smoke check, 5 December 2026

The connected Pixel 6 Pro ran Android 17 (API 37), at 1440 × 3120 on ARM64 with 4 KB memory pages. The test used the existing sideloaded Android preview **0.7.19, code 46**, package `org.pegfoundry.prototype.preview`. Home loaded, Settings was readable, and backgrounding and returning preserved the visible Bakery tray and coin balance. No gameplay, save reset, install-over update, ad playback or purchase was exercised. This smoke does not close D01–D17 or establish 16 KB runtime compatibility. The separate Play package `com.sungati.sugarfall` was absent at the start of the check.

Use this record for AF-008 (human progression/teaching) and AF-009 (physical phone). Automated runs and desktop screenshots are separate evidence. Leave a result blank until it has actually been observed.

## Session

| Field | Record |
|---|---|
| Tester and date | Pending |
| Phone model / Android version / refresh rate | Pending |
| APK filename / version / SHA-256 | Use the exact manifest for the installed build |
| Previous installed preview / update or clean install | Pending |
| Starting area wallets, unlocked trays and special ownership | Pending |
| Battery / thermal state / battery-saver state | Pending |
| Sound / Reduced Motion settings | Pending |

Use the normal preview update flow to retain progress. Do not reset the player's only save for a fresh-progression experiment; use a separate test device/profile or a deliberate, user-chosen reset. Use the Godot editor for developer area switching and infinite money. Area switching retains each area's independent records. Keep infinite money off during progression measurements.

## CHG-036 source follow-up

The delivered v0.7.6 APK includes the area frames, Jam Burst, tray-8 Second Prism gate, Flow-2 rules and ownership-aware checkpoint restoration. Extend D02/D06 to earned gates, exact charges, failed/duplicate purchases and retained ownership; D03 to every-fifth Jam charge/spent state; D05 to both Prism opportunities; D07/D17 to each themed frame and offer. Check old active-run continuation and new-run HP/rewards separately. Compare normal-wallet earned progression against any explicitly labeled preview early access. A preview test purchase charges no money and cannot verify real Play payment/restore. Public billing acceptance remains U08, outside the current simulated flow. All existing device checks remain Pending.

**CHG-043 delivery:** v0.7.10 adds direct ability-card choices and removes the Home ability purchase offer. Test the two distinct actions, gates and explicit no-charge preview confirmation. The single pulse, More Jam and action cues remain. Retry the Bakery tray-10 finding and retain the installed version with every result. All D01–D17 remain Pending; real billing is not connected.

**CHG-046 delivery:** v0.7.11 adds independent Gelato/Crystal interface artwork and slight area cream-wave variants. Extend D06/D07/D08/D15 to panel/button/HUD readability, green/red/owned upgrade tiles and selected/locked journey medallions. Extend D13/D14 to each area's crest, full coverage and Reduced Motion; Bakery retains the neutral wave. Do not reset the only profile to manufacture states. All D01–D17 remain Pending.

**CHG-047 delivery:** v0.7.12 aligns existing Gelato skins with text, shows only the coin amount on selected eligible nodes, and compacts signature cards into a left title/description/gates column with stacked actions on the right. Extend D06/D07/D15 to actual phone fit, price/state readability, action separation and preview confirmation. Keep all D01–D17 Pending until observed.

**CHG-048 delivery:** v0.7.14 shortens the guide, increases its text by two units and advances explanations with one tap. Peg-hit labels show a gold coin plus the actual earned amount. Extend D07/D08/D13 to fresh-player understanding, gold reward readability, exact earned totals and Reduced Motion. Test an existing guide checkpoint and a fresh/replayed guide using separate profiles. Keep all D01–D17 Pending until observed.

**CHG-049 delivery:** v0.7.15 gives the signature upgrade below Feed 1 a smoothly growing and shrinking backdrop, removes the coin icon from peg earnings while retaining the gold plus and amount, and removes global bottom notifications. Extend D06/D07/D08/D13 to pulse motion/Reduced Motion, correct node interaction, plus-only reward readability and notification absence. All D01–D17 remain Pending until observed.

**CHG-050 delivery:** v0.7.16 explicitly tells the player to destroy every cookie to clear the tray while preserving the short ten-state guide and 28/27/22 text sizes. Extend D07 with an unprompted fresh/replayed-guide check on an isolated profile. Record whether the player understands the complete clear condition. All D01–D17 remain Pending until observed.

## Device checks

Working performance targets: a 60 FPS gameplay target on the recorded device, no sustained slowdown during normal play, no input freeze or crash, and no steadily growing memory use across repeated runs. Record frame timing and the device's supported refresh rate; desktop timings do not satisfy these targets. Log any sustained drop below 50 FPS or hitch over 250 ms as a finding to investigate.

| ID | Action and acceptance | Result / evidence |
|---|---|---|
| D01 | Install over the previous preview. Existing wallets, nodes, selected/unlocked trays and global settings remain. | Pending |
| D02 | Load each area, run a tray, buy an affordable node, leave and revisit. Each area retains its own state. In Bakery, claim eligible More Jam for free, leave/revisit and verify it remains owned without a wallet debit. | Pending |
| D03 | Bakery: drag the dropper across the width; its drop-column cue follows, including near edges. In a new More Jam run, count four normal drops per charged doughnut; specials/fragments must not charge it. Retry tray 10 and record the outcome. | Pending |
| D04 | Gelato: aim left/center/right with a finger. Observe the falling curve up to its first collision. Repeat with both Twin emitters. | Pending |
| D05 | Crystal: aim and ricochet; tap a Prism within four seconds. Live balls duplicate once, including spent-special state. Let an offer expire; check Second Prism. | Pending |
| D06 | Pan/pinch each upgrade map, select deep nodes, inspect cards and press Buy. Extra/canceled touches and drags do not purchase accidentally. Inspect stacked coin/early-access actions on each signature card: correct price/gate, separate touch targets, owned state and the checkout response of the configured store provider. Exercise simulated no-charge confirmation in the Godot editor. Home must have no signature purchase offer. Inspect the signature upgrade below Feed 1 during its backdrop growth/shrink phases and with Reduced Motion. Node selection/purchase targets and pan/zoom stay usable. Inspect the far-end More Jam node/card in locked, free-eligible and owned states; do not reset the only player save to manufacture states. | Pending |
| D07 | Review Help, loadout, Trials, Settings, Pause and clear/fail results. Functional titles, action/state labels and necessary explanations are clear without repeated or decorative prose. Related controls form readable groups; text stays inside panel padding and touch targets feel comfortable at the actual device scale. Settings presents player controls only. Inspect the Watch Ad title and status inside the results button. Verify global bottom notification bars stay absent during navigation and menu actions. Confirm destructive actions and important costs/rewards remain explained. Replay the first guide on an isolated profile: larger text fits, one tap advances an explanation, real aiming/collection/purchase actions remain required, and the player understands both that hitting pegs earns coins and that every cookie must be destroyed to clear the tray. | Pending |
| D08 | Play a crowded late build in each area. Gold plus signs and earned amounts without a coin icon, break effects, catch feedback, timer and the growing coin total remain readable. Verify hit labels match actual credited earnings, including break bonuses and simultaneous special hits. Repeat with Reduced Motion. | Pending |
| D09 | On v0.7.10, listen on speakers and headphones across all three areas: navigation, successful/failed upgrades, run start/pause/resume, launches, hits/breaks/catches, time/Prism/Jam and Twin feedback, rewards and clear/fail outcomes. Check busy late builds for useful cues without harsh stacking or fatigue. Saved Sound off stays silent from startup; mute stops current cues, background is silent and resume does not replay a queue. Record device, volume and build. v0.7.6 remains the earlier audio baseline. | Pending |
| D10 | Background during play, an active pickup and an uncollected result. Resume safely paused; collect once. Repeat after process restart. If a pre-update Bakery Jam checkpoint exists, retain its five-drop cadence; a new More Jam run resumes with four-drop cadence and no duplicate splash. | Pending |
| D11 | Finish a tray with splitter/Prism balls active. The final balls settle and the result appears without hanging or repeated rewards. | Pending |
| D12 | Play for at least 20 minutes, cycling all areas and crowded builds. Record FPS/slow frames, hitches, heat and memory at start/end. | Pending |
| D13 | In every area, move between Home, Upgrades and Settings through the cream wave where used. Confirm a smooth fully covered change, no lost run time, and no purchase/launch from an extra tap. Background during the wave and resume safely; repeat with Reduced Motion. Check Home symbols, the single Settings title and centered control group, and gold plus-only hit earnings without icons or boxes at actual phone scale. Home Play/results follow D16; pause/resume follows D17. | Pending |
| D14 | Record cold launch (process absent), warm launch (activity recreated) and hot return (activity still running). On v0.7.10, assess one grow/brighten/shrink and matching hum per cycle; v0.7.8 retains the earlier double pulse. Check the Android system-icon handoff, warm spotlight and smooth heartbeat brightening/scaling from the lower center, then the cream reveal without a flash or extra action. Listen to the gentle hum on speakers/headphones; saved Sound off must be silent from the first sample, and background/return must not stack voices. Hot return retains state without restarting the studio unnecessarily. Stored Reduced Motion gives a static logo and immediate handoff once loaded. Background during loading/wave; retain the correct area, paused run or uncollected result and collect only once. Record stalls, crops, sound levels and touch issues; preserve the only player save. | Pending |
| D15 | On a tall phone in each area, inspect Home, play, maps, menus, entry and results: the background fills the usable viewport without black bands or an exposed seam. The Tray HUD fits without overlap/cropping. All six cup faces show their current multipliers clearly and stay aligned with the cups, including bonus/late-build values. Record aspect ratio, cutout/navigation-bar behavior and screenshots. | Pending |
| D16 | Press Home Play in each area: the preview tray/cookies zoom and morph into the board while equipment enters, with no cream wipe. End by clear, timeout and Finish & Collect: the result is a modal over the darkened frozen board, without cream. Check no hidden motion, time loss or extra input and exactly-once collection. After process restart, pending earnings/history remain but the window uses an empty themed tray; peg/ball poses are not saved. Repeat with Reduced Motion; D13/D14 menu/startup routes remain intact. | Pending |
| D17 | On v0.7.10-preview, which includes CHG-034, pause each area during moving balls and an active pickup. The sharp pause menu fades in over a gentle full-screen blur/shade, without cream. Resume fades the menu away first, then the blur; gameplay and its timer resume only after both finish. Check tall-screen edges, rapid extra taps/Back, abandon-confirmation and cancel, background/return during opening and closing, and Reduced Motion's immediate settled state. Startup into a saved paused run keeps its cream reveal; ordinary menu and Home/result routes remain D13/D14/D16. Record readability, blur strength, smoothness and input feel. The unchanged public v0.8.0-rc1 packages predate the pause/menu revision. | Pending |

## Normal-wallet progression and teaching

Use `AREA_PROGRESSION_BALANCE.md` for the current targets and synthetic findings when that report is available. Record actual legal purchases; retain failed attempts and route choices. Developer money and manually granted nodes must be off. A simulator's clears do not establish human pacing or comprehension.

### Reported finding — Bakery tray 10

On 3 November 2026, the user reported being unable to clear Bakery tray 10 despite having all upgrades. This is a specific phone difficulty finding, not a completed campaign or device-acceptance pass. The installed build, phone/OS, exact node ownership/loadout, attempts, aim pattern, remaining pegs and timer are unconfirmed.

CHG-040 delivers the More Jam candidate in v0.7.8 and tracks its retest. Keep the report open until the user tries the updated build: record the free node's eligibility/claim, normal-drop Jam frequency, tray 10 outcome and late-tray feel. Preserve the existing profile; do not infer that a synthetic clear resolves the phone report. AF-008 and SF-054 retain this finding; D01–D17 remain Pending.

| Area / tray | Starting upgrades / wallet | Attempt / seconds / clear? | Earned coins | Purchase and remaining wallet | Lesson understood / friction |
|---|---|---|---|---|---|
| Pending | | | | | |

Observe the first encounter with each control without explaining it outside the game. At trays 4, 7 and 10, note whether the stronger material is recognized and whether the next useful purchase is affordable within a reasonable number of retries. Record entry costs between areas separately from in-area spending.

For Gelato, capture the legal path to tray 8 + Power 6, the 3,000-coin Dual Shot purchase, and the Power rebuilding period. For Crystal, record the four-second pickup's discoverability and whether buying Second Prism feels useful. Record confusion or an unfun grind as a finding even if the player eventually clears.

## Current availability

On 3 November 2026, `adb devices -l` returned no attached Android device. No phone installation, listening session, sustained device performance pass or human progression session was performed by the implementation work. AF-008 and AF-009 retain those open acceptance steps.
