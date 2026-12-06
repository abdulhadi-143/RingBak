# RingBak Pilot Runbook (Mersin University — Çiftlikköy Campus)

## Pre-Launch Checklist
1. **Firebase Project:**
   - Enable Auth, Firestore, Realtime Database, Cloud Messaging, Hosting, and App Check.
   - Deploy rules and functions:
     ```bash
     firebase deploy --only firestore:rules,database:rules,functions
     ```
2. **Offline Campus Map Extract:**
   - Generate the Çiftlikköy vector-tile extract (zoom 13–17) using Planetiler or Protomaps from OpenStreetMap data.
   - Host the `.pbf` tile tree on Firebase Hosting and update the `tiles` URL in `assets/map/style_light.json` and `assets/map/style_dark.json`.
3. **Field Survey (1st Loop):**
   - Assign the pilot driver (`bus_pilot_01`).
   - Enable **Record Route Mode** on the Driver screen and drive the Çiftlikköy loop once to capture the real polyline.
   - Open `/admin` -> **Stop Editor** and place the 7 stops (`Rektörlük`, `Mühendislik F Blok`, `Kütüphane`, `Hastane`, `Yurtlar`, `Vadi`, `Merkez Amfi`) in real stop order.
   - Enter the verified weekday/weekend/holiday departure times.

## Day-One Driver Onboarding
1. Install the RingBak release APK on the pilot driver's Android phone.
2. Exempt RingBak from battery optimization (Settings -> Battery -> Unrestricted) so background GPS stays active with the screen off.
3. Open RingBak -> select **Driver** -> tap **Start Shift** and verify the GPS fix counter increments every 3–5 seconds.
4. Verify on a Student phone that the shuttle appears, ETA updates within 5 seconds, and disabling Wi-Fi/mobile data for 2 minutes queues fixes and flushes cleanly upon reconnect.
