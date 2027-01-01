# Corpo

Mobile game in Godot 4.8 with GDScript, Android first. A turn-based satire about running a megacorp in one city. `docs/specs/first-playable-city.md` describes what is built so far.

## Commands

- `tools/setup.sh` installs Godot and the Python tools. Add `--art` for Blender.
- `tools/check.sh` runs asset, style and game tests. Run it before every push.
- `tools/screenshot.sh` renders every screen to `build/screens/`. Look at them after any visual change, and add new screens to `tools/screenshot.gd`.
- `tools/compare_screens.sh` compares those with the approved screens in `tests/screens/`. After an intended change, run it with `--accept` and commit the images.
- `tools/build_android.sh` needs the Android SDK and normally runs on GitHub.

## Layout

- `game/sim/` the rules, with no scenes or drawing; all numbers are in `rules.gd`, and those of the upgrade and research trees in `trees.gd`
- `game/city/` the map, `game/ui/` the interface, `game/main.gd` connects them to the rules
- `tests/` GUT tests. After changing a number in `rules.gd`, run `tools/simulate.gd` to see how it shifts the balance
- `game/prototypes/` test apps, left out of the game. Each has its own preset in `export_presets.cfg`
- `assets/` files the game loads, `art/` the scripts and source files that make them
- `docs/` workflow, specs and decisions
- `addons/` third-party code; don't edit it

## Approvals

Matt approves three things: the spec before building, the merge into `main`, and every release. Never merge, publish a release, or upload a build to a store or tester without Matt's explicit approval of that specific step. GitHub can't enforce this, because agents act through Matt's account.

Also ask before spending money, accepting legal terms, or adding an outside service, plugin or dependency. See `docs/workflow.md`.

## Rules

- Use only free, open source tools and assets. Every file in `assets/` needs a row in `docs/asset-licenses.csv`.
- Make generated assets reproducible: change the script in `art/`, then rerun it.
- New game logic needs a test. Never skip or weaken a test to make a check pass.
- Godot can exit with 0 after a script error, so read its output.
- Never commit keys, passwords or signing files.
- Record choices that would be costly to reverse in `docs/decisions.md`.
