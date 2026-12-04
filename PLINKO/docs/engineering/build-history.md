# Build history

This index follows the packaged game from the Peg Foundry preview through Sugarfall's current Android release candidate. Each row identifies a local build, the change it introduced, and the record that documents its evidence. Android preview version labels carry the `-preview` suffix. Android version codes are integers used for update ordering.

## Build families in this workspace

| Build family | Current local build | How it is used |
| --- | --- | --- |
| Android preview | `0.7.21-preview`, code 48 | Private tester APK, package `org.pegfoundry.prototype.preview`. Build records describe delivery through the same Drive file ID. Install newer builds of this identity over the previous preview to keep its app data. [Preview record](../ANDROID_SUGARFALL_v0.7.21.md) |
| Android Play candidate | `0.8.0-rc8`, code 49 | Signed APK for direct installation and signed AAB for Play, package `com.sungati.sugarfall`. The AAB is the Play submission artifact. Live checkout requires verifier and product configuration and testing through a Play track. [Candidate record](../ANDROID_SUGARFALL_v0.8.0-rc8.md) |
| Windows portable | `0.7.19` | Local x64 ZIP and extracted executable. The last Windows Drive delivery listed in the build links is `0.6.1`. [Windows record](../WINDOWS_SUGARFALL_v0.7.19.md) · [Build links](../../BUILD_LINKS.txt) |

Preview and Play package identities install separately and maintain separate app data. Public candidates through RC6 used `com.qriscuit.sugarfall`. RC7 and RC8 use `com.sungati.sugarfall` following the owner's report of the required Play package. The legacy `Android` preset still names `0.5.0` and `org.pegfoundry.prototype`. The available packaged history in this index starts at `0.5.1-preview`. [Export presets](../../export_presets.cfg) · [Signing and identity](../RELEASE_SIGNING.md)

## Local artifact inspection

On 27 November 2026, 67 local files matched both the recorded size and SHA-256. That covers 40 Android preview APKs, eight signed APK/AAB pairs, five Windows ZIP/EXE pairs, and the RC7 native-symbols ZIP. The version tables link to the corresponding checksum records.

Android SDK `aapt2 dump badging` read all 48 canonical APKs. Their package names, version names and version codes matched the release records. All 48 declared ARM64 as the only native ABI and target SDK 36. An x86_64 emulator needs ARM translation to run these packages. APK inspection describes the packaged files. Device and desktop interaction results are recorded with the walkthrough.

To inspect the recorded preview from the workspace root, use the installed SDK build tools.

```powershell
$toolchain = Get-Content -LiteralPath 'tools/android-release-cache/toolchain.json' -Raw | ConvertFrom-Json
$apk = 'PLINKO/builds/Sugarfall-v0.7.21-Android-Preview-2026-11-10.apk'
Get-FileHash -LiteralPath $apk -Algorithm SHA256
& (Join-Path $toolchain.build_tools 'aapt2.exe') dump badging $apk
```

## Windows portable releases

Each row has an extracted `Sugarfall.exe` and a matching versioned ZIP under `PLINKO/builds`. The executable embeds the Godot game data. These five packages make it possible to observe the desktop game at distinct stages of development with isolated profiles. The evidence column describes tests recorded at packaging time. New launch evidence is recorded with the build walkthrough.

