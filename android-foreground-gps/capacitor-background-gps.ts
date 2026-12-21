// Capacitor Background Geolocation + Persistent Foreground Notification Helper
// Install: npm install @capacitor-community/background-geolocation @capacitor/local-notifications
import { registerPlugin } from "@capacitor/core";
import type { BackgroundGeolocationPlugin } from "@capacitor-community/background-geolocation";

const BackgroundGeolocation = registerPlugin<BackgroundGeolocationPlugin>(
  "BackgroundGeolocation"
);

let watcherId: string | null = null;

export async function startNativeDriverBroadcast(
  onLocation: (lat: number, lng: number, speedKmh: number, heading: number) => void
) {
  watcherId = await BackgroundGeolocation.addWatcher(
    {
      backgroundTitle: "🟢 RingBak Canlı Yayın Aktif",
      backgroundMessage: "Konumunuz Çiftlikköy öğrencileriyle paylaşılıyor.",
      requestPermissions: true,
      stale: false,
      distanceFilter: 8,
    },
    (location, error) => {
      if (error || !location) return;
      const speedKmh = location.speed ? location.speed * 3.6 : 0;
      onLocation(
        location.latitude,
        location.longitude,
        speedKmh,
        location.bearing || 0
      );
    }
  );
}

export async function stopNativeDriverBroadcast() {
  if (watcherId) {
    await BackgroundGeolocation.removeWatcher({ id: watcherId });
    watcherId = null;
  }
}
