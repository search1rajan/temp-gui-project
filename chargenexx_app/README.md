# ChargeNexx

Flutter application for ChargeNexx.

## Google Maps configuration

- Android: add `MAPS_API_KEY=your-restricted-key` to `android/local.properties`.
- iOS: copy `ios/Flutter/Local.xcconfig.example` to
  `ios/Flutter/Local.xcconfig` and set `MAPS_API_KEY` there.

Restrict the key to this app's Android/iOS identifiers and the Maps SDKs it uses.
Do not commit the local config files.