| Version | Build date | What it shows | Recorded evidence |
| --- | --- | --- | --- |
| 0.5.4 | 23 Oct 2026 | Bakery economy tuning. The next-area requirement was visible and locked before Gelato content existed. | 87 behavior checks on the exact embedded PCK and two native release smoke cases. [Manifest](../WINDOWS_SUGARFALL_v0.5.4.json) |
| 0.6.0 | 24 Oct 2026 | Gelato Garden joins Bakery with twelve authored boards, a one-time 400,000 Bakery coin entry and a separate wallet and upgrade state. | 186 embedded-PCK checks and two native release smoke cases. [Manifest](../WINDOWS_SUGARFALL_v0.6.0.json) |
| 0.6.1 | 24 Oct 2026 | The winding upgrade map has 62 tiers and 81 routes. Bakery and Gelato have 24 fixed irregular peg layouts between them. The build lowered Gelato entry to 40,000 coins. | 199 embedded-PCK checks, two native release smoke cases and 14 rendered captures. [Manifest](../WINDOWS_SUGARFALL_v0.6.1.json) |
| 0.7.13 | 5 Nov 2026 | Hold left-click and move to steer. Click or drag over the time pickup. This version is represented by Windows artifacts in the local release records. | The exact executable initialized OpenGL and loaded resources with isolated APPDATA. The release record leaves live mouse acceptance open. [Record](../WINDOWS_SUGARFALL_v0.7.13.md) |
| 0.7.19 | 10 Nov 2026 | The Windows executable uses the Mabel portrait across six icon sizes. | The ZIP and standalone EXE matched. An isolated offscreen launch reached OpenGL. The release record leaves interactive acceptance open. [Record](../WINDOWS_SUGARFALL_v0.7.19.md) |

The `0.7.13` build also has a local `.7z` copy. The build record supplies checksums for its ZIP and executable. The historical Drive delivery record cites a 100 MiB connector limit for the `0.7.13` ZIP. [Windows delivery records](../../BUILD_LINKS.txt)

## Android preview releases

Every row below has an APK under `PLINKO/builds`. The per-build records identify the APK digest, package and version code. Their physical Android acceptance fields are open. The checks recorded across builds cover payloads, Android metadata, native dependencies and UI. [Phone playtest protocol](../AREA_PLAYTEST.md)

### Bakery and Gelato foundations

| Version | Code | What changed | Record |
| --- | ---: | --- | --- |
| 0.5.1 | 6 | Food-art build delivered as Peg Foundry Preview under a separate app identity from the older prototype. It used simulated ads and purchases. | [Manifest](../ANDROID_PREVIEW_v0.5.1.json) |
| 0.5.2 | 7 | Renamed the app Sugarfall and added donut-and-cookie launcher resources. The preview's existing package and signing identity supported installation over 0.5.1. | [Manifest](../ANDROID_SUGARFALL_v0.5.2.json) |
| 0.5.3 | 8 | Added twelve cookie damage images in place of peg health rings. Collecting results returned the player Home. | [Manifest](../ANDROID_SUGARFALL_v0.5.3.json) |
| 0.5.4 | 9 | Increased starting and late upgrade prices and displayed the locked 400,000-coin gate to the planned next area. | [Manifest](../ANDROID_SUGARFALL_v0.5.4.json) |
| 0.6.0 | 10 | Added Gelato Garden, twelve boards, an entry purchase and independent area wallets and upgrades. | [Manifest](../ANDROID_SUGARFALL_v0.6.0.json) |
| 0.6.1 | 11 | Added fixed irregular layouts in Bakery and Gelato, a winding upgrade map and lower Gelato entry cost. | [Manifest](../ANDROID_SUGARFALL_v0.6.1.json) |
| 0.6.2 | 12 | Replaced the winding layout with a compact 120-degree arc and three independent upgrade routes. | [Manifest](../ANDROID_SUGARFALL_v0.6.2.json) |
| 0.6.3 | 13 | Revealed purchased upgrades and only the next eligible upgrade on each route. | [Manifest](../ANDROID_SUGARFALL_v0.6.3.json) |
| 0.6.4 | 14 | Framed newly revealed upgrade nodes with a short camera move after purchase. | [Manifest](../ANDROID_SUGARFALL_v0.6.4.json) |
| 0.6.5 | 15 | Selected the next upgrade automatically when a purchase revealed exactly one direct successor. | [Manifest](../ANDROID_SUGARFALL_v0.6.5.json) |
| 0.6.6 | 16 | Added developer-only area switching with independent progression across restarts. | [Manifest](../ANDROID_SUGARFALL_v0.6.6.json) |
| 0.6.7 | 17 | Solved Gelato's gravity-affected aim, drew the dotted flight preview, and shared the reachable target between Twin launchers. | [Manifest](../ANDROID_SUGARFALL_v0.6.7.json) |
| 0.6.8 | 18 | Gave Gelato its U-shaped map, separate illustrated backdrop and its own camera bounds. | [Manifest](../ANDROID_SUGARFALL_v0.6.8.json) |
| 0.6.9 | 19 | Exposed Twin launchers as a selectable shop node attached to Power 3. | [Manifest](../ANDROID_SUGARFALL_v0.6.9.json) |
| 0.6.10 | 20 | Added optional side branches and moved Twin to Power 6 with a tray-8 gate and 3,000-coin cost. | [Manifest](../ANDROID_SUGARFALL_v0.6.10.json) |
| 0.6.11 | 21 | Capped damage coins per peg, kept break rewards separate, and raised the first Impact hit's multiplier. | [Manifest](../ANDROID_SUGARFALL_v0.6.11.json) |
| 0.6.12 | 22 | Replaced the U-garden routes with two branched stems and six terminal routes. | [Manifest](../ANDROID_SUGARFALL_v0.6.12.json) |
| 0.6.13 | 23 | Narrowed the winding garden and stored purchased Gelato slot IDs individually. Each purchase reveals its own children. | [Manifest](../ANDROID_SUGARFALL_v0.6.13.json) |
| 0.6.14 | 24 | Replaced Gelato's purple ground with a cream-and-mint ceramic floor and an ivory edge fade. | [Manifest](../ANDROID_SUGARFALL_v0.6.14.json) |

