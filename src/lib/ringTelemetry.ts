export type DirectionKey = "dorms_to_campus" | "campus_to_dorms";

export interface ShuttleStop {
  id: string;
  order: number;
  name: string;
  lat: number;
  lng: number;
  etaOffsetMin: number;
}

export interface LiveShuttle {
  id: string;
  direction: DirectionKey;
  lat: number;
  lng: number;
  heading?: number;
  speed?: number; // km/h
  accuracy?: number;
  ts: number; // 13-digit epoch ms
}

export function distanceMeters(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const R = 6371000;
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

export function getWalkToStopInfo(userLat: number, userLng: number, stop: ShuttleStop) {
  const meters = Math.round(distanceMeters(userLat, userLng, stop.lat, stop.lng));
  const walkMinutes = Math.max(1, Math.round(meters / (1.35 * 60)));
  return {
    meters,
    walkMinutes,
    googleMapsUrl: `https://www.google.com/maps/dir/?api=1&origin=${userLat},${userLng}&destination=${stop.lat},${stop.lng}&travelmode=walking`,
    appleMapsUrl: `https://maps.apple.com/?saddr=${userLat},${userLng}&daddr=${stop.lat},${stop.lng}&dirflg=w`,
  };
}

export function getApproachingRingStatus(
  shuttle: LiveShuttle | null,
  stop: ShuttleStop,
  staleThresholdSeconds = 180,
  nowMs = Date.now()
) {
  if (!shuttle) {
    return {
      status: "idle" as const,
      label: "Sonraki sefer",
      meters: null,
      etaMinutes: null,
      ringRadiusMeters: 60,
      isStale: false,
    };
  }

  const ageSeconds = Math.max(0, Math.floor((nowMs - shuttle.ts) / 1000));
  const isStale = ageSeconds > staleThresholdSeconds;
  const meters = Math.round(distanceMeters(shuttle.lat, shuttle.lng, stop.lat, stop.lng));
  const speedKmh = shuttle.speed && shuttle.speed > 4 ? shuttle.speed : 24;
  const speedMps = (speedKmh * 1000) / 3600;
  const etaMinutes = Math.max(1, Math.round(meters / speedMps / 60));
  const ringRadiusMeters = Math.max(35, Math.min(350, meters));

  if (meters <= 35) {
    return {
      status: isStale ? ("stale" as const) : ("arrived" as const),
      label: isStale ? `Durakta (Son veri ${ageSeconds} sn önce)` : "Durakta",
      meters,
      etaMinutes: 0,
      ringRadiusMeters: 35,
      isStale,
    };
  }

  if (meters <= 400 || etaMinutes <= 2) {
    return {
      status: isStale ? ("stale" as const) : ("approaching" as const),
      label: isStale
        ? `Yaklaşıyor · ~${etaMinutes} dk (Son veri ${ageSeconds} sn önce)`
        : `Yaklaşıyor · ~${etaMinutes} dk (${meters} m)`,
      meters,
      etaMinutes,
      ringRadiusMeters,
      isStale,
    };
  }

  return {
    status: isStale ? ("stale" as const) : ("en_route" as const),
    label: isStale
      ? `~${etaMinutes} dk (Son veri ${ageSeconds} sn önce)`
      : `~${etaMinutes} dk (${meters} m)`,
    meters,
    etaMinutes,
    ringRadiusMeters,
    isStale,
  };
}
