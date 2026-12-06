import * as admin from "firebase-admin";
import { onValueWritten } from "firebase-functions/v2/database";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";

admin.initializeApp();

const REGION = "europe-west1";

interface LiveFixPayload {
  lat: number;
  lng: number;
  speed?: number;
  heading?: number;
  accuracy?: number;
  ts: number;
  shiftId: string;
  status?: string;
}

function haversineMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  const R = 6371000;
  const toRad = (d: number) => (d * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

/**
 * Triggered on `/live/{uniId}/{busId}` updates.
 * Computes arrival ETA to placed stops and sends deduplicated 2-minute FCM alerts.
 */
export const onLiveFixWritten = onValueWritten(
  { ref: "/live/{uniId}/{busId}", region: REGION },
  async (event) => {
    const after = event.data.after.val() as LiveFixPayload | null;
    if (!after || !after.shiftId) return;

    const { uniId, busId } = event.params;
    const db = admin.firestore();
    const stopsSnap = await db.collection(`universities/${uniId}/stops`).get();

    const speedMps = Math.max(after.speed ?? 0, 8 / 3.6);
    for (const doc of stopsSnap.docs) {
      const stop = doc.data();
      if (typeof stop.lat !== "number" || typeof stop.lng !== "number") {
        continue; // Skip TODO(survey) stops
      }
      const distMeters = haversineMeters(after.lat, after.lng, stop.lat, stop.lng);
      const etaSeconds = distMeters / speedMps;

      if (etaSeconds <= 120) {
        const dedupRef = db.doc(
          `universities/${uniId}/notificationDedup/${after.shiftId}_${doc.id}`
        );
        const alreadySent = await db.runTransaction(async (tx) => {
          const snap = await tx.get(dedupRef);
          if (snap.exists) return true;
          tx.set(dedupRef, {
            busId,
            stopId: doc.id,
            sentAt: admin.firestore.FieldValue.serverTimestamp(),
          });
          return false;
        });

        if (!alreadySent) {
          const stopNameTr = stop.names?.tr ?? doc.id;
          const stopNameEn = stop.names?.en ?? doc.id;
          await admin.messaging().send({
            topic: `uni_${uniId}_stop_${doc.id}`,
            notification: {
              title: "RingBak",
              body: `${stopNameTr} / ${stopNameEn}: ~2 dk`,
            },
            data: {
              type: "arriving_2min",
              uniId,
              busId,
              stopId: doc.id,
            },
          });
        }
      }
    }
  }
);

/**
 * Scheduled daily metrics aggregation and old positionHistory cleanup (30 days).
 */
export const aggregateDailyMetrics = onSchedule(
  { schedule: "every day 02:00", timeZone: "Europe/Istanbul", region: REGION },
  async () => {
    const db = admin.firestore();
    const unisSnap = await db.collection("universities").get();
    const cutoff = admin.firestore.Timestamp.fromMillis(
      Date.now() - 30 * 24 * 60 * 60 * 1000
    );

    for (const uniDoc of unisSnap.docs) {
      const uniId = uniDoc.id;
      const oldHistory = await db
        .collection(`universities/${uniId}/positionHistory`)
        .where("ts", "<", cutoff)
        .limit(500)
        .get();

      const batch = db.batch();
      for (const h of oldHistory.docs) {
        batch.delete(h.ref);
      }

      const dateKey = new Date().toISOString().slice(0, 10);
      batch.set(
        db.doc(`universities/${uniId}/metrics/daily/${dateKey}`),
        {
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          cleanedHistoryCount: oldHistory.size,
        },
        { merge: true }
      );
      await batch.commit();
    }
  }
);

/**
 * Scheduled check to flag buses with no live fix during active shifts.
 */
export const flagStaleShiftBuses = onSchedule(
  { schedule: "every 5 minutes", region: REGION },
  async () => {
    const db = admin.firestore();
    const unisSnap = await db.collection("universities").get();
    const nowMs = Date.now();

    for (const uniDoc of unisSnap.docs) {
      const uniId = uniDoc.id;
      const liveSnap = await admin.database().ref(`/live/${uniId}`).get();
      const liveData = (liveSnap.val() ?? {}) as Record<string, LiveFixPayload>;
      for (const [busId, fix] of Object.entries(liveData)) {
        if (fix && nowMs - fix.ts > 180_000) {
          await db
            .doc(`universities/${uniId}/buses/${busId}`)
            .set({ gpsHealth: "stale" }, { merge: true });
        }
      }
    }
  }
);

/**
 * Admin callable: sends bilingual emergency broadcast to university topic.
 */
export const sendEmergencyBroadcast = onCall(
  { region: REGION },
  async (request) => {
    const claims = request.auth?.token;
    if (!claims || claims.role !== "admin") {
      throw new HttpsError("permission-denied", "Admin role required.");
    }
    const uniId = claims.uniId as string;
    const { titleTr, titleEn, bodyTr, bodyEn } = request.data as {
      titleTr: string;
      titleEn: string;
      bodyTr: string;
      bodyEn: string;
    };

    await admin.firestore().collection(`universities/${uniId}/announcements`).add({
      titles: { tr: titleTr, en: titleEn },
      bodies: { tr: bodyTr, en: bodyEn },
      severity: "critical",
      publishedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await admin.messaging().send({
      topic: `uni_${uniId}`,
      notification: {
        title: `${titleTr} / ${titleEn}`,
        body: `${bodyTr} / ${bodyEn}`,
      },
      data: { type: "emergency", uniId },
    });

    return { ok: true };
  }
);
