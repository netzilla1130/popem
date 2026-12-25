# Source release validation (0.2.0)

Validated on 2026-12-25 with Godot 4.6.3 standard edition on Windows.

- Fresh resource import: passed.
- Main scene and start menu smoke check: passed.
- 30 gameplay/menu/input/save regression probes (32 total checks): passed, with explicit success markers and no engine error lines.
- Screenshots: `docs/screenshots/menu.png` and `docs/screenshots/gameplay.png` (540×960) updated from 0.2.0 English renders.
- Runtime resource references and local Markdown links: resolved.
- Release contents checked for known credential patterns, private machine paths, personal emails, signing files, store intro media, local export presets, and unwanted build/history artifacts: no findings in the prepared snapshot.

`scripts/main.gd` matches the 0.2.0 release source verbatim, with `project.godot` updated to `config/version="0.2.0"` while keeping `scenes/main.tscn` as the main scene (store builds include a studio intro video excluded from this repository). The test runner rewrites `SAVE_PATH` only inside its disposable copy and clears `.cfg`, `.bak`, `.tmp`, and `.bad-*` test saves between probes.

This validation does not constitute an exhaustive security audit or certify every Android device, GPU, display ratio, and audio setup. The repository's GitHub Actions workflow checks fresh import, startup, and the same 30 probes on Linux.
