import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

if (!admin.apps.length) {
  admin.initializeApp();
}

/**
 * Verifies a 4-digit Driver PIN against server-only /driverAuth
 * and binds the caller's Firebase Anonymous Auth UID to the authorized busId.
 * Students can NEVER read /driverAuth or write directly to /live.
 */
export const verifyDriverPin = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "Anonymous sign-in required before verifying driver PIN."
      );
    }

    const pin = String(data?.pin ?? "").trim();
    if (!/^\d{4}$/.test(pin)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "PIN 4 haneli olmalıdır."
      );
    }

    const db = admin.database();
    const snap = await db.ref("driverAuth").once("value");
    const drivers = snap.val() || {};

    let matchedBusId: string | null = null;
    let vehicleLabel = "";

    for (const [busId, entry] of Object.entries<any>(drivers)) {
      if (entry && entry.enabled === true && String(entry.pin) === pin) {
        matchedBusId = busId;
        vehicleLabel = String(entry.vehicleLabel || busId);
        break;
      }
    }

    if (!matchedBusId) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Hatalı PIN · Yetkisiz erişim engellendi."
      );
    }

    await db.ref(`driverSessions/${context.auth.uid}`).set({
      busId: matchedBusId,
      vehicleLabel,
      verifiedAt: admin.database.ServerValue.TIMESTAMP,
    });

    return { ok: true, busId: matchedBusId, vehicleLabel };
  });
