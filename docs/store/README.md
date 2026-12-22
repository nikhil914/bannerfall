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

- [ ] The repository needs the Actions secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD`. Use the key that signed 1.0.0. The key password must be the same as the keystore password, because Godot's bundle export takes only one.
- [ ] Back up the keystore file and its password somewhere outside GitHub. Secrets can't be read back.
- [ ] Actions > **Release** > **Run workflow** with `build: check`. It builds a bundle with a throwaway key and publishes nothing.
- [ ] Merge to `main`, then run it again with tag `v1.2.1` and `build: release`. The GitHub release gets the APK and the `.aab`.

GitHub doesn't start Actions in a private repository while a payment has failed or the spending limit is used up (Settings > Billing & plans).

## 2. Set up the app in Play Console

- [ ] **Create app.** Name from [listing.md](listing.md), English (United States), Game, Free.
- [ ] **App content.** Go through [app-content.md](app-content.md).
- [ ] **Store settings.** Category, tags, contact email and website from [listing.md](listing.md).
- [ ] **Main store listing.** Text from [listing.md](listing.md). From [graphics/](graphics): `icon-512.png`, `feature-graphic.png`, then `screenshot-1` to `screenshot-6` in order.
- [ ] **Countries.** Pick where the test and the release are available.

## 3. Closed test

Needed only for a personal developer account created after 13 November 2023. With any other account, skip to step 4.

- [ ] Testing > Closed testing > create a track and upload the `.aab`. Accept Play App Signing. This first upload ties the app to your upload key.
- [ ] Paste "What's new" from [listing.md](listing.md) and roll out.
- [ ] Add testers and send them the opt-in link. Ask at least 15 people, so that 12 stay.
- [ ] Keep at least 12 testers opted in for 14 days in a row. Internal testing does not count.
- [ ] Ask testers to play and write down what they say. The application asks how they used the game and what you changed.
- [ ] Dashboard > **Apply for production access**. Google usually answers within 7 days.

## 4. Production

- [ ] Production > Create new release, with the latest `.aab` and "What's new", then send it for review.

Google signs the installs from Play with its own app signing key. If that differs from the key of the sideloaded APK, phones with the sideloaded game must uninstall it before installing from Play, which deletes their progress.

## Every later upload

1. Raise `config/version` in `project.godot` and set `version/code` in both presets of `export_presets.cfg`. The code comes from the name: 1.2.1 is 10201. A unit test fails if they don't match.
2. Add `docs/release-notes/v<version>.md`, merge, and run Release with the new tag.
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
| New apps target Android 16 (API 36) since 31 August 2026 | targets 36 | [Target API level](https://developer.android.com/google/play/requirements/target-sdk) |
| Native code supports 16 KB memory pages | the 64-bit libraries in the 1.2.1 APK are aligned to 16 KB | [Page sizes](https://developer.android.com/guide/practices/page-sizes) |
| New apps upload an app bundle | "Android Play" export preset, bundle not built yet | [App bundles](https://developer.android.com/guide/app-bundle) |
| Privacy policy in Play Console and inside the app | Settings > Privacy policy | [User data policy](https://support.google.com/googleplay/android-developer/answer/10144311) |
| 12 testers for 14 days on newer personal accounts | step 3 | [Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465) |
