# Sugarfall release business requirements

Status: working release baseline, 5 December 2026. This document gathers the intended outcome and decisions still needed. It does not approve a release or replace the [launch tracker](../../outputs/launch-tracker-01a18eec/Sugarfall%20Launch%20Tracker.xlsx), [area status](../../AREA_STATUS.md), or dated build records.

## Outcome and scope

Prepare Sugarfall for its first public Google Play launch as a free game with **both ads and optional paid purchases**, for the owner's intended audience of **13 and older**. Both commercial paths must be configured and accepted before the public launch decision. The recorded campaign has three themed areas—Bakery, Gelato Garden and Crystal Candyworks—with 12 trays each. Players aim and drop food, earn coins, buy upgrades and progress through the campaign. The three area abilities can also be earned through play. The launch ending, replay purpose and explicit exclusions need a decision. [Launch objective](LAUNCH_OBJECTIVE.md) · [Release queue](GOOGLE_PLAY_READINESS.md).

The game should also have a polished, legible desktop presentation suitable for comparison with commercial PC games. This is a presentation and usability objective; Steam distribution, a Steam SDK, achievements, cloud saves, controller support and a PC commercial model have not been decided. A Windows export or attractive desktop presentation alone is not evidence of Steam readiness.

If Steam distribution is selected, ship its desktop build without automatic or rewarded advertising. Valve does not support paid in-game advertising models or rewards for engaging with ads. Review the current [Steam advertising policy](https://partner.steamgames.com/doc/marketing/advertising) before release. The Play build continues to use configured production inventory; the shared preview retains its isolated safe SDK configuration. Live playback and consent still need device acceptance.

## Player and business needs

| ID | Need | Acceptance evidence needed | Current status |
| --- | --- | --- | --- |
| BR-01 | A new player understands aiming, earning and clearing a tray without coaching. | Fresh-player observations on the release candidate, including the first guide and first upgrade; record confusion and fixes. | Guide implemented and software-tested; uncoached phone understanding remains open. [Phone protocol](AREA_PLAYTEST.md). |
| BR-02 | Players can progress through all 36 trays using earned rewards and legal purchases. | Set pacing targets; record fresh-wallet runs, purchases, retries, gates and final clears, with human results separate from simulations. | Current Flow-2 legal progression and the reported Bakery tray-10 difficulty remain open. [Area status](../../AREA_STATUS.md) · [Progression balance](AREA_PROGRESSION_BALANCE.md). |
| BR-03 | Play is readable, responsive and stable on supported devices. | Agree supported device and performance targets; complete physical-device interaction, readability, audio, interruption, save and sustained-play checks. | D01–D17 are pending in the recorded [phone protocol](AREA_PLAYTEST.md); desktop and static checks are not phone acceptance. |
| BR-04 | Player progress and collected rewards survive ordinary interruptions and updates. | Isolated-profile checks plus actual Play-delivered install/update, background, restart and pending-result tests on Android. | Source-level evidence exists; physical Android process and install-over acceptance remain open. [Interrupted runs](INTERRUPTED_RUNS.md) · [Phone protocol](AREA_PLAYTEST.md). |
| BR-05 | Optional monetization delivers verified benefits. Teen advertising uses safeguards for each launch market. | Verify purchases, restore, refund or revocation, age and region rules, and ad placement behavior on the Play-installed build. | Paid Jam Burst and its restore passed against the production verifier. Play shows all four approved options active. The three new items still need Pixel checkout. [Account setup](monetization/ACCOUNT_SETUP.md) · [Teen ads plan](store/PRIVACY_RELEASE_REVIEW.md#teen-ads-release-plan). |
| BR-06 | Players can understand what the public game offers and obtain support. | Approve truthful copy and actual-device screenshots, asset rights, privacy policy, support contact and store declarations. | Draft assets and copy exist; final Android review and account entries remain open. [Store copy](store/STORE_COPY.md) · [Screenshot plan](store/SCREENSHOT_PLAN.md). |
| BR-07 | A release can be rebuilt, signed, tested and recovered. | Recover and verify the existing signing identity and portable backup, build the exact configured candidate, verify its artifacts and test the actual distribution path. | RC8 is a recorded local candidate; its binary and private signing material are absent from this clone. Backup and Console signing roles remain unconfirmed. [Signing](RELEASE_SIGNING.md) · [RC8](ANDROID_SUGARFALL_v0.8.0-rc8.md). |
| BR-08 | Desktop presentation is coherent and usable at the chosen window sizes and input methods. | Agree supported desktop resolutions and input scope, inspect the full player journey in a nondebug build, and resolve clipping, input and readability findings. | Historical Windows builds and captures exist; current end-to-end desktop acceptance is open. [Windows record](WINDOWS_SUGARFALL_v0.7.19.md). |
| BR-09 | Purchase actions are understandable and do not advertise an unavailable setup. | Verify earned routes remain usable, paid controls appear for a configured public store and restoration is discoverable during provider outages; test actual Play prices and transactions. | Current source gates public paid controls on verifier configuration; real products, backend and device acceptance remain open. [Purchase UI](../scripts/area_ability_ui.gd) · [Account setup](monetization/ACCOUNT_SETUP.md). |

## Decisions required

- Launch ending, replay purpose and exclusions; campaign pacing and acceptable retry targets.
- Countries, languages, supported devices and measurable performance targets; assess age-related consent for the confirmed 13+ audience in the chosen regions.
- Final product prices, regions and ad placements, including the price of Remove automatic ads.
- Public privacy policy and support contacts; applicable account, billing and service configuration.
- An approved public privacy-policy URL. Settings contains a conditional link when `privacy_policy_url` is HTTPS; its configuration is empty and device acceptance remains open.
- Desktop resolutions and input support. Separately decide whether Steam distribution is in scope, along with any platform services and PC pricing model.

## Release decision

Use the [release readiness checklist](RELEASE_READINESS_CHECKLIST.md) and evidence for the exact candidate. A signed or Drive-delivered artifact does not establish physical-phone acceptance, live purchases, Play approval or a public launch. Recheck current store requirements and actual Console state at submission; the dated [Google Play queue](GOOGLE_PLAY_READINESS.md) contains historical candidate references.
