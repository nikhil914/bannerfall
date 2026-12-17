# UI REDESIGN: IMPLEMENTATION PROMPT (Bannerfall)

Audience: a future working session on this app. Dense spec. Execute in phases (§17). Adapted from the Game Last Footstep redesign prompt (`docs/ui-redesign-prompt.md` in nikhil914/Game-Last-Footstep): same method (audit, design system, phased plan, accessibility, feel, screenshots, tests), translated from Kotlin/Compose to Godot.
Repo state at time of writing: Bannerfall v1.0.0 (version code 1), one ten-round war. Written in the rolling-towers repo (`apps/bannerfall`, commit cb9a087); the app now lives in its own repo with the same layout at the root.

---

## 0. HARD CONSTRAINTS

- Stack fixed: Godot 4.6.3 stable, GDScript with static types everywhere, Compatibility renderer, portrait 1080x1920 canvas, stretch `canvas_items`, aspect `expand`. Android only. GUT 9.6.1 in `addons/gut`.
- DO NOT change game rules (`rules/*.gd`), balance (`data/war.tres`, `tools/make_data.gd`) or the existing tests (`tests/unit/test_battle.gd`, `tests/unit/test_war_run.gd`). They stay green unchanged. Add tests; never weaken existing ones.
- Leave `tools/`, `addons/` and the release workflow alone; UI work goes in `kit/`, `view/`, `app/` and `main.gd`.
- `tools/test.sh` before every commit: GUT suite plus a 600-frame headless boot with no ERROR or WARNING lines.
- Bump `config/version` in `project.godot` and `version/code` in `export_presets.cfg` in the PR that ships.
- Offline. No ads, purchases, analytics, network or plugins. No energy, no timers in the shop phase.
- Original look only. Never the names, art, layouts or sounds of existing auto-battlers. Units are heraldic tokens drawn in code (`_draw()`), no emoji glyphs (Android fonts differ and may lack colour emoji), no imported art.
- Every new player-facing string lives in one place (`app/strings.gd`) for later localisation.
- Git author `Nik <nikhilranjan914@gmail.com>`, Conventional Commits, no tool or assistant attribution anywhere.

## 1. CURRENT STATE AUDIT (read before coding)

Files: `kit/shell.gd` (292 lines: title, level grid, settings, results overlay, back handling), `kit/ui.gd` (theme and widget helpers), `kit/sfx.gd` (6 synthesised tones, one haptic pulse), `kit/save.gd` (JSON save), `main.gd` (title hooks, new seed per run), `view/war_view.gd` (HUD text, shop buttons, battle loop, banner choice), `view/field_canvas.gd` (enemy field, own field, bench, flashes), `view/unit_art.gd` (flat role shapes). Rules: `rules/war_run.gd` (shop, slots, merge, rounds, lives, banners), `rules/battle.gd` (fixed-step deterministic fight).

