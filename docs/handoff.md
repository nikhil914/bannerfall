# Bannerfall: handoff

Everything needed to pick up Bannerfall as its own project, without reading the rest of the repository first.

## At a glance

| | |
|---|---|
| Game | Bannerfall |
| Type | Standalone Android app, portrait |
| Package | `com.redbrickdev.bannerfall` |
| Version | 1.3.2 (version code 10302) |
| Engine | Godot 4.6.3 stable, GDScript, Compatibility renderer |
| Tests | GUT 9.6.1, kept in `addons/gut` |
| Code | [nikhil914/bannerfall](https://github.com/nikhil914/bannerfall), split out of [`apps/bannerfall/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/bannerfall) in [nikhil914/rolling-towers](https://github.com/nikhil914/rolling-towers) with its history |
| Latest release | [apps-v1.0.0](https://github.com/nikhil914/rolling-towers/releases/tag/apps-v1.0.0), APK: [bannerfall-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/bannerfall-1.0.0.apk) |
| All releases | New releases: https://github.com/nikhil914/bannerfall/releases. Version 1.0.0 stays on https://github.com/nikhil914/rolling-towers/releases |
| Status | Released 2026-12-12 as a signed sideload APK. Not on Play yet. |

## What the game is

Simplified auto-battler. Draft a small warband, place it on a 2 x 4 field and watch it fight. Three copies of a unit merge into a stronger one. Survive ten rounds.

### Rules as built

- Six units: Shieldbearer (tank), Archer (ranged), Ember Mage (splash), Mender (heals lowest ally), Shade (jumps to back row), Pikeman (hits two deep).
- Per round: 10 gold plus up to 5 carried over, shop of 4 from unlocked units, reroll 1, sell refunds cost.
- Field 2 rows x 4 columns plus a bench of 4. Three copies of a unit and star merge into star 2; three star 2 into star 3.
- Battle: fixed step and deterministic from the run seed. Time cap draw counts as a loss.
- Enemy warbands come from a power budget per round.
- Lose a battle: lose one of 3 banners. Lose all: run over. Win round 10: victory, stars by banners left.
- Twist: after rounds 3 and 6 pick one of two banners that buff roles (for example Iron Wall: Shieldbearers and Pikemen +25% health).

### Content

One ten-round war. Units, banners and round budgets in `data/war.tres`.

Full design brief: [docs/new-games/build-prompt.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/build-prompt.md) (section "Game 5"). Market reasoning: [docs/new-games/trend-research.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/trend-research.md).

## Where everything is

All paths are relative to the repository root.

| Path | What |
|---|---|
| `project.godot` | Project settings: 1080x1920 portrait, `canvas_items` stretch, `expand` aspect, autoloads `Save` and `Sfx` |
| `export_presets.cfg` | Two presets: Android (APK, no Gradle build) and Android Play (app bundle, Gradle build, target SDK 36). Package `com.redbrickdev.bannerfall`, arm64-v8a and armeabi-v7a, app data backup off. Exports exclude `tests/*`, `tools/*`, `addons/*` |
| `main.tscn`, `main.gd` | Entry scene. `main.gd` extends `Shell` (`kit/shell.gd`) and plugs in the title, levels and game view |
| `rules/` | Game rules, no Node dependencies: `banner_def.gd` (BannerDef), `battle.gd` (Battle), `piece.gd` (Piece), `unit_def.gd` (UnitDef), `war_def.gd` (WarDef), `war_run.gd` (WarRun) |
| `app/` | App state with no Nodes: `run_record.gd` (saved run log), `records.gd`, `daily.gd`, `streak.gd`, `daily_goals.gd`, `collection.gd` and `looks.gd` (looks and their unlocks), `codex.gd`, `history.gd`, `achievements.gd`, `progress.gd` (turns play events into all of these), `quality.gd` and `quality_watch.gd` (graphics levels), `effects_clock.gd` (hit stop and shake), `strings.gd` |
| `assets/units/` | One 512x512 transparent PNG per unit, named by unit id |
| `view/` | Thin views: `war_view.gd` (one war), `war_stage.gd` (field layout, input, screen reader buttons), `war_stage_2d.gd` (flat field, the Simple board), `war_stage_3d.gd` (3D field), `mesh_kit.gd`, `unit_picture.gd` (unit pictures), `unit_life.gd` (how they move), `unit_fight.gd` (how each weapon strikes), `unit_figure.gd` (plinths and spare figures), `stage_fx.gd` (pooled effects), `title_hero.gd`, `look_swatch.gd`, `unit_art.gd` |
| `data/` | Balance: `war.tres` (WarDef). Look and feel of the 3D field: `visuals.tres` (VisualDef). Both written by `tools/make_data.gd`; with `-- visuals` it writes only the second |
| `tools/` | `make_data.gd` regenerates the balance data. Run with `godot --headless --path . -s res://tools/make_data.gd`. The tuning tables live at the top of that script. `test.sh`, `build_apk.sh` and `shot.sh` (+ `shot.gd`) run the tests, export the APK and take screenshots |
| `tests/unit/` | GUT tests: `test_battle.gd` (11 tests), `test_war_run.gd` (13 tests) |
| `kit/` | Shell shared with the other small games, first copied from [`apps/_kit/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/_kit) in rolling-towers and now kept here: `save.gd` (JSON save in `user://save.json`), `sfx.gd` (synthesised tones and haptics), `shell.gd` (title, level grid, settings, results, Android back), `ui.gd`, `star_row.gd`, Fredoka font and its OFL licence |
| `icon/` | `icon_192.png`, adaptive `foreground.png` and `background.png` (432x432) |

Also in this repository:

| Path | What |
|---|---|
| `addons/gut/` | GUT 9.6.1 test framework (MIT, see `addons/gut/LICENSE.md`). Exports skip it |
| `.github/workflows/release.yml` | Builds, signs and publishes the APK for a `v*` release tag |
| `docs/release-notes/` | Notes for each release tag, used as the release body |

## Build, test, release

From the repository root, with `godot` 4.6.3 on `PATH` (or `GODOT=/path/to/godot`):

```sh
tools/test.sh                # GUT suite + 600-frame headless boot, fails on any ERROR or WARNING
tools/build_apk.sh           # unsigned release APK at build/bannerfall-unsigned.apk
tools/build_apk.sh debug     # debug export (needs GODOT_ANDROID_KEYSTORE_DEBUG_* set)
tools/shot.sh out.png 1      # screenshot of level 1 under xvfb; taps are window coords (540x960)
```

`build_apk.sh` needs the Godot 4.6.3 Android export templates and `ANDROID_HOME` pointing at an SDK with build-tools (only `zipalign` and `apksigner` are used, for signing afterwards).

Release (signed APK on GitHub):

1. Bump `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg` (1.3.2 is 10302; a test checks it).
2. Add notes at `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release with tag `vX.Y.Z`, or run the **Release** workflow by hand with that tag ([Actions](https://github.com/nikhil914/bannerfall/actions/workflows/release.yml)). `build: release` signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD`; `build: debug` makes `com.redbrickdev.bannerfall.debug` that installs next to the release app; `build: check` tests the Play bundle export and publishes nothing. A `release` build also attaches the signed `.aab`.
4. `build: signed` makes the same signed files as `release` but keeps them as a workflow artifact and publishes nothing. When a secret is missing or wrong, both stop and name it (`tools/check_key.sh`).

Keep the package name and the signing key. Android only installs an update over an app signed with the same key, and Play never allows a package name change.

Google Play: listing text, declarations, graphics and the step-by-step checklist are in [docs/store/](store/README.md).

## Project rules carried over

- Rules in `RefCounted` or `Resource` classes, no Nodes, testable headless. Views stay thin.
- All tuning numbers in `.tres`; regenerate with the `tools/` script rather than hand-editing.
- Seeded `RandomNumberGenerator` and fixed steps, so a level or run replays from its seed.
- Touch first: hit targets at least 48 dp (about 120 px at 1080 wide); mouse emulation on for desktop.
- Placeholder art only (`_draw()` shapes, `Label`, `ColorRect`) until an art pass is asked for. UI from Containers.
- Offline. No ads, analytics, network or plugins without asking the owner.
- Never use names, art, levels or audio of existing games.
- Git author `Nik <nikhilranjan914@gmail.com>`, Conventional Commit messages, no tool or assistant attribution anywhere.
- Never create, read or commit keystores or passwords.

## 3D field (1.2.0)

- `WarStage3D` draws the field in a SubViewport with an orthographic camera tilted 50 degrees, one sun and clay materials coloured by vertex colour. Every shape is built in code by `MeshKit`; each figure is one mesh.
- The ground is laid out so every place projects onto the same screen rect as on the flat field (world x in cells, world z in cells / sin 50). Input, drag and the screen reader buttons stay in `WarStage` and work the same on both fields. `tests/unit/test_stage_3d.gd` checks this against the camera.
- `EffectsClock` runs hit stop and camera shake without touching `Engine.time_scale`. Reduce motion turns off shake, hit stop, idle motion and confetti.
- Graphics: Auto, High, Medium, Low, Simple board (`BALANCED` and `SAVER` in code). Auto starts at High; `QualityWatch` steps down one level when the 90th percentile frame stays over 20 ms for 3 s, and offers Simple board once if Low is still over 33 ms. It never steps up.
- The Compatibility renderer lights a sun without shadows more dimly, so `visuals.tres` has one key energy for each case to keep every level looking the same.
- `tools/perf.sh` prints draw calls and triangles for three states. Debug builds: tap the version line in Settings five times for a frame overlay.

## Clay look (1.3.0)

- `view/shaders/clay.gdshader` shades every figure and the board without textures: vertex colour, one wrapped key light, a sky and ground fill, a rim and slightly darker edges. The Compatibility renderer shades in sRGB space, so the shader uses colours as they are. `ClayKit` builds the materials from `data/visuals.tres`.
- A figure is one surface and one draw. Hit flash, merge glow and banner glow are the instance uniform `glow`, so they add no material. `Builder.shine` makes a part give off light, as the mage's orb does.
- `MeshKit.Builder.tri()` takes corners counter-clockwise seen from outside. Up to 1.2.1 all shapes but `frame` were wound the wrong way and showed their far insides. `test_shapes_face_outwards` guards this.
- New units: few flat colours, no texture, a large head and one big prop that reads from above. Keep the colour apart from the others for colour-blind players (`tests/unit/test_palette.gd`) and the mesh under 2,500 triangles.
- Juice goes through `WarStage` hooks (`merge_into`, `rally`, `add_events`, `celebrate`). Reduce motion keeps the colour cues and drops squash, bob, particles and shake.
- The war screen is the field plus a dock at the bottom edge. `Ui.safe_insets()` gives cutouts and system bars in canvas px; `tools/shot.sh out.png 0 safe:110:60` tries them on a desktop.

### Unit pictures

- Each unit is one picture that faces the camera, on a real 3D plinth: round and blue for you, six-sided and red for the enemy, with one to three gold studs for stars. Shop cards and the unit card show the top of the same picture. The Simple board keeps its emblem tokens.
- To add a unit, save `assets/units/<unit_id>.png`: 512x512, transparent, feet at y 448, top of the head near y 72, one clay style and light from the top left. Import it lossless with mipmaps. A unit without a picture falls back to its built figure in `unit_figure.gd`.
- `view/shaders/unit_sprite.gdshader` is unshaded and uses the depth prepass for alpha, which keeps edges smooth and sorting right. Hit flash is the instance uniform `glow`; the bright and bronze paints are the uniform `paint`.
- Plinths are drawn in batches by side and star count. The picture is moved towards the camera (`picture_push`) so the plinth never cuts the feet.
- Size, shadow, hop, lunge and fall settings are in `app/visual_def.gd`, apart from the balance data.
- `tests/unit/test_unit_pictures.gd` checks the files, the feet and star positions and the merge slide.

### Unit life

- `view/unit_life.gd` works out a pose for each unit from the time and its place: breath, sway, head, blink and a small act of its own every five seconds or so. `unit_sprite.gdshader` bends the picture into the pose. It adds no draw calls and never touches the rules or the seeded random numbers.
- `UnitLife.PARTS` says where the eyes, props and light spots of each picture are. A new unit needs a row there. A unit without one still breathes and sways.
- `WarStage3D` puts the battle motion on top. A hit pushes a unit away from the attacker and shuts its eyes. Merged units jump, dragged ones swing and a picked one does its act.
- Acts stop during a battle, so only attacks and hits draw the eye. Reduce motion turns all of it off.
- The amounts are in `app/visual_def.gd`, group "Unit life".
- Each unit has its own copy of the picture material for its pose, glow and fade. Do not use `instance uniform` in any shader: the Compatibility renderer can address only 16 such instances. 1.3.0 and 1.3.1 went past that from round 2 on, and phones drew torn, faded or missing units. Desktop shows nothing wrong, so `test_unit_pictures.gd` checks the shaders.

### Fight moves

- `view/unit_fight.gd` holds one move per role in four beats: wind-up, strike, contact, way back. The wind-up is read from the fighter's own timer before the blow. After the blow the strike takes 20 to 90 ms, and the flash, number and fall wait until the weapon, arrow or fireball arrives (`WarStage3D._later`). The battle itself is never changed or delayed; `test_unit_fight.gd` checks that.

| Unit | Move | Effect |
|---|---|---|
| Shieldbearer | Crouches, then drives the shield in | Wave of air, sparks, dust, a longer stagger |
| Archer | Turns the bow, draws string and arrow, kicks back | Arrow that bends in flight, sticks and shivers |
| Pikeman | Pulls back, steps and thrusts | One long line through both units |
| Ember Mage | Rises while the orb grows, throws | Fireball, flash, embers, smoke |
| Mender | Lifts the staff with eyes shut | Light in an arc, a green ring where it lands |
| Shade | Crouches, gone in smoke, cuts twice, back home | Two crossed cuts, smoke at both ends |

- A shieldbearer that is hit takes it on the shield. Health bars follow a unit that lunges.
- Cuts, streaks and soft lights are three more pools in `StageFx`, one draw each. Only a kill stops time, for 60 ms, because many hits land at once.
- `assets/units/archer_weapon.png` masks the bow, so it can turn in the hand without bending the archer. A `<unit_id>_weapon.png` does the same for any unit whose weapon does not cross the body.
- The weapon sounds are made from filtered noise in `kit/sfx.gd`.

| `tools/perf.sh` | Draw calls | Triangles |
|---|---|---|
| Biggest board, High | 35 | 27,202 |
| Busiest moment, High | 84 | 35,810 |
| Busiest moment, Medium | 79 | 24,362 |

## Save keys

All in `user://save.json`. A 1.1 save loads unchanged; missing keys take defaults.

| Key | What |
|---|---|
| `run` | Saved war as seed plus action log (`practice` set for a past daily played again) |
| `records`, `best_wins`, `daily` | Campaign records and daily results (1.1) |
| `stats` | Counters for looks, achievements and the Records sheet |
| `streak` | Daily streak: current, best, days, freezes, last date |
| `goals` | Today's goals and their progress |
| `looks_on` | Equipped looks per kind |
| `codex` | Best star and best war per unit |
| `history` | Last 20 finished wars with seeds |
| `last_day` | Last date played, for days played and the welcome back line |
| `banner_patterns` | Weave patterns on role banners, on by default |
| `graphics`, `graphics_auto`, `shake`, `simple_offer` | Graphics level, the level Auto settled on, shake strength, the Simple board offer |

## Open ideas

- More units and a second faction for enemies.
- Battle speed toggle and replay from seed.

## Starter brief for a new project

Paste this as the first message or the project instructions of a new project for this game:

> You are working on **Bannerfall**, a small offline Android game in Godot 4.6.3 (GDScript, static typing, Compatibility renderer, portrait 1080x1920), package `com.redbrickdev.bannerfall`, current version 1.3.2. The code is at https://github.com/nikhil914/bannerfall. Read `docs/handoff.md` first. Rules live in `rules/` with no Node dependencies, views in `view/`, balance in `data/*.tres`, GUT tests in `tests/unit/`. Run `tools/test.sh` before every commit; it must pass with no errors or warnings. Follow the project rules in that file.
