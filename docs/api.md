# RingBak Cloud Functions & Repository API

## Cloud Functions (`functions/src/index.ts`, region `europe-west1`)
1. `onLiveFixWritten` (RTDB trigger on `/live/{uniId}/{busId}`):
   - Computes distance & ETA to placed campus stops.
   - Sends a deduplicated `arriving_2min` FCM message to `uni_{uniId}_stop_{stopId}` using a Firestore transaction on `notificationDedup/{shiftId}_{stopId}`.
2. `aggregateDailyMetrics` (Scheduled daily at 02:00 `Europe/Istanbul`):
   - Purges `positionHistory` older than 30 days and writes summary counts to `metrics/daily/{date}`.
3. `flagStaleShiftBuses` (Scheduled every 5 minutes):
   - Marks `/live` entries older than 180s as `gpsHealth: "stale"` on the bus document.
4. `sendEmergencyBroadcast` (HTTPS Callable, requires `role == "admin"` claim):
   - Writes a `critical` announcement and broadcasts bilingual FCM to `uni_{uniId}`.

## Core Repository Interfaces
- `AuthRepository` (`lib/features/auth/domain/auth_repository.dart`)
- `UniversityConfigRepository`, `RouteRepository`, `StopRepository` (`lib/features/map/domain/`)
- `LiveLocationRepository`, `LocationSource` (`lib/features/tracking/domain/live_fix.dart`)
- `QueueRepository` (`lib/features/driver/domain/queue_repository.dart`)
- `TimetableRepository`, `AnnouncementRepository`