Defects / gaps → fix:
| # | Where | Problem | Fix |
|---|---|---|---|
| A1 | `main.gd`, `war_view.gd` | A run lives only in memory. Back, a phone call or an app kill loses the whole war with no warning | Persist the run as seed plus an action log and replay it (§10); Continue on the title screen; leaving keeps the war |
| A2 | `ui.gd` | Body sizes 26 to 34 px (`FONT_SMALL - 8` on the field is 26 px, about 9 sp at 1080 wide); buttons 132 px, under the 48 dp (144 px) target | Type scale and touch tokens (§4.1); 144 px minimum targets |
| A3 | `shell.gd` top bar | "Back" is a full accent button, louder than any game action, and the title repeats the app name | Icon back button, screen title, quiet chrome (§7.1) |
| A4 | `war_view.gd` HUD | "Round 1/10    Lives 3    Gold 10" as one text line; lives are an abstract number though the game is about banners | HUD bar: round pips (won, lost, current), three banners that tear when lost, gold chip with coin (§7.1) |
| A5 | `war_view.gd` shop | Four accent buttons with name and cost only; a thin colour stripe is the only unit cue; no role, no stats; can't tell what a unit does before buying | Unit cards: emblem, name, role tag, cost coin; "Need N gold" when short (§6.2) |
| A6 | `field_canvas.gd` | Tap a unit, then tap a slot. No drag, no shown targets, no feedback on a swap | Drag and drop with lifted token and lit drop targets; tap-tap kept (§6) |
| A7 | `field_canvas.gd` | Enemy and own units differ only by a red edge (colour only) | Ally tokens are round-bottom shields, enemy tokens are swallow-tailed pennants (§5) |
| A8 | `unit_art.gd` | Units are bare shapes with no name on the field; the Mender's cross is the only emblem | Role emblems drawn in code, readable at 100 px (§5) |
| A9 | `field_canvas.gd` | Rows are unlabelled; reach rules (front, back) are invisible; "Next enemy above. Tap a unit, then a slot." is always on | Zone labels "Enemy, round N", "Front", "Back", "Bench"; rule text moves to onboarding and Help (§9) |
| A10 | `war_view.gd` | Selling only appears after selecting; the action row changes width under the finger | Fixed action row; drag a unit onto the sell zone or use Sell in the inspect card |
| A11 | `war_view.gd` | Merges happen silently; a unit vanishes into another | Merge pop, star burst, sound, haptic and one line ("Archer reached 2 stars") (§11) |
| A12 | `war_view.gd`, `field_canvas.gd` | Battle shows lines and circles only: no damage numbers, no deaths, every hit plays the same "tap" | Attack lunge, hit flash, floating numbers, death fade, per-event sounds with pitch variation and rate limit (§3, §11) |
| A13 | `war_view.gd` | Battle speed fixed at 1.5x; only Skip | Speed toggle (1x, 2x) saved as a setting; Skip kept |
| A14 | `war_view.gd` | Battle end is one muted line and a Continue button; losing a banner has no weight | Round result card: Victory, Defeat or Draw, banner falls on a loss (§7.2) |
| A15 | `war_view.gd` | Banner choice is two long text buttons | Banner cards with colour field, crest, title and effect (§7.3) |
| A16 | `shell.gd` results | Same centred panel for every end; stars mean lives left but nothing says so | End sheet: headline, stars with "1 star per banner kept", battles won, banners raised, records (§7.4) |
| A17 | whole app | No onboarding; one always-on hint line | First-run coach: one pointing marker and one line at a time (§9.1); Help sheet |
| A18 | whole app | No screen reader names on the field (custom drawing), no keyboard play | Invisible focusable slot buttons with spoken names; keyboard map; live announcements (§13) |
| A19 | `shell.gd` settings | Sound and Vibration only | Reduce motion, Battle speed, Text size, Show tips again, Reset records (§12) |
| A20 | `title` | Only "Most battles won" | Records: campaigns won, best stars, best battles; Daily war with a date seed (§14) |
| A21 | `field_canvas.gd` | Selected-unit stats as one sentence under the field; enemy units can't be inspected | Inspect card for any unit, own or enemy: role, health, attack, reach, speed, star (§6.3) |
| A22 | `sfx.gd` | Six tones; battle plays `tap` for every event, up to 20 times a second | Named tones for hit, heal, fall, merge, horn, banner; at most one of each per 60 ms (§11) |

## 2. DESIGN PILLARS

1. Theme maps to rule: "Hold the line under your banners." The field is a war table; units are painted tokens; lives are the three banners behind your lines. Losing a battle tears a banner down. Banner choices are new standards raised on the same pole. The name of the game becomes the life counter.
2. Every input gets a response in one frame (visual) and within 50 ms (sound, haptic).
3. Calm board during planning; spectacle only in battle and at the round result.
4. Teach by doing; at most one short line on screen at a time.
5. The war is always saved; leaving never loses it.

## 3. TOKENS AS CHARACTERS (Godot translation of the character rig)

There is no single hero, so the rig applies to every unit token. All motion is drawn in `FieldCanvas._draw()` from per-token timers; no tweens on nodes, no per-frame allocations beyond small dictionaries.

