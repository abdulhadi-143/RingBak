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

## Documentation
- `docs/schema.md` — RTDB & Firestore data model
- `docs/api.md` — Cloud Functions & repository interfaces
- `docs/diagrams.md` — Architecture, live tracking, and offline sync diagrams
- `docs/design-system.md` — Mersin University palette & typography tokens
- `docs/DECISIONS.md` — Architecture decision records (ADR-001 to ADR-006)
- `docs/pilot-runbook.md` — Day-one pilot onboarding checklist
