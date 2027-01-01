<img src="assets/icon/app_icon.png" width="96" alt="Downloadgram icon">

# Downloadgram

Save Instagram reels, videos, photos, stories and highlights to your Android
phone.

## Download

**[Download Downloadgram 1.0.3 for Android](https://drive.google.com/file/d/1SDJXtlDiPg0QCf9I3CBP8FkYPrCBYNuQ/view?usp=sharing)** (34 MB)

To install the app:

1. Download the APK file and open it on your phone. Google Drive may say that it
   cannot scan the file for viruses.
2. If Android asks, allow your browser or file manager to install apps.
3. Tap **Install**.

Android 10 or newer is recommended.

To check that your download is the original file, compare its SHA-256:
`9c11f43bdae91b9c3d2124e9f638eda0f7c1bdbb43c432f6ba3c1f6b1e23b044`

## How to use it

1. In Instagram, copy the link to a reel, post or story.
2. Open Downloadgram. The photos and videos appear by themselves.
3. Tap the download button on the ones you want, or **Save all**.

Files are saved in `Download/Downloadgram`, and you can view them in the app's
**Gallery** tab. If you reinstall the app, tap **Show earlier downloads** there to
see the files you saved before.

## Logging in

Most public posts work without an account. Stories, highlights and posts from
private accounts you follow need you to log in on Instagram's own page.

- The app never sees your password. Your login stays encrypted on your phone
  and is only sent to Instagram.
- **Instagram does not allow automated downloads and may restrict accounts that
  use them.** Log in at your own risk.

## Please use it responsibly

Only save media that is yours or that you have permission to keep, and respect
the privacy of people with private accounts.

Downloadgram is not affiliated with, endorsed by or connected to Instagram or
Meta.

## For developers

Built with Flutter. There is no server: everything runs on the phone.

### Run

```
flutter run --release        # on a connected phone
flutter test
flutter build apk --release --split-per-abi
```

Use release mode to judge speed. Debug builds are always slower.

### Structure

```
lib/
  main.dart        App entry point
  theme.dart       Colours and spacing
  models/          InstagramLink (link parsing), MediaPost and MediaItem
  services/        Instagram requests, page parsing, login session, saving, gallery, sharing
  providers/       App state (Riverpod)
  screens/         Home (download and gallery tabs), media viewer, login
  widgets/         Glass surface, tab bar, message card, buttons, dialog, media tile
```

### How it works

1. `LinkReceiver` picks up a link that was copied or shared in Instagram, and
   `InstagramLink.parse` works out what kind it is.
2. `InstagramApi` tries the public page first. Private posts, stories and
   highlights use the login session, if there is one.
3. `MediaSaver` saves the files to `Download/Downloadgram`.
4. `GalleryStore` lists that folder for the Gallery tab.

If downloads stop working, Instagram has probably changed its format. Look at
`instagram_api.dart` and `instagram_parser.dart` first.

### Rules to keep

- Send cookies only to `www.instagram.com`, and never log them.
- Use `Glass(blur: true)` only for fixed bars. Live blur is slow on many items.
