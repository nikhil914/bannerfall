# Google Play release

The one checklist for putting Bannerfall on Google Play. Everything to paste or upload is in this folder.

- [listing.md](listing.md): store text, category, contact details, "What's new"
- [app-content.md](app-content.md): answers for every declaration, with the reason for each
- [graphics/](graphics): icon, feature graphic, phone screenshots

| | |
| --- | --- |
| Package | `com.redbrickdev.bannerfall` (fixed for good by the first upload) |
| First Play version | 1.2.1, version code 10201 |
| File to upload | `bannerfall-1.2.1.aab`, made by the Release workflow or `tools/build_release.sh` |

## 1. Build the bundle

- [ ] Let GitHub Actions run again. It doesn't start in a private repository while a payment has failed or the spending limit is used up. Either make the repository public (Settings > General > Danger Zone), where Actions is free, or fix Billing & plans.
- [ ] Settings > Secrets and variables > Actions: add `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD` if they are missing. Use the key that signed 1.2.1: SHA-256 starting `CEE95FD35DFB29E2`. The 1.0.0 APK had another key (starting `2268d52b81ea621d`), so sideloaded 1.0.0 copies must be uninstalled before a newer version installs. The build log prints the certificate it used. The key password must be the same as the keystore password, because Godot's bundle export takes only one.
- [ ] Back up the keystore file and its password somewhere outside GitHub. Secrets can't be read back.
- [ ] Merge the release branch to `main`. Merging publishes nothing.
- [ ] Actions > **Release** > **Run workflow** on `main`, tag `v1.2.1`, `build: check`. It builds a bundle with a throwaway key, checks it and publishes nothing.
- [ ] Run it with `build: signed` to get the signed files as a workflow artifact and test them. This publishes nothing.
- [ ] Run it again with tag `v1.2.1` and `build: release`. The GitHub release gets `bannerfall-1.2.1.apk` and `bannerfall-1.2.1.aab`.
- [ ] Install the APK on a phone and go through [Check on a phone](#check-on-a-phone).

## 2. Set up the app in Play Console

- [ ] **Create app.** Name from [listing.md](listing.md), English (United States), Game, Free. Creating the app also registers the package name to your account.
- [ ] **App content.** Go through [app-content.md](app-content.md) from top to bottom. Read the target audience part before answering it.
- [ ] **Store settings.** Category, tags, contact email and website from [listing.md](listing.md).
- [ ] **Main store listing.** Name, short and full description from [listing.md](listing.md). From [graphics/](graphics): `icon-512.png`, `feature-graphic.png`, then `screenshot-1` to `screenshot-6` in order.
- [ ] **Countries.** Pick where the test and the release are available.
- [ ] **App signing.** Google makes its own app signing key by default. Phones with an APK from GitHub can then not update from Play: they must uninstall first, which deletes their progress. To let the 1.2.1 APK update, use Change key on the Play app signing page and give Google the key that signed it. This is possible only before the first open test or production release ([source](https://support.google.com/googleplay/android-developer/answer/9842756)).

## 3. Closed test

Needed only for a personal developer account created after 13 November 2023. With any other account, skip to step 4.

- [ ] Testing > Closed testing > create a track and upload `bannerfall-1.2.1.aab`.
- [ ] Paste "What's new" from [listing.md](listing.md) and roll out.
- [ ] Add testers and send them the opt-in link. Ask at least 15 people, so that 12 stay.
- [ ] Keep at least 12 testers opted in for 14 days in a row. Anyone who leaves and rejoins starts again. Internal testing does not count.
- [ ] Ask testers to play and write down what they say. The application asks how they used the game and what you changed.
- [ ] Dashboard > **Apply for production access**. Google usually answers within 7 days.

## 4. Production

- [ ] Production > Create new release, with the latest `.aab` and "What's new", then send it for review.

## Check on a phone

- Settings > Privacy policy opens the page in the browser, and Back returns to the game.
- Home on a short phone or with Text size Larger: scroll down to Looks, Records and How to play.
- Android 13 or later with themed icons on: the banner icon takes the theme colour.
- A battle, a merge and a banner choice play as before.

## Every later upload

1. Raise `config/version` in `project.godot` and set `version/code` in both presets of `export_presets.cfg`. The code comes from the name: 1.2.1 is 10201. A unit test fails if they don't match.
2. Add `docs/release-notes/v<version>.md`, merge, and run Release with the new tag. The bundle then goes to internal testing by itself once [play-upload.md](play-upload.md) is set up.
3. If the update adds network access, ads, analytics or purchases, first update [app-content.md](app-content.md), the Data safety form and the privacy policy.

## Building on your own PC

Needs Godot 4.6.3 with export templates, JDK 17 and the Android SDK.

```sh
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/upload.jks
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<key alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<keystore password>
GODOT=~/godot/godot tools/build_release.sh      # tests, then build/bannerfall.aab
```

`PLAY_BUILD=check tools/build_release.sh` tests the export with a throwaway key and deletes the result.

## Play rules, checked 22 December 2026

| Rule | Bannerfall | Source |
| --- | --- | --- |
| New apps target Android 16 (API 36) since 31 August 2026 | the 1.2.1 APK targets 36; the bundle preset is set to 36 | [Target API level](https://developer.android.com/google/play/requirements/target-sdk) |
| Apps targeting API 35 or higher support 16 KB memory pages | the 64-bit libraries in the 1.2.1 APK are aligned to 16 KB; the build script checks the bundle too | [Page sizes](https://developer.android.com/guide/practices/page-sizes) |
| New apps upload an app bundle, and each upload has a higher version code | "Android Play" export preset, code 10201 | [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152) |
| Name 30, short description 80, full description 4000 characters | 24, 76 and 1503 | [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152) |
| Release notes up to 500 characters | 241 | [Prepare a release](https://support.google.com/googleplay/android-developer/answer/9859348) |
| Icon 512 x 512 PNG, feature graphic 1024 x 500 and 2 to 8 phone screenshots without alpha | done | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151) |
| Privacy policy in Play Console and inside the app, with a contact method | Settings > Privacy policy | [User data policy](https://support.google.com/googleplay/android-developer/answer/10144311) |
| Data safety form, even when nothing is collected | answers ready | [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) |
| App content declarations | answers ready | [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455) |
| 12 testers for 14 days on newer personal accounts | step 3 | [Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465) |
| Package name registered to a verified developer | automatic when the app is created | [Developer verification](https://developer.android.com/developer-verification/guides/google-play-console) |
