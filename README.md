# RingBak

Live campus-shuttle ("Ring") tracking platform built for **Mersin University (Çiftlikköy Campus)** and designed to scale across multiple universities and dedicated GPS trackers.

## Features Implemented (Phases 1–9)
- **Role-Based Entry & Routing:** `GoRouter` guards isolating `student`, `driver`, and `admin` routes, with Demo Mode (`DemoAuthRepository`) and a one-line DI switch (`AppConstants.useFirebaseAuth` / `useFirebaseBackend`) for Firebase.
- **Turkish (Default) & English:** 100% localized via `lib/l10n/app_tr.arb` and `lib/l10n/app_en.arb`, plus Mersin University corporate colors (`#182958` Navy & `#F47920` Orange).
- **Offline-First Map & Seed Data:** `SeedLoader` (`seed/mersin.json` with `TODO(survey)` guards), `CampusMapView` (`maplibre_gl` wrapper), `OfflineMapManager`, and OSM attribution.
- **Driver Console:** `ShiftController` state machine (Start/Pause/Resume/Finish + crash recovery), `LocationSource` (`PhoneGpsSource`), `PersistentQueueRepository` FIFO offline queue with deduplication, and **Record Route Mode**.
- **Student Tracking & Recommendations:** Pure Dart `EtaEngine` (route snapping, EMA speed smoothing with 8 km/h floor, loop wrap-around, stale >30s detection) and `RecommendationEngine` (Wait / Walk / optional Public Transport).
- **Timetable, Profile, Settings & Weather:** Day-type tabs, Open-Meteo weather (30-min cache), accessibility toggles (high contrast, reduce motion, voice arrival, one-hand mode), and TR/EN privacy notice.
- **Cloud Functions & Security Rules:** TypeScript functions (`functions/src/index.ts`), custom-claim Firestore/RTDB rules, and emulator rules tests (`functions/test/rules.test.ts`).
- **Admin Web Dashboard (`/admin`):** Live fleet view, Stop Editor, Maintenance Log, Emergency Broadcast confirmation, and PDF report export.
- **Interactive Web Preview (`index.html`):** Standalone GitHub Pages preview with animated Çiftlikköy loop, live Open-Meteo weather, voice ETA, and offline queue simulation.

## Local Setup & Verification
```bash
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --coverage
```

For Cloud Functions & security rules tests:
```bash
cd functions
npm install
npm run lint
npm run build
```

## Capacitor Shell (web PWA → Android/iOS)

`capacitor/` wraps the existing web PWA so `@capacitor/geolocation` is a real
native plugin instead of a runtime hope. It is a separate folder on purpose:
`npx cap add` generates `capacitor/android/` and `capacitor/ios/`, which must
never collide with the Flutter app at the repo root.

- **One source of truth:** `capacitor/scripts/build-web.mjs` copies the root
  `index.html`, `manifest.json`, `sw.js`, `icon.svg` and `seed/` into
  `capacitor/dist/` (the `webDir`, gitignored) at build time. `index.html` is
  never forked into a drifting second copy. It warns that `favicon-32.png`,
  `icon-192.png` and `icon-512.png` are referenced but not in the repo, and
  copies them automatically if they are added.
- **No bundler:** `index.html` cannot `import { Geolocation }`, so on native it
  calls `window.Capacitor.registerPlugin("Geolocation")` — the same call the
  `@capacitor/geolocation` package itself makes — and uses
  `checkPermissions` / `requestPermissions({ permissions: ["location"] })`,
  `getCurrentPosition`, `watchPosition(options, (position, err) => …)` and
  `clearWatch({ id })` for both student location and the driver live-share
  watch. In a browser it falls back to `navigator.geolocation`.
- **Foreground only:** the plugin does not provide background geolocation, so
  driver sharing stops being reliable once the app is backgrounded or killed.
- **App id is provisional:** `capacitor.config.json` uses `me.hadihue.ringbak`,
  derived from the `hadihue.me` domain already in `index.html`. Confirm or
  change it *before* `npx cap add` and any store submission; afterwards it
  also lives inside the generated native projects.
- **Requirements (Capacitor 9):** Node 24+, Android Studio 2026.1.4+ with an
  Android SDK for Android, and macOS with Xcode 27+ for iOS. iOS cannot be
  built on Linux.

Android, from the repo root:

```bash
cd capacitor
npm ci
npm run build
npx cap add android
```

Then add the location permissions the plugin requires to
`capacitor/android/app/src/main/AndroidManifest.xml` (the template only ships
`INTERNET`; the optional `android.hardware.location.gps` feature is left out
because the timetable works without GPS):

```xml
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

```bash
npx cap sync android
npx cap open android
```

iOS, on a Mac:

```bash
cd capacitor
npm ci
npm run build
npx cap add ios
```

Then add both privacy descriptions the plugin requires to
`capacitor/ios/App/App/Info.plist` (`NSLocationWhenInUseUsageDescription` and
`NSLocationAlwaysAndWhenInUseUsageDescription`, same string is fine, e.g.
"RingBak uses your location to show the campus Ring and, for drivers, to share
the shuttle's live position during a shift."), then:

```bash
npx cap sync ios
npx cap open ios
```

After any web change, run `npm run sync` in `capacitor/` (rebuilds `dist/`
from the root files, then `cap sync`). Commit the generated `android/` and
`ios/` projects once the permissions above are in — otherwise they are lost on
the next `cap add` — but not `node_modules/`, `dist/`, or native build
outputs, which `capacitor/.gitignore` covers. Before a Google Play submission,
re-check Play's location policy: the plugin notes that Capacitor 9 apps
needing precise location for momentary, user-initiated features may need its
`<os-location-button>` or a policy declaration.

## Documentation
- `docs/schema.md` — RTDB & Firestore data model
- `docs/api.md` — Cloud Functions & repository interfaces
- `docs/diagrams.md` — Architecture, live tracking, and offline sync diagrams
- `docs/design-system.md` — Mersin University palette & typography tokens
- `docs/DECISIONS.md` — Architecture decision records (ADR-001 to ADR-006)
- `docs/pilot-runbook.md` — Day-one pilot onboarding checklist