### Three-area game and native commerce

| Version | Code | What changed | Record |
| --- | ---: | --- | --- |
| 0.7.0 | 25 | Added Crystal Candyworks with twelve boards, straight constant-speed throws and a separate area profile and checkpoint state. | [Manifest](../ANDROID_SUGARFALL_v0.7.0.json) |
| 0.7.1 | 26 | Added the Crystal Prism cue, corrected Gelato Help and wrote Bakery tray teaching briefs. | [Manifest](../ANDROID_SUGARFALL_v0.7.1.json) |
| 0.7.2 | 27 | Added the shared cream-wave transition and input gating during page changes. | [Manifest](../ANDROID_SUGARFALL_v0.7.2.json) |
| 0.7.3 | 28 | Added the studio still and heartbeat intro and used real threaded loading behind it. | [Manifest](../ANDROID_SUGARFALL_v0.7.3.json) |
| 0.7.4 | 29 | Restored the Home-to-tray morph and presented results over the frozen board. | [Manifest](../ANDROID_SUGARFALL_v0.7.4.json) |
| 0.7.5 | 31 | Simplified Pause and Settings. Pause fades in over blurred gameplay and Resume clears the blur before clocks restart. | [Manifest](../ANDROID_SUGARFALL_v0.7.5.json) |
| 0.7.6 | 32 | Added themed menus, Bakery Jam Burst and earned or simulated early access to area abilities. New late campaign runs used Flow rules 2. | [Manifest](../ANDROID_SUGARFALL_v0.7.6.json) |
| 0.7.7 | 33 | Added 33 cached action WAVs with area-specific sounds and a bounded voice pool. | [Manifest](../ANDROID_SUGARFALL_v0.7.7.json) |
| 0.7.8 | 34 | Added the free More Jam milestone. Eligible Bakery players can increase the jam cadence from every fifth ordinary launch to every fourth. | [Manifest](../ANDROID_SUGARFALL_v0.7.8.json) |
| 0.7.9 | 35 | Replaced the double heartbeat with one studio pulse and one matching hum swell per cycle. | [Manifest](../ANDROID_SUGARFALL_v0.7.9.json) |
| 0.7.10 | 36 | Put coin and simulated early-access purchase actions directly on the ability cards. | [Manifest](../ANDROID_SUGARFALL_v0.7.10.json) |
| 0.7.11 | 38 | Added independent UI atlases and themed cream waves for Gelato and Crystal. | [Manifest](../ANDROID_SUGARFALL_v0.7.11.json) |
| 0.7.12 | 39 | Aligned Gelato labels, displayed costs on selected upgrade nodes and rearranged signature cards into two columns. | [Manifest](../ANDROID_SUGARFALL_v0.7.12.json) |
| 0.7.14 | 40 | Shortened Mabel's tutorial to ten states, increased the dialogue text size, and improved positive coin feedback and first-upgrade selection. | [Manifest](../ANDROID_SUGARFALL_v0.7.14.json) |
| 0.7.15 | 41 | Added pulsing highlights on signature upgrade nodes, showed peg earnings as gold amounts, and removed the global bottom notification layer. | [Manifest](../ANDROID_SUGARFALL_v0.7.15.json) |
| 0.7.16 | 42 | Made the tutorial say to destroy every cookie and clear the tray before time runs out. | [Manifest](../ANDROID_SUGARFALL_v0.7.16.json) |
| 0.7.17 | 44 | Integrated native permanent ability purchases, AdMob and UMP, durable ad rewards and paid-run recovery. The preview used demo ads. | [Manifest](../ANDROID_SUGARFALL_v0.7.17.json) |
| 0.7.18 | 45 | Delivered a new preview with demo inventory alongside the production-ad RC4 candidate. | [Manifest](../ANDROID_SUGARFALL_v0.7.18.json) |
| 0.7.19 | 46 | Added the Mabel portrait and doughnut silhouette Android launcher resources. | [Manifest](../ANDROID_SUGARFALL_v0.7.19.json) |
| 0.7.20 | 47 | Restricted developer settings and simulated commerce to the editor and fitted Watch Ad text inside the result button. | [Manifest](../ANDROID_SUGARFALL_v0.7.20.json) |
| 0.7.21 | 48 | Updated the public purchase-verifier package contract while preserving the independent preview package. This is the latest preview in the build ledger. | [Manifest](../ANDROID_SUGARFALL_v0.7.21.json) |

