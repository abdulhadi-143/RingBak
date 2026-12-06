# RingBak Architecture & Product Decisions

## ADR-001: Auth DI Switch (`DemoAuthRepository` vs `FirebaseAuthRepository`)
- **Decision:** `authRepositoryProvider` selects `DemoAuthRepository` by default (`AppConstants.useFirebaseAuth = false`), overrideable via `--dart-define=USE_FIREBASE_AUTH=true` or a one-line change in `lib/core/constants/app_constants.dart`.
- **Rationale:** Enables immediate end-to-end testing by students and drivers without university SSO or Firebase project credentials.

## ADR-002: Missing `ringbak-prototype.html` in Initial Workspace
- **Decision:** `ringbak-prototype.html` was not present in the workspace during Phase 1 setup. `EntryScreen`, `index.html`, and `AppTheme` were implemented from Section 12 and updated with Mersin University's official colors (`#182958` and `#F47920`).
- **Follow-up:** If `ringbak-prototype.html` is added to the repository later, align copy and visual details against it in the active phase.

## ADR-003: Pure Redirect Resolver for GoRouter
- **Decision:** Extract `resolveRouteRedirect({required AppUser? user, required String location})` as a pure top-level function in `lib/core/router/app_router.dart`.
- **Rationale:** Allows exhaustive unit testing of role isolation (`student`, `driver`, `admin`, unauthenticated) without needing full widget tree pumping for every edge case.

## ADR-004: Localization Template (`app_tr.arb`)
- **Decision:** Turkish (`tr`) is the `template-arb-file` in `l10n.yaml` and fallback in `localeResolutionCallback`.
- **Rationale:** Matches Section 1 ("Turkish (default) and English, auto-detected, switchable in the app").

## ADR-005: Mersin University Corporate Color Theme
- **Decision:** Adopted Mersin University's official Corporate Identity colors (`#182958` Navy / Pantone 281 C and `#F47920` Orange / Pantone 158 C) in `AppTheme` and `index.html`.
- **Source:** Official *Kurumsal Kimlik Kullanım Kılavuzu* (`cdn.mersin.edu.tr`).

## ADR-006: MapLibre Offline Region Strategy & Vector-Tile Extract Fallback
- **Decision:** Use `maplibre_gl` (`^0.20.0`) with `downloadOfflineRegion` against a self-hosted `{z}/{x}/{y}.pbf` vector-tile extract or OpenFreeMap vector styles, keeping offline downloads compact and avoiding bulk-downloading from `tile.openstreetmap.org`.

## ADR-007: Zero-Cost Default Basemap (OpenFreeMap)
- **Decision:** Default MapLibre styles point to OpenFreeMap (`https://tiles.openfreemap.org/styles/liberty` for light mode and `https://tiles.openfreemap.org/styles/dark` for dark mode), requiring zero API keys and zero billing.
- **Rationale:** Allows immediate real-world map rendering for Mersin University Çiftlikköy (`36.7861, 34.5258`) at \$0 cost.
