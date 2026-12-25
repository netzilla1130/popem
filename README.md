# POP'EM! / 彩弹爆爆

A portrait arcade puzzle game built with **Godot 4.6** and GDScript. Pull back a colored ball, aim, and release to pop matching targets. Later levels introduce repainting walls, tougher targets, black holes, merging targets, and color mixing.

[简体中文说明](README.zh-CN.md) · [Contributing](CONTRIBUTING.md) · [Licenses and asset credits](THIRD_PARTY_NOTICES.md)

<p><img src="docs/screenshots/menu.png" alt="POP'EM! 0.2.1 start menu" width="270"> <img src="docs/screenshots/gameplay.png" alt="Level 5 combo hit with active targets and power-ups" width="270"></p>

## Where to play

Play built web or mobile releases on [itch.io](https://netzilla1130.itch.io/popem), [TapTap International](https://www.taptap.io/app/34056805), [TapTap CN](https://www.taptap.cn/app/885618), or [Bilibili](https://www.bilibili.com/toy/popem-breaker/index.html), or run the game directly from source below.

## What's new in 0.2.1

- **New effects** for Freeze, Antimatter, and color mixing: frost spreads across the table, black holes shrink to a point before they burst, and a successful mix stands out more.
- **Color Bomb countdown:** matching targets pulse faster and faster, with a tick, before the bomb goes off.
- **Clearer dialogs:** the failed panel no longer covers the level info, and the picture holds still while the game is paused.

## What's new in 0.2.0

- **Star ratings & best records**: Every level awards 1–3 stars based on shots used, tracks your fewest-shot best on the level-select screen, and adds a Replay button on the clear panel.
- **Game feel & settings**: Added impact hitstop, screen shake, and a vibration toggle in Settings, plus polished English praise callouts (`Bullseye`, `Touché`).
- **Smoother controls & combat**: Input hit-testing now compensates for screen shake, two-finger color mixing hands off cleanly on levels 26–30, and queued color bombs finish resolving after the final shot.
- **Safer progress saving**: Progress writes now keep an atomic `.bak` backup with retry/readback verification, and clearing a level settles rewards immediately if you leave or background the app.
- **Language detection & localization**: Fresh installs pick English, Simplified Chinese, or Traditional Chinese from the system locale, with localized mix/merge/missile callouts and an updated all-clear screen.

## Play from source

1. Install the **standard (non-.NET) Godot 4.6.3** editor from [godotengine.org](https://godotengine.org/download/).
2. Clone this repository, or download its ZIP and extract it.
3. Import `project.godot` in Godot. Let the first asset import finish.
4. Press **F6** with `scenes/main.tscn` open, or **F5** to run the project.

No account, API key, paid service, or additional plugin is needed. All required game assets are included. The project uses the Mobile renderer; if a desktop GPU does not support it, try:

```sh
godot --path . --rendering-method gl_compatibility
```

Use your mouse or touchscreen to drag a launcher ball down or sideways, then release. Match its color to a target. From level 26, drag one primary color onto another to mix: red + yellow = orange, yellow + blue = green, red + blue = purple. The in-game tutorials explain new mechanics as they unlock.

## Feedback and bug reports

Feedback on the first 10 minutes of play is welcome whether you try a built release above or run the latest `main` branch in Godot 4.6.3 standard (non-.NET).

Please let me know:

- Was it easy to launch and understand the introduction?
- Were pulling, aiming, and releasing clear?
- Where did the controls or difficulty become confusing?
- Does returning to the menu and choosing NEW GAME correctly restart at level 1?
- Is the text readable in your preferred UI language: English, Simplified Chinese, or Traditional Chinese?

Report bugs at https://github.com/netzilla1130/popem/issues with your OS, Godot version (or platform), commit or release version, and reproduction steps. Screenshots help; please remove personal information before posting.

## What's included

- **30 levels** arranged in six groups of five, with per-level 1–3 star ratings and fewest-shot records.
- Aim assistance, color bombs, freeze, crystal balls, antimatter, tracking missiles, and a furball power-up.
- English, Simplified Chinese, and Traditional Chinese menus, popups, and help (auto-detected on first launch).
- Local progress with `.bak` backup protection, level selection, earned coins, volume, and vibration settings. Coins are in-game rewards; this source edition contains no payment integration.
- Custom fixed-step ball simulation, procedural impact sounds, hitstop/screen shake, particles, and animated UI.
- 31 regression probes covering gameplay, menus, progression, power-ups, canceled touch gestures, multi-touch ownership, shake-compensated input, two-finger mix handoff, pending color bombs, color-bomb countdown ticks, and save-retry protection.

Store builds include a studio intro video that is not included in this repository and is not covered by the MIT license.

## Development and tests

The game itself only needs Godot. To run the regression suite, install **Python 3.10+** as well:

```sh
python tools/run_tests.py --godot godot
```

On Windows, pass the console executable if needed:

```powershell
python tools/run_tests.py --godot "D:/Tools/Godot/Godot_v4.6.3-stable_win64_console.exe"
```

The runner creates an isolated project under `.test-runs/`, redirects the test copy's save file (cleaning `.cfg`, `.bak`, and `.tmp` files between probes), imports resources, checks startup, and runs every probe. It checks exit status, Godot errors, and success markers. It does not overwrite a player's saved progress. Logs and a JSON result remain in that ignored directory for inspection. See [tests/README.md](tests/README.md).

| Path | Purpose |
| --- | --- |
| `scripts/main.gd` | Gameplay, levels, input, drawing, audio, save data, localization |
| `scenes/main.tscn` | Main scene |
| `assets/` | Included visuals, audio, and licensed font |
| `tests/` | Regression probes |
| `tools/run_tests.py` | Cross-platform test runner; Python standard library only |

The implementation is currently concentrated in one script. Small, focused improvements are easier to review than a large architectural rewrite.

## Exporting

Use Godot's **Project → Export** and install matching 4.6.3 export templates. Add your own Windows, Linux, or Android preset. Android additionally needs a configured Android SDK and JDK supported by Godot. The repository intentionally does not contain store signing keys, Android build directories, or local export credentials. For a redistributed fork, choose your own application identifier and signing key.

## License and attribution

Project-owned code, documentation, artwork, and audio in this repository are offered under the [MIT License](LICENSE), to the extent the maintainer holds licensable rights. The art/audio includes AI-assisted material. **Fusion Pixel Font and its incorporated font components remain under SIL OFL 1.1**, with notices preserved in `assets/fonts/`. Store builds include a studio intro video that is not in this repository and is not covered by the MIT license.

Godot itself is a separately licensed MIT engine. Retain its license and relevant third-party notices when distributing an exported game. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). The MIT grant does not grant trademark rights to the POP'EM! or Netzilla Studio names or imply endorsement of a fork.