| State | Trigger | Spec (reduce motion in brackets) |
|---|---|---|
| Idle (planning) | none | static (static) |
| Lift | press and drag starts | token follows finger 60 px above the touch point, scale 1.12, shadow under (same, no scale) |
| Hover target | dragged over a slot | slot rim lights; occupied slot shows swap arrows |
| Drop | release on slot | land pop: scale 1.15 → 1 over 150 ms (no pop) + light tick |
| Invalid drop | release outside any slot or sell zone | token returns to its slot over 150 ms (snaps back) |
| Buy | card tapped | token pops in on its bench slot, 150 ms (no pop) |
| Merge | `buy` returned a merged piece | gold ring burst 300 ms, star pips pop, "merge" sound, 40 ms buzz (ring without scale) |
| Attack | battle event from this fighter | lunge 18% of a cell toward target over 120 ms and back (none) |
| Hit | battle event to this fighter | white flash 120 ms, shake 3 px (flash only) |
| Heal | heal event | green rise of a "+N" number |
| Fall | hp reaches 0 | fade and sink 400 ms, banner-red "x" mark stays 400 ms (fade only) |
| Win round | battle WIN | surviving allies hop twice, 300 ms (none) |

Floating numbers: damage white, heal green, at most 24 alive, 700 ms life, rise 60 px (no rise).

## 4. VISUAL DESIGN SYSTEM

### 4.1 Tokens (`kit/ui.gd`)
- Units: the canvas is 1080 px wide; phones are about 360 dp wide in portrait, so 1 dp = 3 px. 48 dp = 144 px.
- Spacing 4, 8, 12, 16, 24, 32 dp → 12, 24, 36, 48, 72, 96 px. Radii 8, 14, 24 dp → 24, 42, 72 px.
- Type scale in px (sp x 3): Caption 36, Body 42, Label 45, Title 54, Headline 72, Display 110. Text size setting multiplies by 1, 1.15 or 1.3 (Godot cannot read the Android font scale).
- Font: Fredoka (OFL, already bundled in `kit/`). One family; weight comes from size.
- Motion: fast 120 ms, base 220 ms, slow 400 ms. Reduce motion: setting OR `DisplayServer.accessibility_should_reduce_animation()`.

### 4.2 Colour
- Night war table: bg #161925, surface #222738, surface_hi #2f3650, outline #48506e, text #f2f2f6, muted #a9afc4, gold #ffcc4d, ally steel #6e9fd8, enemy crimson #e0605a (accent), good #5fd38a, bad #f07070.
- Text on bg and surface ≥ 4.5:1, status colours on surface ≥ 3:1. Tested in `tests/unit/test_ui_tokens.gd`.
- Unit colours come from `UnitDef.colour` (data). Tokens put the colour on an outlined plate, so contrast never depends on it.

### 4.3 Board rendering
- Enemy zone (top, 2x4): darker crimson-tinted plates, header chip "Enemy, round N".
- Your zone (2x4): front row nearest the enemy, labelled "Front" and "Back" on the left gutter.
- Bench (1x4): recessed plates, label "Bench".
- Between zones: thin divider with crossed-swords mark, no text.
- Selected slot: gold rim 6 px. Drop targets while dragging: soft rim on every own slot, bright rim on the hovered one.

## 5. UNITS (six, from `data/war.tres`)

Each unit: plate shape by side, role emblem drawn in ink on the unit colour, star pips under it.
- Ally plate: heater shield (flat top, round bottom), steel rim. Enemy plate: swallow-tailed pennant (notched bottom), crimson rim. Shape tells the sides apart without colour.
| Unit | Role | Emblem |
|---|---|---|
| Shieldbearer | tank | tower shield with a boss |
| Archer | ranged | drawn bow with arrow |
| Pikeman | pierce | two crossed pikes |
| Mender | healer | leaf over a cross |
| Ember Mage | splash | three-tongued flame |
| Shade | assassin | crescent and dagger |
- Silhouettes must differ at 64 px in ink only (screenshot check in the PR).
- Star pips: small drawn stars, gold, under the token.

## 6. INPUT

### 6.1 Field
- Press on an own token, move more than 24 px → drag. Token lifts (§3). Drop on any own slot → `WarRun.move` (swap). Drop on the sell zone → `WarRun.sell`. Drop elsewhere → return.
- Tap (press and release under 24 px): select; tap another own slot → move; tap the same → deselect; tap an enemy token → inspect it.
- Input arrives as emulated mouse events (touch emulation on), as the rest of the app does.
- Field input is off during battle and result cards.

