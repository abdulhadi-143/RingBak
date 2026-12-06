# RingBak Design System (Phase 1 Foundation)

## Colors (Mersin University Corporate Identity)
Per the official Mersin University Corporate Identity Guide (*Kurumsal Kimlik Kullanım Kılavuzu*):
- **Primary Navy (Akdeniz Laciverti):** `#182958` (Pantone 281 C, RGB `24, 39, 80`)
- **Accent Orange (Akdeniz Güneşi Turuncusu):** `#F47920` (Pantone 158 C, RGB `243, 110, 33`)
- **Success:** `#16A34A` (`AppTheme.successGreen`)
- **Warning:** `#F59E0B` (`AppTheme.warningAmber`)
- **Danger:** `#DC2626` (`AppTheme.dangerRed`)
- **Light Background:** `#FFFFFF` | **Light Surface:** `#F8FAFC` | **Light Border:** `#E2E8F0`
- **Dark Background:** `#0B0F14` | **Dark Surface:** `#131922` | **Dark Border:** `#1F2937`

## Typography (`Inter`, 6-step scale)
| Token | Size | Weight | Usage |
|---|---|---|---|
| `displaySmall` | 32 px | 700 | Screen hero titles |
| `headlineSmall` | 24 px | 700 | Section headers |
| `titleLarge` | 20 px | 600 | Card & app bar titles |
| `bodyLarge` | 16 px | 500 | Primary body & subtitles |
| `bodyMedium` | 14 px | 400 | Secondary descriptions |
| `labelSmall` | 12 px | 500 | Badges & metadata |

## Shape & Elevation
- **Card radius:** `20.0 px` with subtle 1 px border (`lightBorder` / `darkBorder`).
- **Primary buttons:** Minimum height `52 px`, `14 px` radius.
- **Accessibility:** Supports system text scaling up to 200% and `prefers-reduced-motion`.
