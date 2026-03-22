# Sparrow Native (iOS)

Native iOS rebuild for Sparrow Expenses using SwiftUI and a Liquid Glass-inspired visual system.

Status: Archived for reference while the next mobile app direction shifts to Flutter.

## Current implementation
- 5-tab app shell: Home, Activity, Insights, Plan, Settings.
- Global FAB quick actions for Expense, Income, Investment, Transfer, Remittance.
- Login gate using `/api/auth/login` with persisted session token restore on launch.
- Shared app context (month, account scope, dual-currency settings).
- API client foundation with typed endpoints and async request support.
- Home and Activity wired to live `/api/ledger` and `/api/accounts` data.

## Generate project
```bash
cd archive/native-apps/ios-native
xcodegen generate
```

## Build from terminal
```bash
xcodebuild \
  -project SparrowNative.xcodeproj \
  -scheme SparrowNative \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  build
```

## API base URL
Default API base URL is `http://127.0.0.1:5001` and can be overridden in code via `APIConfig`.
