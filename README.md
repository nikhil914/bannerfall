# Bannerfall

Simplified auto-battler. Draft a small warband, place it on a 2 x 4 field and watch it fight. Three copies of a unit merge into a stronger one. Survive ten rounds.

Current version: 1.3.1, with a 3D tabletop field (or the flat Simple board), daily goals, a forgiving daily streak and looks earned by play.

Offline, no ads, no data collection. Android only, portrait. Package `com.redbrickdev.bannerfall`.

## Download

Version 1.0.0: [bannerfall-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/bannerfall-1.0.0.apk), released from the rolling-towers repository before the game moved here. Later versions are on this repository's [releases page](https://github.com/nikhil914/bannerfall/releases).

## Development

Godot 4.6.3 stable, GDScript with static typing, Compatibility renderer, GUT 9.6.1 for tests. Put `godot` on `PATH` or set `GODOT=/path/to/godot`.

```sh
tools/test.sh               # GUT suite plus a 600-frame headless boot; fails on any error or warning
tools/build_apk.sh          # unsigned release APK in build/
tools/build_release.sh      # signed Play bundle in build/ (needs JDK 17, the Android SDK and the upload key)
tools/shot.sh out.png 0     # screenshot of a war under xvfb (see the script for taps, keys and seeds)
tools/perf.sh               # draw calls and triangles of the 3D field in three states
godot --headless --path . -s res://tools/make_data.gd   # regenerate the balance data in data/
```

| Folder | What |
|---|---|
| `rules/` | Game rules as RefCounted and Resource classes, no Nodes, tested headless |
| `app/` | App state without Nodes: saved runs, records, daily war, streak, goals, looks, achievements, graphics levels |
| `view/` | Thin Control views that draw rules state and forward input; the 3D field lives in `war_stage_3d.gd` |
| `data/` | Balance (`war.tres`) and look and feel (`visuals.tres`), both written by `tools/make_data.gd` |
| `tests/unit/` | GUT tests |
| `kit/` | Shell: title, level grid, settings, results, save, sound, UI helpers |
| `icon/` | Launcher icons |
| `tools/` | Data generator and the test, build and screenshot scripts |
| `addons/gut/` | GUT, excluded from exports |

## Release

1. Bump `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg`.
2. Add `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release tagged `vX.Y.Z`, or run the **Release** workflow by hand with that tag.

The workflow signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD`. Use the same key as the 1.2.1 release so installed copies update. A `signed` or `release` build stops and names the secret when one is missing or wrong. `build: signed` makes the signed APK and `.aab` as a workflow artifact without publishing a release.

For Google Play, follow [docs/store/README.md](docs/store/README.md). Privacy policy: https://nikhil914.github.io/bannerfall/privacy/

The full handoff report, with the rules as built and the project rules, is in [docs/handoff.md](docs/handoff.md).

## History

Split out of [`apps/bannerfall`](https://github.com/nikhil914/rolling-towers/tree/main/apps/bannerfall) in nikhil914/rolling-towers on 2026-12-17, with its commit history.

## Third-party licences

| Path | Source | Licence |
|---|---|---|
| `addons/gut` | [GUT 9.6.1](https://github.com/bitwes/Gut) | MIT, see `addons/gut/LICENSE.md` |
| `kit/Fredoka.ttf` | [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka) by The Fredoka Project Authors | SIL Open Font License 1.1, see `kit/Fredoka-OFL.txt` |