### 6.2 Shop
- Four unit cards in a row, 144 px tall minimum. Card: emblem token, name, role tag, cost coin. Tap → buy; token pops in on the bench.
- Short on gold: card dims, cost turns bad colour, tap gives a bonk sound and a 30 ms buzz.
- Action row (fixed): Reroll (coin cost), Fight (primary, largest). While dragging an owned unit the shop row becomes the sell zone: "Drop to sell for N gold".

### 6.3 Inspect card
Shown above the shop when a unit is selected or an enemy is tapped: token, name, star, role line ("Ranged: hits from anywhere"), health, attack, reach in rows, attacks per second, and Sell for owned units.

### 6.4 Keyboard and gamepad
1 to 4 buy, R reroll, F fight, S sell selected, Space skip battle, Tab and arrows move focus through slots, Enter picks up and places, Esc back.

## 7. FEEDBACK STATES AND FLOWS

### 7.1 HUD (game screen, portrait, top to bottom)
1. Top bar 144 px: [back icon] [title "Round 3 of 10"] [help icon].
2. HUD bar: three banners (lives) on the left, ten round pips in the middle (gold won, red lost, ring current), gold chip on the right.
3. Raised banners row (colour flags with names) when any.
4. Field canvas: fills the remaining height.
5. Inspect card or one-line coach.
6. Shop row, action row.

### 7.2 Round result card
Replaces the bottom area after a battle: "Victory", "Defeat" or "Draw (counts as a defeat)", subline ("A banner falls. 2 left."), the banner icon tears on a loss. Primary: Continue. Battle speed and Skip only during battle.

### 7.3 Banner choice
Two banner cards side by side: tall coloured flag with role emblems of the roles it affects, title, effect text. Tap to raise. The raised banner joins the HUD row.

### 7.4 End sheet
Bottom sheet over a dimmed screen. Victory: "The line held", stars (one per banner kept), battles won, banners raised, new record line. Defeat: "The banners fell", battles won, best so far. Buttons: New campaign (primary), Menu. Daily: "Daily war done" and Copy result.

## 8. HOME (title screen)

- Crest (drawn banner with crossed swords), game name, one-line tagline.
- Primary card: Continue (round, banners left, gold) when a run is saved, else New campaign.
- Secondary: New campaign (replacing a saved run asks first), Daily war with today's date (done shows the result).
- Records line: campaigns won, best battles.
- Icon row: Help, Settings.

## 9. ONBOARDING, HELP

### 9.1 Teach by doing (first campaign; each tip once, stored in the save)
1. Shop: pointer on the first affordable card, "Tap a unit to hire it".
2. After first buy: drag marker from bench to front row, "Drag it into your front row".
3. After first unit on the field: pointer on Fight, "Fight when your line is ready".
4. After first result: "Lose a battle and a banner falls. Keep one to win."
5. Second copy of any unit owned: "Three of the same unit merge into a stronger one."
6. First banner choice: "Raise a banner. It lasts all war."
All tips skip with any action, never block input, and can be shown again from Settings.

### 9.2 Help sheet
Rules in five short cards (Hire and place, Rows and reach, Merge three, Banners, Ten rounds), the unit roster with emblems and roles, controls.

## 10. PERSISTENCE AND STATE

- `app/run_record.gd` (RefCounted, no Nodes): wraps a `WarRun`; records only successful actions `["buy", i]`, `["reroll"]`, `["sell", i]`, `["move", a, b]`, `["fight"]`, `["banner", i]`; `to_dict()` and `from_dict()` rebuild the run by replaying from the seed (battles are deterministic). A log that fails to replay is dropped, never half-loaded.
- Save keys (save version stays 1; missing keys mean defaults): `run` (record dict or absent), `records` ({played, won, best_wins, best_stars}), `best_wins` kept for old saves, `daily` ({date: {wins, stars}}), `tips` (seen ids), `reduce_motion`, `battle_speed`, `text_scale`.
- Saved after every recorded action. Cleared when the war ends.

## 11. SOUND AND HAPTICS

- `kit/sfx.gd`: synthesised tones only (original, no files). New: hit, heal, fall, merge, horn (battle start), banner (raise), tear (banner lost), place, bonk. `play(name, pitch)`; the same tone never restarts within 60 ms; battle hits vary pitch ±8%.
- Haptics: place 15 ms, merge 40 ms, invalid 30 ms, banner lost 80 ms, war won 60 ms. Vibration setting turns all off.
- Sound is never the only carrier of information.

