# Store listing text

Paste these into Play Console > Grow users > Store presence > Main store listing. Numbers were checked against the code of 1.2.1: rounds, shop size, banners and units in `rules/war_def.gd` and `data/war.tres`, goals in `app/daily_goals.gd`, achievements in `app/achievements.gd`, war history in `app/history.gd`.

## App name (max 30)

Bannerfall: Auto Battler

## Short description (max 80)

Draft a warband, merge three into one, and hold ten rounds. Offline, no ads.

## Full description (max 4000)

Hire a warband, set the lines and hold for ten rounds.

Bannerfall is a small auto-battler you can play with one thumb. Spend your gold on units, place them in two rows, and watch the battle play out. Three copies of a unit merge into a stronger one. Lose a battle and one of your three banners falls. Keep at least one standing to win the war.

HOW IT PLAYS
- Hire units from a shop of four, reroll it, or sell what you no longer need.
- Drag units into your front and back rows. Placement decides who fights whom.
- Merge three of a kind into a 2 star unit, and three of those into a 3 star unit.
- After rounds 3 and 6, raise one of two banners that make some roles stronger for the rest of the war.

SIX UNITS, SIX JOBS
- Shieldbearer: stands in front and soaks up hits.
- Archer: hits from anywhere.
- Ember Mage: burns units beside the target too.
- Mender: heals the most hurt ally.
- Shade: strikes the back row first.
- Pikeman: hits the unit behind as well.

COME BACK EACH DAY
- A daily war, the same for everyone on that date.
- Three small goals a day, and a streak that forgives missed days.
- Fields, bases, banners and paint to earn by playing.
- 15 achievements, and your last 20 wars ready to replay.

PLAY YOUR WAY
- No ads and no in-app purchases.
- Works offline. No account needed.
- Your war is saved after every move.
- Settings for text size, reduced motion, screen shake, vibration and graphics, with a simple flat board for older phones.

Raise your banners and hold the line.

## What's new (max 500)

```
<en-US>
First release on Google Play.
- Draft, place and merge six kinds of units over a ten-round war.
- A daily war, daily goals and a forgiving streak.
- Looks and achievements to earn by playing.
- Works offline, no ads.
</en-US>
```

## Category and tags

- App or game: Game
- Category: Strategy
- Tags (up to 5): Strategy, Auto chess, Tactics, Casual. Auto chess is Play's tag for auto-battlers. The names come from a [published list of Play tags](https://www.apptweak.com/en/aso-blog/complete-list-of-available-google-play-store-tags) last updated in September 2024, because the full list shows only in the console. Skip any you can't find there.

## Contact details

- Email: your developer contact email (required, shown publicly)
- Website: https://nikhil914.github.io/
- Privacy policy URL: https://nikhil914.github.io/bannerfall/privacy/

## Graphics (in graphics/)

| Asset | File | Play spec |
| --- | --- | --- |
| App icon | icon-512.png | 512 x 512, 32-bit PNG |
| Feature graphic | feature-graphic.png | 1024 x 500, no alpha |
| Phone screenshots | screenshot-1 to 6 | 1080 x 1920, no alpha (2 to 8 needed) |

`tools/draw_icon.py` draws the icon and `tools/feature_graphic.sh` the feature graphic. The screenshots come from `tools/shot.sh` with `RES=1080x1920` and show 1.2.1 with sample progress. `shot.sh` saves an alpha channel, so convert its pictures to 24-bit PNG before uploading.
