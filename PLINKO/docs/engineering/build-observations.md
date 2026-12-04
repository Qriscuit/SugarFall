# Build walkthrough and observations

The [build history](build-history.md) records what changed in each version. This chapter shows the screens those artifacts actually rendered. It also uses the current source to illustrate states that a short launch does not reach.

## What the Windows builds show

On 27 November 2026, each retained Windows executable opened in its own temporary profile. Godot recorded five seconds of the actual game viewport at 30 frames per second. All five executables initialized OpenGL and exited normally after recording. The final frame in each row is frame 149, or just under five seconds after capture began. [Launch records and artifact hashes](assets/windows-launches.json)

| Windows version | What opened in a fresh profile | Capture |
| --- | --- | --- |
| 0.5.4 | Bakery tray 1 of 12. Eight cookies form two rows. The initial wallet is zero and Play and Upgrades are available. | [First screen](assets/windows-0.5.4-first-screen.png) |
| 0.6.0 | The fresh Bakery screen matches the 0.5.4 view. Gelato is a later campaign unlock in this build. | [First screen](assets/windows-0.6.0-first-screen.png) |
| 0.6.1 | Bakery still opens directly. The first tray now places cookies in a staggered layout. | [First screen](assets/windows-0.6.1-first-screen.png) |
| 0.7.13 | Mabel's first dialogue dims the tray, highlights its cookies and offers Skip intro. The tray header identifies Bronze and the peg health. | [First screen](assets/windows-0.7.13-first-screen.png) |
| 0.7.19 | Mabel's first instruction points to Play. The dimmed overlay exposes the action the player needs to take. | [First screen](assets/windows-0.7.19-first-screen.png) |

![Windows 0.5.4 Bakery screen with eight cookies in two rows](assets/windows-0.5.4-first-screen.png)

*Windows 0.5.4 opens directly to the first Bakery tray.*

