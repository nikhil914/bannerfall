# Bannerfall 1.2.0: 3D field and daily play

Audit of 1.1.0 and the plan for the 1.2.0 pass: a tabletop war diorama for the field, game feel, and a fair reason to come back the next day. Rules, balance and saves stay as they are.

## Audit of 1.1.0

| Where | Today (1.1.0) | Change in 1.2.0 |
|---|---|---|
| Home (`main.gd` `build_title`) | Crest, title, records line, Continue or New campaign, Daily war, How to play | First launch skips home and opens round 1. After the first war: Continue, today's daily war with the streak, today's goals, then Collection, Stats and Achievements. Small 3D banner on a hill as the hero |
| Field (`view/field_canvas.gd`) | One Control draws plates, tokens, battle and handles drag, tap and keys | Split: `WarStage` (input, layout, access buttons, effect state), `WarStage2D` (the old drawing, unchanged), `WarStage3D` (diorama in a SubViewport) |
| Units (`view/unit_art.gd`) | Flat heraldic shields with role emblems | 3D clay figures with the same role shapes: shield, bow, glowing orb, staff with leaf, hood, long pike. Blue bases for yours, red for theirs, gold studs for stars |
| Battle playback | Lunges, flash, fade, numbers | Step hops, lunges, arcing arrows, splash rings, rising heal sparks, felled units tip over, hit stop on a fall, light camera shake |
| Round end | Survivors hop, HUD banner tears | Banners wave up on a win; one banner drops calmly on a loss |
| Sound and haptics (`kit/sfx.gd`) | Single tones, `buzz(ms)` up to 80 ms | Soft transient layered on each tone, slight pitch spread, rising pitch per felled enemy, named haptic patterns of 30 ms or less |
| Results (`main.gd` `_on_finished`) | Stars, battles, banners, best, Copy result for dailies, New campaign, Menu | Adds fewest banners lost, new best callout, progress to the next look, streak line; buttons New war, Replay seed, Menu. No auto-advance |
| Daily war (`app/daily.gd`) | One war per local date, result kept once, Copy result | Forgiving streak with two freezes, best streak and total days always shown, last 7 dailies playable as practice |
| Settings (`kit/shell.gd`) | Sound, Vibration, Reduce motion, Battle speed, Text size, Tips, Reset records | Adds Graphics (Auto, High, Balanced, Saver, Simple board) and Shake (Off, Low, Full). Debug builds: tap the version line five times for the frame overlay |
| Save (`kit/save.gd`) | `run`, `records`, `daily`, `best_wins`, `tips`, settings | New keys with defaults: `streak`, `goals`, `looks`, `codex`, `history`, `achievements`, `stats`, `graphics`, `graphics_auto`, `shake`, `simple_offer`, `last_day` |

## Plan

1. Stage split with no visual change. Tests keep passing.
2. 3D field: `MeshKit` (rounded boxes, chamfered cylinders, pills, blob shadows), `WarStage3D` with an orthographic camera at 50 degrees, one sun, clay materials with vertex colour, blob shadows, light depth fog on High. The ground plane is laid out so each place projects onto the same screen rect as in 2D, so taps, drag and screen reader buttons work the same in both.
3. Feel: `EffectsClock` for hit stop and trauma shake without touching `Engine.time_scale`, pooled effects, haptic patterns, layered sounds, Reduce motion and Shake settings.
4. Engagement (only what the brief lists): forgiving streak on the daily war, three daily goals with one swap, a collection of 8 looks plus a unit codex, personal bests, war history of the last 20 wars with seeds, 15 achievements, stats.
5. Performance: Graphics levels, `QualityWatch` that steps down once frames run slow, `tools/perf.gd` counts, idle screens at 30 fps.
6. Finish: accessibility on the new sheets, screenshots in `docs/screens/3d/`, release notes, handoff, version 1.2.0.

Bannerfall has one dark theme, so screenshots are taken in that theme only. The game has no hints, so the stuck relief item does not apply.

## Ethics checks

| Never | Bannerfall 1.2.0 |
|---|---|
| Guilt or loss copy | Streak copy is neutral and counts returns |
| Streak reset that erases history | Two freezes; best streak and total days always shown |
| Fake scarcity or limited looks | Every look stays earnable; past 7 dailies playable as practice |
| Endless auto-advance | Results sheet waits for a tap; a war ends after ten rounds |
| Rewards for logging in or time spent | Looks come from rounds won, wars finished and goals |
| Random drops | Every look shows its exact unlock condition |
| Rigged near-misses | Seeds and battles are deterministic and unchanged |
| New currencies, energy, timers | None |
| Notifications | None |

## Result

Performance counts from `tools/perf.sh` at High (xvfb with OpenGL 3 on a software driver, so only the counts mean anything, not frame times):

| State | Draw calls | Triangles | Mesh nodes | Materials | Budget |
|---|---|---|---|---|---|
| Small board (2 units) | 21 | 14,970 | 30 | 6 | 90 draws, 60k triangles, 70 nodes, 8 materials |
| Biggest board (12 yours, 8 enemies) | 41 | 28,766 | 30 | 6 | same |
| Busiest moment (mid battle with confetti) | 54 | 37,127 | 30 | 6 | same |

Screenshots before and after are in `docs/screens/3d/`.