## Android Play candidates

The release records use artifact checks to show that the intended runtime and native libraries reached the signed APK and AAB. The physical-phone and Play acceptance fields remain open in those records.

| Candidate | Code | What changed | Recorded verification and delivery |
| --- | ---: | --- | --- |
| 0.8.0-rc1 | 30 | Established the public export policy and disabled QA-only controls and simulated commerce in the candidate. | Signed local APK and AAB. Recorded 508 payload, 16 Android metadata, and 30 bundle checks. [Record](../ANDROID_SUGARFALL_v0.8.0-rc1.md) |
| 0.8.0-rc2 | 37 | Added repeatable preflight, dependency preparation, unsigned export, protected signing and exact verification. Packaged the 0.7.10-era runtime. | 344 artifact checks. Canonical pair is attempt 03. Private Drive delivery and metadata readback are recorded. [Record](../ANDROID_SUGARFALL_v0.8.0-rc2.md) |
| 0.8.0-rc3 | 43 | Added native permanent ability purchases, demo AdMob, UMP, durable ad receipts and paid-run recovery. | 652 artifact checks. Canonical pair is attempt 02. Private Drive delivery and metadata readback are recorded. [Record](../ANDROID_SUGARFALL_v0.8.0-rc3.md) |
| 0.8.0-rc4 | 45 | Configured production AdMob app and ad unit IDs for the public package. | 663 checks on the local pair. Play upload, AdMob review, consent and device playback were open. [Record](../ANDROID_SUGARFALL_v0.8.0-rc4.md) |
| 0.8.0-rc5 | 46 | Added the Mabel launcher icon to the Play candidate. | 665 checks on the local pair. [Record](../ANDROID_SUGARFALL_v0.8.0-rc5.md) |
| 0.8.0-rc6 | 47 | Limited developer features to the editor and adjusted Watch Ad text. | 665 checks on the local pair. [Record](../ANDROID_SUGARFALL_v0.8.0-rc6.md) |
| 0.8.0-rc7 | 48 | Changed the public package, provider identifiers and purchase-verification contract to `com.sungati.sugarfall`. | 665 checks on the local pair. Code 48 also has a verified native-symbol ZIP. [Record](../ANDROID_SUGARFALL_v0.8.0-rc7.md) |
| 0.8.0-rc8 | 49 | Added Remove automatic ads purchase and restore. Verified owners skip automatic ads and can still choose rewarded ads. | 667 checks on the local signed attempt-02 pair. Live checkout needs the verifier, active product and Play-installed acceptance. [Record](../ANDROID_SUGARFALL_v0.8.0-rc8.md) |

