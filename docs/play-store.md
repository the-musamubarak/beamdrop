# Publishing BeamDrop on Google Play

Follow the steps in order. The texts and answers are ready to copy.

## 1. Developer account

Sign up at https://play.google.com/console (one-time fee, identity check).

- An **organization** account does not need the test with 12 people, but Google asks for proof that the business exists.
- A new **personal** account must run a closed test first: at least 12 people opted in for 14 days in a row. See [Google's rules](https://support.google.com/googleplay/android-developer/answer/14151465).

To receive donations, also create a payments profile in the Play Console and check that your country is supported.

## 2. Create the app

- Name: BeamDrop. Language: English (US). App, not game. Free.
- Keep Play App Signing on. The upload key only proves that an upload comes from you, and Google can reset it if you lose it.

## 3. Store listing

Everything is in `fastlane/metadata/android/en-US`:

| Play Console field | File |
| --- | --- |
| App name | `title.txt` |
| Short description | `short_description.txt` |
| Full description | `full_description.txt` |
| App icon | `images/icon.png` |
| Feature graphic | `images/featureGraphic.png` |
| Phone screenshots | `images/phoneScreenshots/` |

Category: Tools. The contact email is shown publicly, so use a business address.

## 4. App content

| Question | Answer |
| --- | --- |
| Privacy policy | https://github.com/the-musamubarak/beamdrop/blob/main/PRIVACY.md |
| Ads | No |
| App access | All functionality is available without special access |
| Target audience | 13 and over |
| Data safety: collects or shares user data | No. Files go directly to the device the user chooses, and nothing reaches us |
| Content rating | Utility. Users can exchange content with each other: yes, only with people nearby whom they choose |
| Government, financial or health app, news | No |

## 5. Permission declarations

Google reviews these by hand and can refuse them. Each answer describes what the app does today.

**See all apps (QUERY_ALL_PACKAGES)**

> The core purpose of BeamDrop is peer-to-peer file sharing. Users can send an installed app to a nearby device. To let them choose any app, BeamDrop shows the list of installed apps. The list is only displayed on the device. It is never uploaded, shared or used for ads or analytics.

**Install apps (REQUEST_INSTALL_PACKAGES)**

> The core purpose of BeamDrop is peer-to-peer file sharing. When a user receives an APK file from a nearby device and taps to open it, Android asks the user to confirm the installation. BeamDrop never installs anything by itself and does not update itself.

**Photos and videos (READ_MEDIA_IMAGES, READ_MEDIA_VIDEO)**

> Sending photos and videos to nearby devices is the core, frequently used function of BeamDrop. Users browse their albums and select many items at once, and the files must be sent unchanged with their original name, date and quality. The system photo picker does not give the app the original file names.

**Foreground service (dataSync)**

> When the user sends files or accepts an incoming transfer, a notification shows the progress. The service runs only during that transfer and stops when they are complete. If it were interrupted, the transfer would fail and the files would be incomplete.

This one needs a video link. Record the screen, upload it to YouTube as unlisted, and show: open BeamDrop, accept a large video from another phone, press the home button, pull down the notifications to show the progress, and open the finished file.

**If Google refuses one:** the app also works without the first three, with fewer features. Remove the feature, not only the form.

## 6. Donations

Under Monetize with Play, create four one-time products. The IDs must match exactly:

| Product ID | Name |
| --- | --- |
| `beamdrop_android_donate_5` | Small donation |
| `beamdrop_android_donate_10` | Medium donation |
| `beamdrop_android_donate_20` | Large donation |
| `beamdrop_android_donate_50` | Very large donation |

Choose the prices yourself and activate them. The app shows the prices from Google. Until then, the donate buttons are disabled.

## 7. Upload

1. Testing, Closed testing, create a track, and upload `BeamDrop-1.2.2-playstore.aab`.
2. Release notes: copy the newest entry of `app/assets/CHANGELOG.md`.
3. Invite the testers. They need to join with the link and install the app from Google Play.
4. When the 14 days are over, apply for production access. With an organization account, publish to production directly once your own test is fine.

Anyone who has the test APK installed must uninstall it first, as it is signed with a different key.

## Every update

Increase the version in `app/pubspec.yaml`, including the number after the `+`. Then build with your upload key in `app/android/key.properties` (never commit it):

```bash
cd app && flutter build appbundle --release
```
