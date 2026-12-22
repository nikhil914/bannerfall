# App content answers

Answers for the App content page in Play Console, checked against the code of 1.2.1. Check them again before shipping ads, analytics, accounts, purchases or anything online.

## Privacy policy

https://nikhil914.github.io/bannerfall/privacy/

The game links to it from Settings > Privacy policy.

## Ads

**No.** There is no ad SDK or other third-party SDK in the project.

## Sign-in details (app access)

**All functionality is available without special access.** There is no login. Looks and achievements open by playing.

## Content rating (IARC questionnaire)

Category: Game. Email for the certificate: your contact email.

| Question | Answer | Basis |
| --- | --- | --- |
| Violence | Yes, mild cartoon violence | Small clay figures fight with bows, pikes, shields and magic. Felled figures tip over and disappear. No blood or injury. |
| Fear or horror | No | |
| Sexual content or nudity | No | |
| Bad language | No | Every text is in `app/strings.gd` and `data/war.tres`. |
| Alcohol, tobacco or drugs | No | |
| Gambling, real or simulated | No | The shop offers random units for gold earned in the same war. Nothing is wagered and gold has no value outside the war. |
| Buying digital goods | No | There is no billing library. Looks are earned by play, each with a stated condition. |
| Users interact or share content | No | Single player. "Copy result" only puts a line of text on the phone's clipboard. |
| Shares location | No | No location permission. |

The questionnaire works out the rating. A low one such as PEGI 7 or ESRB Everyone is likely, but that is a guess.

## Target audience and content

Suggested age groups: **13-15, 16-17 and 18 and over**.

This one is your call. The round clay figures and bright colours could look aimed at children. The theme (war, drafting, positioning) and the store text point to teens and adults. If the form asks whether the listing could unintentionally appeal to children, "Yes" is the cautious answer.

Adding any group under 13 brings in the Families policy and its extra review.

## Data safety

- Does your app collect or share any of the required user data types? **No**

Basis:

- The 1.2.1 build asks for one permission, `VIBRATE`. There is no internet permission.
- Progress and settings are written only to `user://save.json` in the app's own storage (`kit/save.gd`). Android backup is off.
- The daily war and goals read the phone's date on the device and send nothing.
- Settings > Privacy policy opens the page in the phone's browser. The game passes no data along.

The form must be filled in even though nothing is collected.

## Other declarations

- Advertising ID: **No**
- Government app: **No**
- Financial features: **None of the listed features**
- Health: **No health features**
- News: **No**
