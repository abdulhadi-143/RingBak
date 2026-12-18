# RingBak Design System — Editorial Transit (pack, 18 Dec 2026)

Supersedes the ink/paper one-signal system from earlier 18 Dec.

- Light: bg #F4F1EA, cards #FFFFFF, ink #0F1419, cobalt brand #0F4C81,
  transit-orange #FF5A1F strictly for live telemetry + approaching ring.
- Dark: bg #0B0E12, cards #131820, brand #2E7BC4, accent #FF6B35.
- Type: Space Grotesk (display/headings/numbers) + Inter (body/labels).
  Web loads both from Google Fonts; Flutter uses the family names with
  system fallback until font assets are bundled.
- Hero: oversized "RING 01" watermark behind direction title, pulsing
  live telemetry dot, bordered "11 DURAK" badge.
- Stops: hairline tabular rows (number, name, walking m, ETA/next),
  11 numbered cobalt pins (orange when selected), no connecting lines;
  dashed walking line only user -> tapped stop.
- Assets: icons/ (favicon.svg, apple-touch-icon, PWA icons),
  images/og-preview.png, markers/ (stop-pin, stop-pin-selected,
  bus-marker, user-dot). PNGs are placed locally; upload via GitHub web
  UI (connector corrupts binaries).
- Sheet: frosted glass, Durakta / Yaklaşıyor · ~X dk (Y m) / ~X dk (Y m);
  opposite direction shows "Karşı Yönde İlerliyor" + next scheduled Ring.
