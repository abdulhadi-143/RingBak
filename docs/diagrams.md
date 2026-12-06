# RingBak Architecture & Flow Diagrams

## 1. System Architecture
```mermaid
flowchart LR
  Driver["Driver App (Phone GPS)"] -->|3-5s fix| RTDB["Firebase RTDB /live"]
  Driver -->|Offline batch| Queue["Local Persistent Queue"]
  Queue -->|Reconnect| History["Firestore positionHistory"]
  RTDB -->|Stream| Student["Student App (MapLibre + EtaEngine)"]
  RTDB -->|Trigger| Fn["Cloud Functions (europe-west1)"]
  Fn -->|FCM| Student
  Admin["Admin Web (/admin)"] -->|Manage| FS["Cloud Firestore"]
  FS --> Student
```

## 2. Live Tracking & Notification Sequence
```mermaid
sequenceDiagram
  participant D as Driver Phone
  participant R as RTDB /live
  participant F as Cloud Function
  participant S as Student App
  D->>R: Write {lat, lng, speed, ts, shiftId}
  R-->>S: Realtime stream update
  S->>S: EtaEngine.computeEta + RecommendationEngine
  R->>F: onLiveFixWritten trigger
  F->>F: Check <= 120s & dedup lock
  F-->>S: FCM arriving_2min (topic)
```

## 3. Offline Queue Sync Sequence
```mermaid
sequenceDiagram
  participant GPS as LocationSource
  participant SC as ShiftController
  participant Q as QueueRepository
  participant Repo as LiveLocationRepository
  GPS->>SC: LiveFix
  alt Network Offline
    SC->>Q: enqueue(fix) [deduplicated]
  else Network Reconnected
    SC->>Q: peekOldest(50)
    SC->>Repo: uploadHistoryBatch
    SC->>Q: removeBatch
  end
```
