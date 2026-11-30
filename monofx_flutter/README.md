# MONO FX — Flutter app

Native Flutter edition of the React web app in `../`. This is the app intended
for Android and iOS distribution; the web app remains the behavioral reference.

## What works today

- **Converter** — 153 currencies + BTC/ETH/gold/silver, live/cached/offline
  rates, expression keypad with haptics, swap, quick pairs, copy, fee simulator,
  auto-logged history and shareable receipts.
- **Rate sources** — `open.er-api.com` for fiat, CoinGecko for BTC/ETH and
  gold-api.com for XAU/XAG, all cached with bundled fallbacks so the app never
  dead-ends offline.
- **History** — searchable ledger, restore/delete, native CSV export, mono
  receipt with barcode and native share sheet (`share_plus`).
- **Basket** — one amount across up to 10 targets with copy/share summary.
- **Profile & settings** — guest/device-local identity, local history control,
  persisted theme, precision and regional number format.
- **Native polish** — app id `app.monofx.console`, display name **MONO FX**,
  generated launcher icons for both platforms, status/navigation bar theming,
  safe-area handling.

Deferred to later milestones: account auth, trip folders, rate alerts,
watchlist, 7-day chart, calculator/tip splitter, voice input, notifications.

## Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run                      # Windows desktop / Chrome during development
flutter build apk --release      # Android (requires SDK + JDK 17)
flutter build appbundle --release
```

Regenerate launcher icons after changing `assets/icon/mono_fx_icon.png`:

```bash
dart run flutter_launcher_icons
```

## Native builds

### Android

Install Android SDK + JDK 17, then:

```bash
flutter config --android-sdk <path-to-sdk>
flutter doctor
flutter build apk --release
```

For signed releases create `android/keystore.properties` (git-ignored):

```properties
storeFile=../upload.jks
storePassword=...
keyAlias=monofx
keyPassword=...
```

### iOS

iOS cannot be compiled on Windows. The macOS GitHub Actions workflow
(`.github/workflows/ios.yml`) builds and uploads to TestFlight via fastlane.
Required repository secrets:

| Secret | Purpose |
| --- | --- |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_CONTENT` | App Store Connect API key (p8 contents) |
| `IOS_CERT_BASE64`, `IOS_CERT_PASSWORD` | Distribution certificate (base64 p12) |
| `IOS_PROFILE_BASE64` | App Store provisioning profile (base64) |

Android release secrets for `.github/workflows/android.yml`:

| Secret | Purpose |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Upload keystore (base64 JKS) |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Keystore credentials |

Push a `v*` tag (or run the workflow manually) to produce signed artifacts.

## Source mapping (web → Flutter)

| Web | Flutter |
| --- | --- |
| `src/lib/currencies.ts` | `lib/core/currencies.dart` |
| `src/lib/money.ts` | `lib/core/money.dart` |
| `src/lib/ledger.ts` | `lib/core/ledger.dart` |
| fee simulator | `lib/core/fees.dart` |
| `src/hooks/useRates.ts` | `lib/data/rates_repository.dart` + asset rates |
| `src/hooks/useHistory.ts` (ledger) | `lib/data/history_repository.dart` + `lib/state/history_controller.dart` |
| `src/lib/settings.ts` | `lib/state/preferences.dart` |
| `src/App.tsx` / components | `lib/screens/`, `lib/widgets/` |
