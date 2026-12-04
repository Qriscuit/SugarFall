# Saves, platform services, and release engineering

Current source baseline `7fdb34a`. This chapter follows the code that saves the player's progress, handles Android purchases and ads, and turns project source into a distributable build. Build numbers and pass counts come from the checked release records.

## What Sugarfall saves

Sugarfall stores progress in `user://sugarfall_save.json`. `user://` is Godot's per-application data directory. The desktop project still uses the `Peg Foundry` directory name to find older saves. Android stores its save within the app's installation context, so the preview and public candidate each have a separate profile. [Project settings](../../project.godot) · [Profile data and save code](../../scripts/main.gd#L1668) · [Android package and signing history](../RELEASE_SIGNING.md)

| Part of the profile | What it contains |
| --- | --- |
| Campaign progress | The active area, each area's wallet, purchased upgrades, abilities, tray progress, and the area-entry ledger. `AreaCampaign` captures, validates, and restores these records. |
| Shared settings and history | Sound, Reduced Motion, tutorial state, the last claimed run ID, and a bounded run-comparison history. |
| Unfinished play | A checkpoint with its area, run ID, rules revision, board state, moving objects, timer, aim, and random generator state. |
| Uncollected results | The finished attempt and its earnings, ready for the player to collect in the correct area's wallet. |
| Ad and test state | Native ad counters and reward receipts. The separate preview-simulator fields do not establish ownership of a Google Play product. |

The root save format is **profile version 5**. The run codec has its own version, up to **schema 7**. It selects the schema that matches the run, such as the Crystal launcher state or Bakery's Jam Burst settings. `active_run_rules` separately identifies which version of the gameplay rules to resume. For tests and migrations, check all three values. [Area profile validation](../../scripts/area_campaign.gd#L171) · [Checkpoint encoding and validation](../../scripts/run_snapshot.gd#L64) · [Run rules revisions](../../scripts/flow_rules.gd)

### From play to disk

1. **Start and checkpoint.** The game saves at run start, every five seconds of active play, on explicit pause, on application pause or focus loss, and on an orderly close. The five-second clock waits during transitions and blocking tutorial dialogue. A hard stop can lose the play since the last successful write. [Run loop and notifications](../../scripts/main.gd#L510) · [Start-of-run save](../../scripts/main.gd#L625)
2. **Write the profile.** `save_game()` validates the proposed area records, adds the current run or uncollected result, then calls `write_profile_file()`. The writer flushes and closes a sibling `.tmp` file before renaming it over the canonical file. A failure is reported in the game. Area changes and Reset progress commit their candidate data before applying their new live state. [Save, area transaction, and reset](../../scripts/main.gd#L1617)
3. **Finish, then collect.** A cleared board can still have airborne food and a final catch response. That interval stays resumable. Once the result is ready, the game saves it before attempting an automatic ad. Collection records the run ID, credits the wallet, and saves the updated profile with the pending result cleared. The same run ID guards against loading an already claimed attempt. Trial results do not credit campaign progress. [Finish and collect](../../scripts/main.gd#L1026) · [Pending result restoration](../../scripts/main.gd#L2023)

### From disk back to play

```mermaid
flowchart TD
    A["Read canonical profile or supported legacy file"] --> B{"Does the profile decode?"}
    B -->|No| C["Show recovery message and protect existing file"]
    B -->|Yes| D["Restore the active area and campaign records"]
    D --> E{"Uncollected result?"}
    E -->|Yes| F["Open Results and wait for Collect"]
    E -->|No| G{"Active checkpoint?"}
    G -->|No| H["Open Home"]
    G -->|Yes| I{"Paid ability needs fresh verification?"}
    I -->|Yes| J["Keep checkpoint and offer Restore run"]
    I -->|No| K{"Checkpoint valid?"}
    J -->|Verified| K
    K -->|Yes| L["Open paused run"]
    K -->|No| M["Keep campaign progress and show a resume message"]
```

The save reader accepts known older profile versions. When the canonical file is missing, it can consult the old profile selector and legacy filenames. A successful migration writes the new file and retains the old one. Isolated fixtures with their own save paths never discover the player's legacy files. Unreadable, oversized, unsupported, or invalid area profiles block ordinary saves to protect the original file. Reset progress can replace a blocked profile only through its explicit confirmation. [Profile reader and migration](../../scripts/main.gd#L1882) · [Reset progress implementation](../../scripts/main.gd#L1732)

The run codec validates identity, range limits, content compatibility and cross-field consistency. It hashes the exact board and economy JSON bytes in a fixed order for each area. Known compatible content changes have narrow exceptions. Vector coordinates are stored as numeric pairs, and random seed and state are decimal strings so JSON number conversion cannot lose bits. Restoration returns to the pause screen with gameplay time intact. Transient particles and floating labels are rebuilt as play continues. [Checkpoint codec](../../scripts/run_snapshot.gd) · [Restoring an active run](../../scripts/main.gd#L1817)

A checkpoint that used a paid ability may need the native store to confirm ownership again. While verification is unresolved, Home offers **Restore run** and keeps the original checkpoint protected from ordinary saves. If ownership is confirmed and the checkpoint validates, the game restores it paused. Confirmed absence can end the run while preserving campaign progression. An active run pins its ability state so a background verification change cannot alter its physics midway. [Paid checkpoint recovery](../../scripts/main.gd#L307) · [Purchase proof and restore policy](../monetization/BILLING_PROVIDER.md)

## Android purchases and ads

### From checkout to verified ownership

The three permanent early-access products let a player use a signature ability before earning it through campaign progression. **Remove automatic ads** is a separate permanent product in **Settings → Purchases**. It affects automatic interstitials. A player who owns it can still choose the optional rewarded ad on Results. The preview and public presets use separate ad configurations. Native Play checkout uses the public Android build. [Ability catalog and access](../../scripts/area_ability_access.gd) · [Play product catalog](../../scripts/play_product_catalog.gd) · [Purchases UI](../../scripts/monetization_ui.gd)

```mermaid
sequenceDiagram
    participant G as Game and billing adapter
    participant P as Google Play
    participant V as Firebase HTTPS verifier
    participant D as Firestore
    G->>P: Open checkout or query owned products
    P-->>G: Return purchase state and token
    G->>V: Send signed-in verification request
    V->>P: Read purchase from Android Publisher API
    P-->>V: Return product, option, and purchase status
    V->>D: Record the permanent entitlement by token hash
    V->>P: Acknowledge if needed and check the result
    P-->>V: Confirm acknowledgement
    V-->>G: Return verified proof for the matching purchase
    G->>G: Enable entitlement while the proof is fresh
```

`AreaPlayBilling` accepts proof bound to the exact package, product and purchase token. The client refreshes inventory on launch, foreground return, manual restore, and every 240 seconds while initialized. Verified ownership lasts at most 300 seconds in memory. Temporary failures can leave a still-fresh proof usable. Expiry by itself does not prove that a purchase is absent. Fresh verified absence or revocation withdraws the entitlement. A cold start verifies Play inventory again. [Native billing adapter](../../scripts/area_play_billing.gd) · [HTTPS client and anonymous authentication](../../scripts/firebase_purchase_verifier.gd)

The backend in `server/commerce` uses Firebase Auth, Cloud Functions and Firestore. It checks the purchase against Google Play, records the entitlement before acknowledging, and requires confirmed acknowledgement before returning success. A retry can finish an interrupted acknowledgement without granting a second copy. Firestore stores a hash of the purchase token, with client access denied by the included rules. Restore rechecks ownership with Google. The repository implements polling only, so there is no push refund notification to a dormant client. [Backend implementation](../../../server/commerce/functions/src/service.js) · [Backend ownership and restore contract](../../../server/commerce/README.md) · [Firestore rules](../../../server/commerce/firestore.rules)

The checked-in billing config has no verifier URL, Firebase web API key, or project ID. The recorded RC8 bundle likewise has empty fields, so live checkout is disabled. Real payment and restore need the deployed verifier, Play products, and acceptance on a licensed Android test account. [Checked-in billing config](../../data/monetization_config.json) · [RC8 acceptance record](../ANDROID_SUGARFALL_v0.8.0-rc8.md)

### From Results to an ad and back

- **Consent and readiness.** `AdMobProvider` connects the game to the Poing native SDK. Consent controls requests, and the provider tracks readiness and completion. The preview uses Google demo inventory. The public preset requires production configuration and excludes the preview configuration. The game also exposes privacy options when the provider reports they are required. [Provider](../../scripts/admob_provider.gd) · [Ad profile validation](../../scripts/admob_config.gd)
- **Automatic interstitial.** A newly completed and saved campaign result is eligible after four completed attempts and 120 seconds of active campaign play, subject to native readiness. A billing-configured app requires fresh confirmed absence or revocation of the ad-removal product before showing one. A background checkpoint, resumed result, or Trial never opens this placement. [Ad cadence and persistence](../../scripts/native_ad_service.gd#L59) · [Game placement rules](../../scripts/main.gd#L1123)
- **Optional bonus.** The player chooses a rewarded ad from Results for a bonus equal to 50% of base run coins, rounded down. A separate milestone payout stays outside that calculation. The actual earned-reward callback must match the pending request, save profile, area, and run. The game stores the receipt before making the bonus collectable. Closing an ad without earning the reward grants no bonus. [Reward receipts](../../scripts/native_ad_service.gd#L141) · [Result payout](../../scripts/main.gd#L1094)

## From source to a build

### Export paths and package identities

| Preset or record | Output | Current recorded identity |
| --- | --- | --- |
| `Windows` | Windows x64 executable with an embedded Godot resource pack. Distributed Windows previews also have portable archives. | Latest Windows preview `0.7.19` |
| `Android Preview` | Signed APK for direct tester installation. Gradle export uses the official Godot release engine and the native demo ad configuration. | `org.pegfoundry.prototype.preview`, `0.7.21-preview`, code `48` |
| `Android Release Candidate APK` | Signed APK for direct release-candidate checks. | `com.sungati.sugarfall`, `0.8.0-rc8`, code `49` |
| `Android Release Candidate AAB` | Signed upload bundle for the Play Console. | Same public package, version, and code as the release APK |

The repository also defines legacy Android, Linux and Web presets. The release records identify what was actually produced. Earlier RC1–RC6 packages used `com.qriscuit.sugarfall`. Test current and historical Android builds in separate app contexts where the package differs. Reusing a preview package requires its established signing identity and the correct increasing version code for upgrades. [Export presets](../../export_presets.cfg) · [Build links and artifact hashes](../../BUILD_LINKS.txt) · [Windows preview record](../WINDOWS_SUGARFALL_v0.7.19.md)

### Windows and private preview exports

For Windows, import the project with Godot 4.6.3 and install its matching Windows export template. The current `Windows` preset embeds the resource pack in the executable. The command below exports the current tree to a new scratch directory, so the output does not replace a historical preview. A rebuild is a new artifact even when its source matches a prior release. [Windows preset](../../export_presets.cfg) · [Historical rebuild commands](../EXPORT_NOTES.md#rebuild-from-source)

```powershell
$engine = Resolve-Path .\tools\Godot-4.6.3\Godot_v4.6.3-stable_win64_console.exe
$output = Join-Path ([IO.Path]::GetTempPath()) ('sugarfall-windows-' + [Guid]::NewGuid())
New-Item -ItemType Directory -Path $output | Out-Null
& $engine --headless --path .\PLINKO --export-release Windows (Join-Path $output 'Sugarfall.exe')
```

For the shared APK, select `Android Preview` and export the official release engine through Gradle. The preset emits an unsigned APK. Align it, sign it with the established preview key, then check package, version, signing fingerprint, resource payload, and Google demo ad configuration. Publishing the preview is an in-place replacement of the existing tester file. Confirm the Drive metadata and retain the exact local artifact hash. [Preview preset](../../export_presets.cfg#L113) · [Preview artifact and delivery record](../ANDROID_SUGARFALL_v0.7.21.json)

### Public build sequence

1. **Check tools and the preset.** `Setup-AndroidRelease.ps1 -Preflight` checks the installed Godot 4.6.3 templates, JDK 21, Android SDK, the matching package/version in both public presets, and the production ad configuration. The current native presets use ARM64, minimum SDK 24 and target SDK 36.
2. **Prepare and export.** `android_release.py` resolves and reuses the Gradle dependencies, records source hashes, and runs the Godot exporters into a new output directory. It checks for source drift. The APK and AAB are still unsigned at this point.
3. **Verify the signing identity and sign.** `Build-AndroidRelease.ps1` loads the existing owner-protected signing material only after export, verifies the public certificate fingerprint, runs `zipalign` and `apksigner` for the APK, and signs the AAB with `jarsigner`. The wrapper clears the signing environment after use.
4. **Verify the exact files.** `verify_android_release.py` checks signatures, package/version, SDK settings, resource payload, native libraries and alignment, and bundle structure. The output directory includes the source hash manifest, logs, hashes, public certificate, and `verification/validation.json`.
5. **Deliver and test.** The AAB is the Play test-track upload. The APK is the directly installable artifact. The preview follows a separate delivery record that preserves the preview signing identity and the existing private Drive file. A successful export, signature, or upload does not establish physical device acceptance.

[Build commands and prerequisites](../ANDROID_RELEASE_BUILD.md) · [Export implementation](../../tools/android_release.py) · [Signing wrapper](../../tools/Build-AndroidRelease.ps1) · [Exact-file verifier](../../tools/verify_android_release.py) · [Preview delivery record](../ANDROID_SUGARFALL_v0.7.21.md)

## QA that can be rerun from source

| Evidence | What it answers | Entry point |
| --- | --- | --- |
| Headless game and save regression | Do campaign transitions, checkpoints, migration and reward collection behave as expected with isolated profiles? | [Windows runner](../../tests/run_windows_tests.ps1), [resume checks](../../tests/resume_qa.gd), [Gelato migration fixtures](../../tests/fixtures/README.txt) |
| Public policy regression | Are developer and simulation controls gated in exported public builds, and do the intended runtime policies remain? | [Public QA exporter](../../tools/run_public_release_qa.py), [public policy checks](../../tests/public_release_qa.gd) |
| Billing and ads fixtures | Can the client handle verified, pending, cancelled, expired, and restored purchases? Do rewarded callbacks bind to the right result? | [Native billing checks](../../tests/native_billing_qa.gd), [paid restore checks](../../tests/purchase_restore_qa.gd), [remove-ads checks](../../tests/remove_ads_qa.gd), [native ads checks](../../tests/native_ad_integration_qa.gd) |
| Backend and package validation | Does the server contract handle stored entitlements and errors, and do the exact signed files match the release configuration? | [Backend tests](../../../server/commerce/README.md#local-tests), [artifact verifier](../../tools/verify_android_release.py) |
| Physical device acceptance | Does the installed build behave correctly with real input, process interruption, Android audio, test ads, and licensed Play purchases? | [Play readiness record](../GOOGLE_PLAY_READINESS.md), [account/device acceptance](../monetization/ACCOUNT_SETUP.md) |

From the repository root, run a focused Windows regression with the installed console editor.

```powershell
.\PLINKO\tests\run_windows_tests.ps1 `
  -Godot .\tools\Godot-4.6.3\Godot_v4.6.3-stable_win64_console.exe `
  -Suites resume,final-ball-drain,reset-progress,gelato-shop-migration
```

The runner creates a disposable source copy in a fresh output directory, assigns it a separate save namespace and child-process data directories, then checks the path Godot reports before fixtures run. It imports resources and stores per-suite logs and `summary.json`. Reuse the tracked runner and fixtures to reproduce a test. Preserve the report and any unique screenshots that support a claim. A copied project or mutable import cache is useful for reproducing a particular historical run when its exact source is otherwise unavailable. [Windows runner isolation setup](../../tests/run_windows_tests.ps1#L32) · [Example synthetic fixtures](../../tests/fixtures/README.txt)

The RC8 record reports 667 exact-artifact checks and 741 isolated Godot checks, including 35 for ad removal. The preview record reports 632 artifact checks and eight Drive metadata checks. Those are historical recorded results for the named artifacts. Real Android checkout, install and interrupted-run acceptance remain open in the release records. [RC8 release evidence](../ANDROID_SUGARFALL_v0.8.0-rc8.md) · [0.7.21 preview evidence](../ANDROID_SUGARFALL_v0.7.21.md)
