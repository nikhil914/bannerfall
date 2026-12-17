# Bannerfall UI redesign log

Spec: [ui-redesign-prompt.md](ui-redesign-prompt.md). Rules, data and the original tests are unchanged.

## What changed

| Area | Before | After |
|---|---|---|
| Saving | A war lived only in memory; Back or an app kill lost it | Seed plus action log saved after every action; Continue on the home screen |
| Home | Title, tagline, two buttons | Crest, records line, Continue with round, banners and gold, Daily war, How to play, Settings icon |
| HUD | One line of text | Banners left (torn when lost), a pip per round (won, lost with a cross, current ring), gold |
| Units | Same disc for both sides | Your units on a round shield with a blue rim, enemies on a swallow-tail pennant with a red rim, one emblem per role, stars under the token |
| Field | Tap a unit, tap a slot | Drag with the token lifted above the finger, or tap then tap; Front and Back labels; enemy header names the round; tap an enemy to inspect it |
| Shop | Text buttons | Cards with token, name, role and price; short of gold they dim and say how much is needed |
| Selling | Sell button after selecting | Drag onto the sell zone that replaces the shop, or select and press Sell |
| Merges | Silent | Pop, gold sparks, sound and a "reached 2 stars" toast |
| Battle | Lines and flashes | Lunges, hit flashes, floating numbers, falls, a 1x/2x speed toggle and Skip |
| Round end | Text and Continue | Victory, Defeat or Draw card with what happened to your banners |
| Banners | Text buttons | Banner cards with the flag, role emblems and effect |
| End | Results text and stars | Sheet with headline, stars, battles, banners raised, best so far, Copy result for the daily war |
| Help | None | Help sheet: five rule cards, the unit roster and the keys |
| Tips | One info line | Six one-time tips (hire, place, fight, lives, merge) on a gold chip; reset in Settings |
| Settings | Sound, vibration | Adds Reduce motion, Battle speed, Text size, Tips, Reset records and the version |
| Access | Text only | Every place is a focusable button with a spoken name; HUD and results are spoken; keys 1-4, R, F, S, X, Space, Tab, Enter, Esc |

## Checks

- `apps/tools/test.sh bannerfall`: 43 tests (24 original, 19 new), boot with no errors or warnings.
- New tests: run log replay after a JSON round trip, rejected logs, records, daily seed, unit text and slot names, colour contrast and touch sizes.

## Screens

Taken at 540x960 from the Linux build in `docs/screens/`. The `before_` files show 1.0.0.

## Left for later

- Sound files are still generated tones.
- Gold and stars are not announced while they animate; the HUD reads them on focus.
