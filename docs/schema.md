# RingBak Database Schema

## Realtime Database (High-Frequency Live Positions)
Single overwritten node per active bus (cost-aware, never appended):
- `/live/{uniId}/{busId}`:
  - `lat` (number)
  - `lng` (number)
  - `speed` (number, m/s)
  - `heading` (number, degrees)
  - `accuracy` (number, meters)
  - `ts` (number, UTC epoch ms)
  - `shiftId` (string)
  - `status` (`active` | `paused`)

## Cloud Firestore
- `universities/{uniId}`: `name`, `languages`, `campusBounds`, `defaultCenter`, `timezone`, `featureFlags`, `mapStyleLightUrl`, `mapStyleDarkUrl`
- `universities/{uniId}/routes/{routeId}`: `name`, `polyline` (encoded), `direction`, `active`
- `universities/{uniId}/stops/{stopId}`: `names` (`tr`, `en`), `lat`, `lng`, `order`, `routeIds`, `type`, `accessibilityNotes`
- `universities/{uniId}/buses/{busId}`: `label`, `capacity`, `status`, `assignedDriverId`, `gpsHealth`
- `universities/{uniId}/shifts/{shiftId}`: `busId`, `driverId`, `startedAt`, `endedAt`, `pauses[]`, `stats`
- `universities/{uniId}/timetables/{id}`: `routeId`, `trips[]`, `dayType`, `validFrom`, `validTo`, `overrides`
- `universities/{uniId}/announcements/{id}`: `titles` (`tr`, `en`), `bodies` (`tr`, `en`), `severity`, `publishedAt`, `expiresAt`
- `universities/{uniId}/positionHistory/{id}`: batched fixes uploaded after offline recovery
- `universities/{uniId}/notificationDedup/{shiftId_stopId}`: idempotency lock for 2-min arrival FCM
- `universities/{uniId}/metrics/daily/{date}`: aggregated daily stats
- `users/{uid}`: `role` (`student` | `driver` | `admin`), `uniId`, `language`, `theme`, `favorites[]`, `fcmTokens[]`
