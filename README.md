# Alannah

A precise, calm Android calculator in Flutter. Offline, no ads, no tracking.

## Build

```bash
flutter create --org com.alan --project-name alannah .   # fills in missing Android scaffolding; existing files are kept
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter analyze
flutter test
flutter build apk --release --split-per-abi
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

## Real signing key (optional)

```bash
keytool -genkey -v -keystore ~/alannah-upload-key.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload
cp android/key.properties.example android/key.properties   # then edit the values
```
Without `android/key.properties`, release builds use debug signing.

## Fonts and icons

Inter and JetBrains Mono (SIL OFL 1.1) are already in `assets/fonts/`.
To regenerate icons: `pip install pillow && python tools_make_icons.py`
(source artwork: `assets/icon/monogram.svg`).