![Windows 0.6.1 Bakery screen with the first tray's staggered cookie positions](assets/windows-0.6.1-first-screen.png)

*Windows 0.6.1 shows the authored positions from the irregular board layout.*

![Windows 0.7.19 first run guide highlighting the Play button](assets/windows-0.7.19-first-screen.png)

*Windows 0.7.19 uses Mabel, one short instruction and a highlighted Play button to start the first run.*

Windows capture used Movie Maker mode and the dummy audio driver. Godot reported a root certificate store read error on each launch in this environment. The viewport still rendered. These runs cover cold startup and the first screen. The Windows evidence record retains interactive input as a separate check. [Windows 0.7.19 release record](../WINDOWS_SUGARFALL_v0.7.19.md)

## How to reproduce the Windows captures

1. Choose the exact executable from the [build history](build-history.md) and verify its SHA-256 against the linked release record.
2. Give the child process distinct `APPDATA`, `LOCALAPPDATA`, `TEMP` and `TMP` directories. Verify Godot resolves `OS.get_user_data_dir()` inside the scratch directory before running a save test. The [Windows test runner](../../tests/run_windows_tests.ps1) checks this boundary for source tests.
3. Start the executable with `--rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 --write-movie <absolute-path-to-frame.png> --quit-after 150 --log-file <absolute-log-path>`. Movie Maker writes numbered viewport PNGs. Select a frame after the studio intro and record its frame number beside the artifact hash.

### Rebuild from the source checkout

An isolated Git archive of `PLINKO` at `7fdb34a` imported with Godot 4.6.3. The Windows preset then produced a standalone, 201,639,016-byte x64 executable with the game pack embedded. The scratch executable rendered 150 frames and opened to Mabel's first Bakery instruction.

With the matching export templates installed, set `$Godot` to the console executable, `$Project` to the imported scratch project directory, and `$OutputExe` to the destination executable.

```powershell
& $Godot --headless --path $Project --export-release 'Windows' $OutputExe
```

The successful export and launch show that this Windows build can be made from the source checkout and the installed toolchain. The scratch build has its own checksum. [Scratch export record](assets/windows-source-export.json) · [Release procedures](persistence-and-platforms.md)

## Android package and launch checks

All 48 retained Android APKs passed an individual manifest check. Their package names, version names and codes match the [build ledger](build-history.md). Each ships ARM64 native code. The disposable Android 37.0 virtual device advertised ARM64 translation through `libndk_translation.so`. The device ran in airplane mode during game launches.

The first emulator pass installed five exact APKs, covering previews 0.5.1, 0.6.1, 0.7.0, 0.7.21 and public RC8. The first frames were blank. Longer waits on preview 0.7.21 and RC8 captured the studio splash. Godot logged a SwiftShader failure for `GL_MAX_FRAGMENT_UNIFORM_VECTORS` when it linked the Compatibility canvas shader. This explained why an installed app with a foreground activity could still have a blank viewport.

On the same virtual device with host graphics, the exact 0.7.21 preview finished loading and displayed the Bakery first-run guide. Tapping the highlighted Play button opened tray 1. The next frame shows eight cookies, the launcher, the starting timer and Mabel's instruction to drag and aim. Dragging across the tray shifted the launcher. A donut hit a cookie, the running total reached one coin, and Mabel explained how to clear a tray. [Preview release record](../ANDROID_SUGARFALL_v0.7.21.md)

![Android preview 0.7.21 first-run screen with Play highlighted](assets/android-preview-0.7.21-home.png)

![Android preview 0.7.21 showing the first tray and drag-to-aim lesson after tapping Play](assets/android-preview-0.7.21-aim.png)

![Android preview 0.7.21 showing one coin earned from a cookie hit after a drag gesture](assets/android-preview-0.7.21-first-coin.png)

The signed RC8 APK, code 49, also rendered the Bakery first-run guide with host graphics. The successful passes used Android's OpenGL ES translator with the Intel Iris Xe host GPU. Physical Android play, live ads, and Play purchases have separate acceptance records and remain open. [RC8 first screen](assets/android-rc8-home.png) · [Android launch records and artifact hashes](assets/android-launches.json) · [RC8 release record](../ANDROID_SUGARFALL_v0.8.0-rc8.md)

## Walk the current game screens

These captures come from the actual Godot renderer on a scratch copy of source commit `7fdb34a`. Each fixture supplies a specific game state so the same screen can be checked again. The wallet, unlocks, and test ad offer in the screenshots are fixture values.

### Play and pause

The Bakery fixture starts a real simulation, advances it through 60 steps and captures the live tray. Across the top, the HUD exposes time left, coins, tray number, difficulty and cookies remaining. The launcher tracks the aim above the board. Cups at the bottom show their payout multipliers.

![Current source Bakery tray with the timer, launcher, cookies and cups](assets/source-bakery-play.png)

The same fixture pauses the run. The game draws the menu over a dimmed, blurred copy of the tray. The timer and balls stay frozen through the transition. Resume clears the pause presentation before play advances again. [Pause fixture](../../tests/pause_visual_qa.gd) · [Pause controller](../../scripts/pause_transition.gd)

![Current source pause menu above the same frozen Bakery run](assets/source-bakery-paused.png)

### Result and collection

In the Crystal clear fixture, the result compares coins earned, cookies cleared and the longest hit chain with the previous run. Collect closes a pending result and lets the player return to the campaign flow. The fixture also sets up a simulated bonus option to check that its control fits. The platform chapter describes how a real rewarded ad is offered and credited. [Area completion fixture](../../tests/area_completion_visual_qa.gd) · [Result rendering](../../scripts/result_comparison_ui.gd) · [Platform systems](persistence-and-platforms.md)

![Current source Crystal result showing earned coins, clear counts, best chain and Collect](assets/source-crystal-result.png)

### Upgrade and return to the next run

In the Gelato upgrade fixture, a selected Power node shows its cost beside the matching Buy action. The area wallet stays visible along the top. The Play button returns to play using the selected area's progress. The fixture preloads enough coins to exercise the affordable layout. [Upgrade selection fixture](../../tests/upgrade_selection_visual_qa.gd) · [Upgrade map](../../scripts/upgrade_map.gd)

![Current source Gelato upgrade map with a selected Power tier and its purchase cost](assets/source-gelato-upgrade.png)

## Current source checks

| GPU fixture | Observed result |
| --- | --- |
| First run guide | 36 renders across mouse and touch guide states, with zero failures. |
| Pause | 381 checks passed, zero failed. 57 renders covered gameplay, pause, resume and the relevant transitions. |
| Area completion | 287 checks passed, zero failed. 58 renders covered game, results and area-specific states. |
| Upgrade selection | 347 checks passed, zero failed. 40 renders covered affordability, ownership and available actions. |

The runs used Godot 4.6.3, Compatibility rendering, dummy audio and redirected app data. Each fixture finished with exit code zero. The first-run preview reported a warning about an offscreen SubViewport transform. [Machine-readable fixture results](assets/current-source-visual-checks.json)
