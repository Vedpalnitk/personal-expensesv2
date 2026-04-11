# Sparrow Mobile (Android)

Flutter client for Sparrow Expenses.

## Status
- Active mobile target: Android
- iOS product work lives in `apps/ios-native`

## Run on Android
```bash
cd apps/sparrow_mobile
flutter pub get
flutter emulators --launch Medium_Phone_API_36.1
flutter run -d emulator-5554
```

## Notes
- The UI is a mobile adaptation of the Sparrow web console.
- The repository still contains the standard Flutter `ios/` runner files, but the go-forward iOS app is the native SwiftUI client.

## Flutter Docs
- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Flutter docs](https://docs.flutter.dev/)