### Local QA and staging artifacts

- RC2 has three local attempts. RC3 has two. RC8 attempt 01 contains unsigned outputs, and the signed RC8 pair comes from attempt 02. Release manifests identify which attempt supplied the verified artifacts. Build logs and validation JSON record what each attempt did. [RC2 manifest](../ANDROID_SUGARFALL_v0.8.0-rc2.json) · [RC3 manifest](../ANDROID_SUGARFALL_v0.8.0-rc3.json) · [RC8 record](../ANDROID_SUGARFALL_v0.8.0-rc8.md)
- The local Remove Ads QA group under `PLINKO/builds/remove-ads-public-qa-c6ca6b8c` contains Windows public, public-debug, and legacy-developer executables and their logs. The separate `remove-ads-android-preflight-9f1a1779` directory contains build-tool preflight logs and JSON. These are test and staging records alongside the release ledger.
- Older policy executables are grouped under `verification/release-candidate-v080`, `release-candidate-v080-rc2`, `public-rc3-20261105`, `public-release-qa-20261110`, and the `developer-access-20261110` and `developer-access-final-20261110` runs. The public and debug variants exercise policy and provider routing on Windows. [RC2 policy checks](../PUBLIC_RELEASE_RC2_POLICY_VALIDATION.json) · [Native commerce status](../NATIVE_MONETIZATION_STATUS.md)
- Some Android verification folders contain superseded work products, such as Gelato art attempts for 0.6.9 and 0.6.10, an APK from a failed 0.7.17 audit, and unsigned 0.7.20 and RC1 exports. Storefront and trailer folders also contain Windows builds used to stage captures. Their labels and directory context distinguish their purpose in the production record. [Storefront capture record](../store/STORE_ASSETS_20261105.md) · [Trailer capture record](../store/TRAILER_V4.md)
- The verification folder contains historical renderer captures, logs, and isolated projects or binaries. The local QA archives include isolated projects and duplicate staging files. The workstation's `verification/ARCHIVE_README.md` describes how to restore a historical snapshot for a later comparison.

## Trace a package back to source

Start with the version manifest. Find its APK, AAB or Windows executable, compare the file's SHA-256, then read the source commit or the frozen input manifest when present. The repository's first source commit is `1ab3cef`. The `v0.8.0-rc1` tag points to `1bf3632`, and the RC1 source was independently recovered from GitHub. The earlier builds' manifests and retained test projects are the available historical evidence for changes that predate the source import. [Source recovery](../SOURCE_CONTROL.md)

The 0.7.6, 0.7.7, 0.7.8, 0.7.9 and 0.7.10 preview manifests identify source revisions `ed1d2f4`, `1bdf3ea`, `94e3eed`, `dbbb529` and `923dd30`. Later previews sometimes share a base commit and record frozen application inputs separately. Follow that source freeze when comparing exact versions. Use the current local artifact ledger and export presets to select the next build. [Export presets](../../export_presets.cfg) · [Build ledger](../../BUILD_LINKS.txt) · [Build procedure](../ANDROID_RELEASE_BUILD.md)
