# Move Sugarfall to another Windows PC

Sugarfall is the game. `Plinko` is the workspace folder and local Codex project. `PLINKO/project.godot` is the editable game. The game uses Godot 4.6.3 Standard, GDScript, the Compatibility renderer, and a 720 × 1280 portrait reference viewport.

## Open the project on the new PC

1. Copy the workstation ZIP and its `.sha256` file to a private USB drive or other private transfer location. On the new PC, compare the value from `Get-FileHash .\Sugarfall-Workstation-2026-11-30.zip -Algorithm SHA256` with the `.sha256` file.
2. Extract the ZIP to a new, empty directory. This command from PowerShell creates a `Plinko` folder under your Documents folder. Change the destination if a project is already there.

   ```powershell
   $destination = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Plinko'
   if (Test-Path -LiteralPath $destination) { throw "Choose a new empty destination." }
   New-Item -ItemType Directory -Path $destination | Out-Null
   tar.exe -xf .\Sugarfall-Workstation-2026-11-30.zip -C $destination
   if ($LASTEXITCODE -ne 0) { throw "The archive could not be extracted." }
   git -C $destination status --short --branch
   git -C $destination rev-parse --short HEAD
   ```

   The archived source starts at commit `7fdb34a`, with the working README update and the local engineering guide present. Git for Windows is needed for the two Git checks. The repository points to the private `Qriscuit/SugarFall` GitHub repo. Sign in to GitHub on the new PC when you need to fetch or push.
3. Sign in to the Codex desktop app and add or open the extracted `Plinko` folder as a local project. Use the folder containing `AGENTS.md` and `.git`. The game editor opens the nested Godot project in the next step.
4. Install Godot **4.6.3 Standard**. In Godot's Project Manager, import `PLINKO/project.godot`, let it import assets, and press **F5**. Start a Bakery tray and hold the left mouse button to steer. The old Windows shortcuts contain machine-specific paths. [Godot 4.6.3 download](https://godotengine.org/download/archive/4.6.3-stable/)
5. Before testing save migration, run the [isolated Windows test runner](../../tests/run_windows_tests.ps1) with `-Godot` pointing to the console executable from the same Godot download. If you want your old Windows progress, privately copy `%APPDATA%\Godot\app_userdata\Peg Foundry` while the game is closed and restore it after the clean first-launch check. The old folder name preserves save compatibility. Back up any existing destination saves before copying.

The account's project list identified this workspace as a local Codex project. A fresh Codex chat in the extracted folder can continue from the files below. If you use a separate ChatGPT Project, check the same ChatGPT account and workspace on the new machine. ChatGPT offers an optional data export for eligible accounts. [Projects in ChatGPT](https://help.openai.com/en/articles/10169521-projects-in-chatgpt) · [ChatGPT data export](https://help.openai.com/en/articles/7260999-exporting-your-chatgpt-history-and-data)

## How the game was built

The project began as Peg Foundry. The early food-themed game became Sugarfall, then added Gelato Garden in the 0.6 line and Crystal Candyworks in 0.7. Later builds introduced area abilities, Mabel's onboarding, and native Android commerce. In the current game, launch and aim, clear all cookies before time runs out, earn coins, and spend them on the current area's upgrades. Bakery, Gelato Garden, and Crystal Candyworks each have 12 trays, a themed upgrade map, and their own gameplay and economy. The legacy preview package and save folder preserve compatibility with earlier builds.

The development cycle was to define a small play or presentation change, make it in the normal game path, test it against existing saves or isolated fixtures where applicable, and record the outcome alongside its exact build. Use these records when resuming work.

| Question | Where to start |
| --- | --- |
| Where does the game start, and where should I change it? | [Engineering guide](README.md) and [Godot runtime](runtime.md). `startup.tscn` loads `main.tscn`. `scripts/main.gd` coordinates the game and screens. Area JSON and `scripts/area_campaign.gd` drive tray and upgrade progression. |
| How do we create or extend an area? | [AGENTS.md](../../../AGENTS.md), the blank [area template](../../../AREA_CHECKLIST.md), [area status](../../../AREA_STATUS.md), and the [populated area checklists](../areas/). Define the mechanic and tray lessons, record art and reuse, tune the wallet and upgrade cadence, check save behavior, and record Built, Integrated and Verified independently. An extra tray goes in its existing area's register. |
| How did art, economy, and feedback decisions get made? | [Area interface art](../AREA_INTERFACE_ART.md), [tray lessons](../BAKERY_TRAY_LESSONS.md), [onboarding design](../NEW_PLAYER_EXPERIENCE_GDD.md), [economy design](../ECONOMY_RETENTION_DESIGN.md), and [area playtest](../AREA_PLAYTEST.md). `concept-art/` holds art iterations and provenance. |
| What shipped in a build, and what did we test? | [Build history](build-history.md), [build observations](build-observations.md), [build links](../../BUILD_LINKS.txt), and the [launch tracker](../../../outputs/launch-tracker-01a18eec/Sugarfall%20Launch%20Tracker.xlsx). Keep the tracker and corresponding release record current. |
| How do saves, ads, billing, and release builds work? | [Persistence and platforms](persistence-and-platforms.md), [Android release procedure](../ANDROID_RELEASE_BUILD.md), [signing and recovery](../RELEASE_SIGNING.md), and [Google Play readiness](../GOOGLE_PLAY_READINESS.md). |

