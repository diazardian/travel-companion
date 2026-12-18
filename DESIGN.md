# Nitikara — Visual & Interaction Design System

## Direction & Visual Identity
- **Reference DNA**: Airbnb warm editorial hospitality + SkyLane sleek flight clarity + crisp light/dark settings craft.
- **Anti-Slop Dials**: `ENERGY 2 (Balanced)` · `RHYTHM 2 (Consistent with intentional breaks)` · `MOTION 2 (Purposeful transitions & micro-interactions)`.
- **Brand Mark**: Custom geometric compass-pin mark in Coral Crimson (`#D91B42`), paired with cute tactile 3D clay/matte miniature travel assets (`assets/images/asset_3d_*.png`).

## Color Tokens (WCAG AA Verified)
### Light Mode
- Canvas: `#FFFFFF`
- Subtle Surface: `#F7F7F8`
- Elevated Surface: `#FFFFFF`
- Hairline Border: `#EBECEE`
- Strong Border: `#D4D7DD`
- Primary Ink / Action: `#111315` (18.6:1 on white)
- Brand Accent Coral: `#D91B42` (5.02:1 with white)
- Coral Soft Tint: `#FDF0F3`
- Warm Flight Accent: `#EA580C` (SkyLane-inspired flight highlight)
- Secondary Text: `#525866` (7.13:1 on white)
- Muted Text: `#656B77` (5.35:1 on white)
- Semantic Mint: `#0E7C5B` on `#ECF8F3`
- Semantic Warning/Amber: `#A84B08` on `#FEF3EA`
- Semantic Danger: `#C93333` on `#FDECEC`

### Dark Mode
- Canvas: `#0D0F12`
- Subtle Surface: `#16191F`
- Elevated Surface: `#1E222A`
- Hairline Border: `#2A2F3A`
- Strong Border: `#3C4352`
- Primary Text: `#F6F7F9`
- Secondary Text: `#A8B0BE`
- Muted Text: `#8A93A2`
- Brand Accent Coral: `#FF4D6D`
- Warm Flight Accent: `#FB923C`
- Semantic Mint: `#34D399` on `#102A22`

## Typography
- Primary Font: `Plus Jakarta Sans` (warm geometric clarity for hospitality & travel copy).
- Numerals: `FontFeature.tabularFigures()` on all prices, FX rates, flight times, distances, and PNR codes.
- Copy Hygiene: Natural human Indonesian and English. Zero em-dash (`—`) characters in UI copy.

## Craft Decisions (R-31 Reasons)
- **Why Light + Dark**: Travelers plan at home in daylight and check boarding passes, transit gates, and dark streets at night.
- **Why Cute 3D Matte Miniatures**: Echoes Airbnb's approachable category icons and makes planning/empty states friendly without generic flat clipart.
- **Why Hairline Borders over Heavy Shadows**: Keeps dense travel data (flights, transit steps, exchange tables) crisp and legible on mobile screens.
- **Why Confirmation Dialogs + Real Loading States**: Destructive or trip-altering actions (sign out, delete ticket/expense, clear chat, switch anchor) prevent accidental data loss; shimmers and inline spinners remove ambiguity during network calls.
