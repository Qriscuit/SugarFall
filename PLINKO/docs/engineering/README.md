# Sugarfall engineering guide

Sugarfall is a portrait game made in Godot 4.6.3. A player launches balls into a tray, clears its cookies before the timer ends, and spends earned coins on upgrades for the current area. The main GDScript controller connects those actions to the simulation, interface, progression, and save file.

This guide follows the game from the source checkout to a running build. It is written for someone opening the project for the first time and for maintainers tracing a bug or rebuilding an older deliverable. The current source review is based on commit `7fdb34a`. Older versions have their own evidence in the build history.

## Read the guide

| Chapter | What to find there |
| --- | --- |
| [Godot runtime and gameplay](runtime.md) | Startup, input, fixed-step simulation, collisions, scoring, trays, areas, upgrades, and the screens that connect them. |
| [Persistence and platform systems](persistence-and-platforms.md) | Save files and recovery, preview and public features, native billing and ads, and the export and verification paths. |
| [Build history](build-history.md) | A version-by-version ledger of retained Windows previews, Android previews, and Android release candidates. |
| [Build observations](build-observations.md) | What the retained builds displayed when opened, screenshots, and the coverage of the live checks. |

## From checkout to first launch

1. Open [project.godot](../../project.godot) in Godot 4.6.3 and let the editor import the project assets. The project uses the Compatibility renderer and a 720 by 1280 reference viewport.
2. Run the project. [startup.tscn](../../startup.tscn) loads the game behind the studio screen. [startup.gd](../../scripts/startup.gd) hands off to [main.tscn](../../main.tscn) once its warmup and timing conditions are met.
3. Start a Bakery tray from the game interface. The presentation uses a portrait coordinate space. On desktop, the current mouse path supports holding the left button while steering. Android uses touch. [Runtime and input](runtime.md)
4. Use a scratch profile when testing progress or recovery. The [Windows test runner](../../tests/run_windows_tests.ps1) builds an isolated project and verifies where Godot writes user data. The [Android release procedure](../ANDROID_RELEASE_BUILD.md) covers the toolchain and package verification.

![Runtime component diagram showing startup, the game controller, data, save, and platform services](assets/runtime-components.png)

*The project enters through Startup. The game controller runs the play loop, then routes results to the interface, the area state, and the save file.*

## Where to make a change

| If you are changing | Start here |
| --- | --- |
| Studio startup, initial loading, or handoff | [Startup scene](../../startup.tscn), [startup controller](../../scripts/startup.gd), and the [startup notes](../STUDIO_STARTUP.md). |
| Launching, hit detection, tray outcomes, or shared game state | [Main scene](../../main.tscn), [main.gd](../../scripts/main.gd), and the modules called out in the [runtime chapter](runtime.md). |
| Tray layout, shop costs, or map layout | Area-specific JSON under [data](../../data), [area campaign logic](../../scripts/area_campaign.gd), and [area status](../../../AREA_STATUS.md). Each area has its own production checklist. |
| Menus, transitions, art, or audio | Scripts under [scripts](../../scripts), runtime [art](../../data/art) and [audio](../../data/audio), and the [art direction](../ART_DIRECTION.md) and [audio feedback](../AUDIO_FEEDBACK.md) notes. |
| Saves, upgrades retained after restart, or interrupted runs | [Run snapshot codec](../../scripts/run_snapshot.gd), [run history](../../scripts/run_history.gd), and [interrupted runs](../INTERRUPTED_RUNS.md). |
| Android ads, purchases, or packaging | [Android export presets](../../export_presets.cfg), the [platform chapter](persistence-and-platforms.md), and the [release procedure](../ANDROID_RELEASE_BUILD.md). |

## Source, builds, and verification

The checkout contains the Godot scenes and scripts, data for all three campaigns, shipping art and audio, tests, export helpers, and the production workbook. The engine, Android SDK, JDK, export templates, caches, signing files, installed packages, and historic runs are local tools or outputs. The documented source recovery check describes which files the repository can restore. [Source recovery](../SOURCE_CONTROL.md)

The build ledger gives each version its own row. A launch result establishes that a specific artifact opened in a specific environment. A save test, an exact artifact check, and acceptance on a physical phone each require their own evidence. Use the signed hashes, package name, and version code in the release records to identify a build before using its screenshots or reports. [Build history](build-history.md) · [Build links](../../BUILD_LINKS.txt)

For a future storage review, use the ledger and observations to identify which outcomes are already reproducible from the checkout. Exact signed releases, uniquely useful QA evidence, original media, and private release keys each have different recovery requirements. The earlier workspace cleanup retained its removed QA copies in tested WIM archives. The restore instructions are in `verification/ARCHIVE_README.md` on the workstation.
