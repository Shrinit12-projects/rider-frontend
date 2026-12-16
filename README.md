# Wanderer Rider

A Flutter starter app for the Wanderer rider experience.

## Run

```sh
flutter pub get
flutter devices
flutter run -d emulator-5554
```

The Android platform project is included. Start an Android emulator before
running the app. The splash, welcome, sign in, and create account screens are
implemented in `lib/main.dart`. Sign in and sign up send JSON email/password
requests to `https://wanderer.reistta.com/signin` and `/signup`.

Run `./build-apk.ps1` in PowerShell to build a release APK named
`Wanderer.apk` in `build/app/outputs/flutter-apk/`.