## 12. SETTINGS
Sound, Vibration, Reduce motion (follows the system until set), Battle speed (Normal, Fast), Text size (Normal, Large, Larger), Show tips again, Reset records (two-step), version.

## 13. ACCESSIBILITY
- Touch targets ≥ 144 px; field slots are larger than that on every phone width.
- Colour never alone: sides by plate shape, lost round pips have a cross, torn banners are cut, short-of-gold cards say "Need N".
- Reduce motion path for every animation in §3.
- Screen readers (Godot 4.6 AccessKit): every Button has `accessibility_name`; the field gets one invisible focusable button per slot ("Your front row, column 2: Archer, 2 stars, ranged"); the info line and round result use `accessibility_live`.
- Keyboard play end to end (§6.4).
- Text size setting; nothing clips at 1.3x.
- No timers in the shop; battles can be skipped.

## 14. ENGAGEMENT (ethical)
- Daily war: one seed per local date (`app/daily.gd`), same rules. Result kept per date; Copy result puts a short text line on the clipboard. No streak pressure, no notifications.
- Records: campaigns played and won, best battles, best stars.
- Do not add: energy, lives that refill on a timer, loot boxes, ads, push messages.

## 15. COPY AND VOICE
Short, plain, a little martial. "Hire", "Fight", "The line held", "The banners fell", "A banner falls. 2 left." All strings in `app/strings.gd`.

## 16. FILE PLAN
```
(repo root)
  app/        strings.gd, run_record.gd, records.gd, daily.gd, unit_info.gd   (RefCounted, tested)
  kit/        ui.gd (tokens, theme), shell.gd (home, settings, sheets), sfx.gd, save.gd, icon_glyph.gd
  view/       war_view.gd, field_canvas.gd (field, drag, battle, slot access buttons), unit_art.gd,
              unit_token.gd, hud_bar.gd, unit_card.gd, banner_card.gd, coach.gd, crest.gd
  main.gd     home, end sheet, help sheet content
  tests/unit/ test_run_record.gd, test_records.gd, test_daily.gd, test_unit_info.gd, test_ui_tokens.gd
  docs/       this file, ui-redesign.md (log), screens/ (PR screenshots, .gdignore so they stay out of the APK)
```
Performance: the field redraws only while something animates or input changes; battle redraws per frame only while running.

## 17. PHASED DELIVERY (one PR, small commits; `test.sh` green at each commit)
| Phase | Scope | Acceptance |
|---|---|---|
| P1 Foundation | tokens, type scale, strings, icon top bar, settings, run record and save, records, Continue | run survives app restart; tests for record replay, records, tokens |
| P2 Field | heraldic tokens, zones, drag and drop, inspect card, HUD bar | drag a unit to every slot; enemy inspect; no colour-only cue |
| P3 Shop and choices | unit cards, sell zone, merge feedback, banner cards, round result card, end sheet | buy, merge, sell, choose banner end to end |
| P4 Feel | battle animation, numbers, sounds, haptics, speed toggle, reduce motion | reduce-motion path verified; no sound spam |
| P5 Onboarding and a11y | coach tips, help sheet, slot access buttons, keyboard, live text, text size | a campaign can be played with keyboard only |
| P6 Engagement | daily war, copy result, records on home | daily seed per date (test) |

Per PR: screenshots of every screen (`docs/screens/`), list of phone checks, no change to `rules/`, `data/` or existing tests.

## 18. OPEN RESEARCH
1. Name check on "Bannerfall" before a store listing.
2. Playtest whether 2x battle speed should be the default after round 3.
3. Real-device check of AccessKit on Android (TalkBack) with Godot 4.6.3.
4. Unit silhouette test at 64 px with five people.

## 19. SOURCES
Carried from the Game Last Footstep prompt: Game Accessibility Guidelines (basic tier), "Juice it or lose it" (GDC Europe 2012), Apple "Onboarding for Games", the saga-map and level-select articles on gamedeveloper.com. Godot: Control accessibility properties (`accessibility_name`, `accessibility_live`) and `DisplayServer.accessibility_should_reduce_animation()` in the 4.6 class reference.