Selected decisions from earlier Codex chats explain why several patterns exist.

- **Redesign new player onboarding** and **Improve new player experience**. Playtesters skipped small, wordy prompts and misunderstood what peg hits earned. Mabel, close-up prompts, shorter and larger text, and gold `+coins` on direct hits teach aiming, earnings, and the first upgrade. Run comparisons use the earnings before result bonuses and keep history per area.
- **Separate Gelato and Crystal art**. Isolate the shared Bakery UI references before making themed packs. Gelato uses lavender and mint ceramic, Crystal uses aqua sugar glass, and each has themed cream-wave transitions. The prompts and source records are in `concept-art/area-interface-v1/sources.json`.
- **Spread upgrades across a 45% arc**. Simulated runs showed that uniformly doubling or quadrupling costs concentrated repeat play in early Bakery trays. The design explored affordable early upgrades and a wider later purchase cadence, with difficulty also coming from tray layouts and armor. The chat records a proposal. Use current area data to confirm live values.
- **Verify Sugarfall Remove All Ads purchase**. Verified ownership suppresses automatic ads across areas. Optional rewarded ads remain available. The implementation rechecks ownership on launch, resume, and restore. Play-installed checkout and phone acceptance still require live verification.
- **Find Plinko disk usage** and **Build signed Sugar Fall AAB**. Later work checked retained Windows launches, Android emulator touch progression, a clean-source Windows rebuild, and the exact signed Android artifacts. The build ledger records which check applies to which file. Device acceptance has its own evidence.

## Android continuity

- The recorded testing download is **0.7.21-preview, code 48**, `org.pegfoundry.prototype.preview`. After meaningful game changes, increment preview version/code, keep the existing preview signer and package, verify the exact APK, and replace the existing Drive file in place. Read back Drive metadata to confirm file ID, folder, and sharing. Follow `AGENTS.md` and the [preview record](../ANDROID_SUGARFALL_v0.7.21.md).
- The latest recorded signed Play candidate is **0.8.0-rc8, code 49**, `com.sungati.sugarfall`. The [RC8 record](../ANDROID_SUGARFALL_v0.8.0-rc8.md) has its exact hashes and 667 artifact checks. Public release setup requires matching Godot Android templates, JDK 21, Android platform 36, build-tools 36.1.0 and NDK 29.0.14206865. Follow the tracked release procedure, starting with `PLINKO/tools/Setup-AndroidRelease.ps1 -Preflight`.
- Transfer both signing identities securely before retiring the old PC. The current preview key is `tools/Godot-4.6.3/editor_data/keystores/debug.keystore`. The public release key is `private/release-signing/sugarfall-release.keystore`. Use a private, encrypted transfer for the two files and a password manager for the actual release password. The old `signing-credentials.xml` uses Windows DPAPI, so create a new password record under your new Windows account. Follow the [signing notes](../RELEASE_SIGNING.md) and verify the certificate fingerprints against the release and preview records before signing anything on the new PC. Reconnect the same Google Drive, Play Console, and Firebase accounts when needed.
- Physical-phone acceptance, live ads, Play checkout, and remaining Console work stay open in the release records. Start there before making a release decision.

The workstation ZIP carries the Git history, working source tree, launch tracker, original design handoff and research, exported engineering guide and walkthrough, selected local media, and the recorded preview APK and signed RC8 APK/AAB. A plain GitHub clone recovers committed files. The engineering guide and local README update are in the workstation ZIP. The old workstation also holds older build binaries, raw captures, and two tested WIM archives of historical QA snapshots and staging binaries. See [QA archive instructions](../../../verification/ARCHIVE_README.md) for the WIM filenames, hashes, and restore command if you also want to transfer them.

## First Codex chat on the new PC

> This is Sugarfall. Read `AGENTS.md` and `PLINKO/docs/engineering/WORKSTATION_HANDOFF.md`, then follow the linked records for the task I give you. Preserve the existing area workflow, legal player progression, preview signing and Drive identity, and release tracking. Use isolated saves for tests. Report device or account checks separately from source and artifact checks.
