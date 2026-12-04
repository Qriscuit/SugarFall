# Godot runtime and gameplay

This chapter follows the current source at `7fdb34a`, from loading the game to collecting a result and reopening a save. The runtime lives in the `PLINKO` directory. A **tray** is one playable board. An **area** is a campaign of twelve trays. Existing identifiers preserve older terminology. `current_level` is the selected tray, `wave` is the tray bound to the current run, and a **shift** is one run. [Engine configuration](../../project.godot#L11) · [Runtime controller](../../scripts/main.gd#L1) · [Campaign data model](../../scripts/area_campaign.gd#L1)

## Startup and the game scene

Godot opens a portrait 720 × 1280 logical viewport using GL Compatibility. The Windows window defaults to 450 × 800. The initial engine splash uses the studio image and clears into `startup.tscn`, a small scene with the animated stamp, spotlight, hum, and Retry and Close controls. The startup script reads the saved sound and motion preferences before playing the intro. It requests the main scene and its visual and audio resources in a threaded queue with at most three pending requests. [Engine configuration](../../project.godot#L11) · [Startup scene](../../startup.tscn#L17) · [Startup queue](../../scripts/startup.gd#L174)

When loading finishes, the startup controller instantiates `main.tscn`. Its single `Node2D` loads presentation resources, selects the default area, initializes available purchase services, and reads the local profile. The startup flag holds input, gameplay, and game audio during this work. The studio then passes the restored page to the cream-wave transition and hands Godot's current-scene reference to the game. The normal-motion path keeps the studio visible for at least 2.6 seconds and settles the stamp before the transition. Reduced Motion uses a static stamp and can hand off as soon as the scene is ready and has drawn the required frames. A resource failure leaves the Retry and Close controls available. [Game initialization](../../scripts/main.gd#L249) · [Studio handoff](../../scripts/startup.gd#L250) · [Startup design record](../STUDIO_STARTUP.md)

```mermaid
flowchart TD
    splash["Godot engine splash"] --> studio["Startup scene"]
    studio --> load["Load main scene and assets"]
    load --> game["Initialize game and read profile"]
    load --> failure["Show Retry and Close"]
    failure -->|Retry| load
    game -->|New or idle profile| home["Home and any first-run guide"]
    game -->|Completed, unclaimed run| result["Result"]
    game -->|Valid active run| paused["Paused run"]
```

## Where responsibilities live

`main.gd` coordinates application mode, the active area's state, simulation, input, drawing, service callbacks, and persistence. It constructs helper objects for the menus, transitions, launchers, art, and feedback. The game draws its board and many controls through `CanvasItem` drawing methods. The same presentation helpers own their hit rectangles and route input back to the controller. The scene tree is small because pegs, balls, cups, and pickups are dictionaries in arrays that the controller updates, renders, and saves. [Helper construction](../../scripts/main.gd#L218) · [Main scene](../../main.tscn#L1) · [Draw dispatch](../../scripts/main.gd#L2360)

| Responsibility | Start here | What it owns |
| --- | --- | --- |
| Game controller | [main.gd](../../scripts/main.gd) | Mode, current run, campaign mutations, save and load entry points |
| Home and area journey | [home_menu.gd](../../scripts/home_menu.gd) · [level_map.gd](../../scripts/level_map.gd) | Home controls, tray selector, journey overlay, entry and switching actions |
| Upgrades and loadout | [upgrade_map.gd](../../scripts/upgrade_map.gd) · [upgrade_graph.gd](../../scripts/upgrade_graph.gd) · [gelato_upgrade_graph.gd](../../scripts/gelato_upgrade_graph.gd) · [crystal_upgrade_graph.gd](../../scripts/crystal_upgrade_graph.gd) | Map layout and node routing, prerequisite graphs, area-specific display |
| Campaign and saved run | [area_campaign.gd](../../scripts/area_campaign.gd) · [run_snapshot.gd](../../scripts/run_snapshot.gd) · [run_history.gd](../../scripts/run_history.gd) | Area records, checkpoint format and validation, finished-run comparisons |
| Presentation | [food_art.gd](../../scripts/food_art.gd) · [environment_art.gd](../../scripts/environment_art.gd) · [ui_art.gd](../../scripts/ui_art.gd) · [area_art.gd](../../scripts/area_art.gd) | Food sprites and regions, backgrounds, menus, and area presentation |
| Transitions and tutorial | [page_transition.gd](../../scripts/page_transition.gd) · [run_transition.gd](../../scripts/run_transition.gd) · [pause_transition.gd](../../scripts/pause_transition.gd) · [first_run_guide.gd](../../scripts/first_run_guide.gd) | Cream wave, Home-to-tray animation, pause fade and blur, Mabel's instruction steps |
| Audio and feedback | [game_audio.gd](../../scripts/game_audio.gd) · [impact_feedback.gd](../../scripts/impact_feedback.gd) · [coin_feedback.gd](../../scripts/coin_feedback.gd) | Sample selection and playback, hit and catch feedback, displayed coin animation |

## Input and presentation

Input first checks whether startup, a fullscreen ad, or a transition is holding the game. The active modal or first-run guide receives relevant input before the underlying page. During play, touch index zero moves the aim point within the playable region. Windows translates a mouse press and held movement into those touch events. The controller converts input into board coordinates before using it for aim or pickup distance. Crystal handles a prism tap before steering and preserves the existing aim point. [Input routing](../../scripts/main.gd#L2084) · [Board transforms](../../scripts/main.gd#L2410) · [Touch emulation](../../project.godot#L40)

The game uniformly scales and centers its logical UI inside the safe area while the background fills the full viewport. On Android it converts the platform's display safe area to viewport coordinates before fitting. The controller changes the page through its `mode` setter. Ordinary menus can use the cream wave, Home Play has its own tray entrance, Pause uses a separate blur-and-fade treatment, and Results normally show over the frozen board. Rendering, presentation updates, and periodic checkpoints are handled in `_process()`. Simulation runs from `_physics_process()` while play is allowed. Mabel's onboarding can temporarily hold simulation and resume it at the appropriate lesson. [Safe-area fitting](../../scripts/main.gd#L440) · [Mode setter](../../scripts/main.gd#L112) · [Frame and physics callbacks](../../scripts/main.gd#L581) · [Transition behavior](../MENU_TRANSITIONS.md)

The game sends named events such as launch, peg hit, tray win, collect, and UI confirm to a sample-based mixer. It chooses area material sounds, limits concurrent voices, and suspends playback while the application is paused or unfocused. Reduced Motion suppresses or shortens presentation effects. The resource queue also warms the mixer sounds before handoff. [Audio event routing](../../scripts/main.gd#L400) · [Mixer](../../scripts/game_audio.gd#L1) · [Audio assets and verification](../AUDIO_FEEDBACK.md)

## One tray from Play to Collect

```mermaid
flowchart TD
    start["Start selected tray"] --> run["Aim and auto-launch food"]
    run -->|Pause or interruption| pause["Save checkpoint and pause"]
    pause -->|Resume| run
    run -->|Timer expires| result["Save pending result"]
    run -->|Last peg breaks| drain["Stop timer and feeder and finish cup catches"]
    drain --> result
    result -->|Collect| wallet["Credit area wallet and advance on a win"]
    wallet --> home["Save and return Home"]
```

1. **Build the tray.** `start_shift()` assigns a run ID, pins the current rules and ability state, seeds the RNG by area and tray, and resets balls, pickups, cups, counters, and feedback. The tray's JSON defines the peg count, positions or layout family, starting HP, and clock and armor counts. `build_wave()` constructs each peg and applies HP and peg-type rules. The timer starts at 10 seconds plus 0.5 seconds per Shift Clock tier. [Run initialization](../../scripts/main.gd#L625) · [Tray construction](../../scripts/main.gd#L700)
2. **Launch and collide.** The feeder creates food on a cadence governed by the Feeder tier. The player steers where food goes while it launches automatically. The engine callback supplies the timestep. The GDScript advances positions and velocities, resolves wall bounces and circle overlap, and applies a per-ball cooldown between damaging contacts. Bakery and Gelato share most of the collision path and cache candidate pegs by vertical band. Crystal advances its own smaller collision substeps. Equipped Ricochet, Splitter, and Impact modules change drop probabilities. Splitter adds shards after a first hit, while Impact multiplies its first hit's damage. [Simulation loop](../../scripts/main.gd#L742) · [Special drops](../../scripts/main.gd#L916) · [Crystal collision step](../../scripts/crystal_launcher.gd#L180)
3. **Earn coins and time.** Hits grant the change in a peg's cumulative HP-based coin budget. Several small hits and one equally damaging hit traverse the same budget boundaries. Breaking a peg adds a separate combo-adjusted reward. Prism pegs triple their break reward and clock pegs add time through the run's bonus-time cap. Bakery and Gelato also offer a free time pickup while the run is active. Five cups pay when food reaches their catch line, with a gold cup selected by the total finished shift count. The tuning can require food to have hit a peg before a cup pays. [Damage and break rewards](../../scripts/main.gd#L977) · [Damage coin math](../../scripts/combat_balance.gd#L5) · [Cup rewards](../../scripts/main.gd#L860) · [Time pickups](../../scripts/main.gd#L959)
4. **Resolve the board.** A timeout goes straight to Result. The last broken peg commits the clear bonus and stops the timer, feeder, and new pickups. Existing food, earned splitter shards, and the last cup's catch animation finish before Result. This drain keeps the final cup rewards and fixes the clear time at the last break. Choosing End Shift from Pause produces a result when the run has not cleared. During an already-earned clear it resumes the drain. [Clear and drain](../../scripts/main.gd#L897) · [Drain completion](../../scripts/main.gd#L878) · [Pause confirmation](../../scripts/main.gd#L2162)
5. **Collect the result.** `finish_shift()` records the result and persists it before any automatic ad request. `collect_reward()` moves the coins to the area bank and records the claimed run ID. A win moves to the next tray, up to tray 12. Winning and collecting tray 12 marks the area complete. The first wins on trays 2, 5, and 8 grant a module voucher or 60 coins if all three module families already have a purchased tier. The Result panel compares against the previous finished campaign run in the same area. [Finish, collect, and payout](../../scripts/main.gd#L1026) · [Run history](../../scripts/run_history.gd#L1) · [Result presentation](../../scripts/result_comparison_ui.gd)

Rule revision 2 increases peg HP by 15% from tray 8 in campaign play. It also increases damage, break, and tray-clear coin budgets by 25%. New runs use that revision. The save pins the revision so a compatible older in-progress run can resume with its original rules. Trials use authored trial HP where supplied and skip this overlay. [Versioned rules](../../scripts/flow_rules.gd#L1) · [HP selection](../../scripts/main.gd#L706) · [Rule history](../AREA_FLOW_RULES.md)

## Campaigns, upgrades, and trials

Bakery is available on a fresh profile. Entering Gelato Garden requires clearing Bakery's twelfth tray and paying 1,000 coins from the Bakery bank. Entering Crystal Candyworks requires clearing Gelato's twelfth tray and paying 1,500 coins from the Gelato bank. The game also checks that every destination board and its required art load. It writes the new record, charged wallet, active area, and entry ledger together before changing the live area. Switching to an already-owned area loads its existing record. [Area definitions and entry costs](../../scripts/area_campaign.gd#L4) · [Entry transaction](../../scripts/main.gd#L1590)

| Area | Aim and flight | Signature ability | Game data |
| --- | --- | --- | --- |
| Bakery | Move the top dispenser horizontally, then let food fall under gravity. | Jam Burst marks every fifth normal launch and damages up to two nearby pegs at its first qualifying hit. The free More Jam milestone changes the cadence to every fourth normal launch after tray 10 unlocks and the upgrade routes are complete. | [Trays](../../data/board_design.json) · [Economy](../../data/economy.json) · [Ability](../../scripts/bakery_ability.gd#L52) |
| Gelato Garden | Aim along a gravity-solved arc. The dotted preview uses the same launch velocity and free-flight curve. | Dual Shot uses two launch origins. Its first activation records and resets current Power tiers. The graph then lets the player rebuild Power with tuned costs and gains. | [Trays](../../data/gelato_board_design.json) · [Economy](../../data/gelato_economy.json) · [Launcher](../../scripts/gelato_launcher.gd#L20) · [Power reset](../../scripts/gelato_launcher.gd#L148) |
| Crystal Candyworks | Aim a constant-speed shot with no gravity during normal play. | A timed prism duplicates eligible live balls within the population cap. Second Prism adds a second offer window. A clone keeps its source ball's spent-special state and cooldown. | [Trays](../../data/crystal_board_design.json) · [Economy](../../data/crystal_economy.json) · [Launcher and prism](../../scripts/crystal_launcher.gd#L46) |

Each area has its own wallet, selected and unlocked trays, upgrade levels, equipped modules, ability activation, and trial records. The eight upgrade families are Feeder, Core Power, Spring Alloy, Ricochet, Splitter, Impact, Gold Bins, and Shift Clock. For a purchase the controller checks prerequisites and cost, applies the changes, and rolls back the recorded state if saving fails. Gelato tracks exact graph node ownership and historical Power nodes because its route can be rebuilt. Area signature cards support earned access from tray 8 subject to each ability's requirements. Early access uses a separately tracked entitlement when the build supports it. [Area record fields](../../scripts/area_campaign.gd#L13) · [Shop purchase path](../../scripts/main.gd#L1316) · [Signature access](../../scripts/area_ability_access.gd#L1) · [Purchase design](../AREA_ABILITY_PURCHASES.md)

Trials become available after tray 4 unlocks and offer boards 4, 8, and 12. They save the live campaign state, install a fixed loadout with two chosen module slots, turn off campaign abilities, and track best clear time. Exiting restores the campaign and retains the trial record. Trial results award no campaign coins or tray progression. [Trial entry and exit](../../scripts/main.gd#L1460) · [Trial result path](../../scripts/main.gd#L1026) · [Fixed trial configuration](../../scripts/run_snapshot.gd)

## Save format and interruption recovery

The game stores the campaign profile in `user://sugarfall_save.json`. The same file carries the current run checkpoint or a result still waiting to be collected. This lets the controller choose a screen when the player reopens the game. [Profile and file writer](../../scripts/main.gd#L1668)

| State in the profile | What happens on load |
| --- | --- |
| Campaign only | Opens Home using the active area's wallet, upgrades, and selected tray. A new profile can start the guide. |
| Active run | Validates the checkpoint and restores its simulation paused. Restores RNG, balls, remaining peg HP, timers, pickups, and area-specific mechanics. |
| Pending result | Takes priority over an active run. Opens Result with earned coins and result counters and waits for Collect. The background uses the themed tray without the former ball and peg positions. |
| Already-claimed or rejected run | Keeps valid campaign progression, opens Home, and records the reason the run was rejected. |
| Unreadable or unsupported profile | Holds normal save writes so a default campaign cannot replace the existing file. The explicit Reset Progress flow can replace it after confirmation. |

The [persistence chapter](persistence-and-platforms.md) follows the checkpoint format, compatibility checks, save timing, older-profile migration and the recovery path for paid abilities. Use an isolated profile for save and recovery tests. [Windows isolated runner](../../tests/run_windows_tests.ps1)

## Source checks to run after a gameplay edit

| If you change | Check these paths and behaviors |
| --- | --- |
| Boot, input, or transitions | [startup_qa.gd](../../tests/startup_qa.gd), [startup_profile_qa.gd](../../tests/startup_profile_qa.gd), [page_transition_qa.gd](../../tests/page_transition_qa.gd), and [pause_transition_qa.gd](../../tests/pause_transition_qa.gd). Check restore destinations, blocked input, reduced motion, and resumed play. |
| Ball motion, damage, or clear timing | [combat_balance_qa.gd](../../tests/combat_balance_qa.gd), [gelato_trajectory_qa.gd](../../tests/gelato_trajectory_qa.gd), [crystal_physics_qa.gd](../../tests/crystal_physics_qa.gd), and [final_ball_drain_qa.gd](../../tests/final_ball_drain_qa.gd). Check the dotted guide, large collision steps, and coins from the final catch. |
| Tray entry, wallet, or upgrades | [area_progression_qa.gd](../../tests/area_progression_qa.gd), [gelato_node_ownership_qa.gd](../../tests/gelato_node_ownership_qa.gd), and [area_ability_entitlement_save_qa.gd](../../tests/area_ability_entitlement_save_qa.gd). Check failed saves, repeat area switching, and migration from old ownership state. |
| Checkpoint or result | [resume_qa.gd](../../tests/resume_qa.gd), [malformed_save_qa.gd](../../tests/malformed_save_qa.gd), [run_comparison_qa.gd](../../tests/run_comparison_qa.gd), and [reset_progress_qa.gd](../../tests/reset_progress_qa.gd). Check resume, bad input, single reward collection, and explicit reset. |

The [area status record](../../../AREA_STATUS.md) separately tracks built features, integrated features, and recorded verification. [The playtest protocol](../AREA_PLAYTEST.md) lists acceptance steps that require a physical phone. A code trace or desktop run establishes only the reported source or desktop behavior.
