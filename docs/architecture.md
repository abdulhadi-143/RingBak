# RingBak Architecture (Phase 1)

## Clean Architecture Layers
Each feature follows `data -> domain -> presentation`:
- **Domain:** Pure Dart models and repository interfaces (`AuthRepository`, `AppUser`, `UserRole`).
- **Data:** Swappable implementations (`DemoAuthRepository`, `FirebaseAuthRepository`).
- **Presentation:** Riverpod-connected Material 3 screens (`EntryScreen`, `StudentShell`, `DriverScreen`, `AdminScreen`).

## Routing & Role Guards
- `GoRouter` reads `authStateProvider` and delegates to `resolveRouteRedirect`.
- Unauthenticated users are always routed to `/entry`.
- `student` is restricted to `/student/*`.
- `driver` is restricted to `/driver*`.
- `admin` is restricted to `/admin*`.
