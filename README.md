# FreshMart Supermarket POS (Flutter + Supabase + SQLite)

This repository is a runnable starter implementation of the four-screen UI/UX kit:
1. Active Checkout + camera barcode scanning
2. Fresh Produce / PLU weighing screen
3. Split Payment + digital receipt preferences
4. Inventory / batch expiry dashboard

## Requirements
- Flutter stable (Dart 3.4+)
- Android Studio / Xcode for device builds
- Supabase project (optional for local-only demo)

## Setup
```bash
flutter pub get
flutter run
```

The app runs locally with SQLite and demo products even when Supabase is not configured.

## Supabase configuration
1. Create a Supabase project.
2. Open SQL Editor and run `supabase/schema.sql`.
3. Configure authentication and row-level security policies for your store roles.
4. Run the app with:
```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```
Never put a service-role key in a mobile app. Use only the anon/publishable key with RLS.

## Current implementation status
- Implemented: four navigable screens, SQLite schema, demo product seed, cart, local order persistence, barcode camera screen, PLU selection, demo split tender UI, inventory batch view, Supabase outbox sync service.
- Demo only: sample loyalty points, scale weight, QR payload, card tender, receipt toggles, markdown preview.
- Not yet production-connected: Bluetooth scale protocol, certified SoftPOS/NFC provider, payment QR wallet API, WhatsApp/SMS delivery, manager PIN/biometric approval, multi-device Park & Recall QR, full role-based access, robust conflict resolution, profit calculations, reorder API.

## Android permissions
Camera scanning requires camera permission. Add to `android/app/src/main/AndroidManifest.xml` inside `<manifest>`:
```xml
<uses-permission android:name="android.permission.CAMERA" />
```

Bluetooth permissions depend on Android version and the scale SDK. Add only the permissions required by the chosen hardware and plugin version.

## iOS permissions
Add to `ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>Scan product barcodes during checkout.</string>
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Connect to a compatible weighing scale.</string>
```

## Important production work
- Configure authentication, staff roles, store membership and RLS policies.
- Use a payment provider's certified SDK for contactless card processing.
- Implement scale-specific BLE protocol and calibration.
- Implement a transactional sync worker with idempotency, retry/backoff and conflict handling.
- Store audit events server-side with restricted update/delete permissions.
- Add automated tests for pricing, tax, refunds, discounts, stock deduction and sync recovery.
