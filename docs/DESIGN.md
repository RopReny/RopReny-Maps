---
name: Alpine Utility
colors:
  surface: '#f8f9fb'
  surface-dim: '#d8dadc'
  surface-bright: '#f8f9fb'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f4f6'
  surface-container: '#eceef0'
  surface-container-high: '#e6e8ea'
  surface-container-highest: '#e0e3e5'
  on-surface: '#191c1e'
  on-surface-variant: '#43474e'
  inverse-surface: '#2d3133'
  inverse-on-surface: '#eff1f3'
  outline: '#74777f'
  outline-variant: '#c4c6cf'
  surface-tint: '#455f87'
  primary: '#022448'
  on-primary: '#ffffff'
  primary-container: '#1e3a5f'
  on-primary-container: '#8aa4cf'
  inverse-primary: '#adc8f5'
  secondary: '#964900'
  on-secondary: '#ffffff'
  secondary-container: '#fc820c'
  on-secondary-container: '#5e2c00'
  tertiary: '#002b06'
  on-tertiary: '#ffffff'
  tertiary-container: '#00440d'
  on-tertiary-container: '#65b563'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#d5e3ff'
  primary-fixed-dim: '#adc8f5'
  on-primary-fixed: '#001c3b'
  on-primary-fixed-variant: '#2d486d'
  secondary-fixed: '#ffdcc6'
  secondary-fixed-dim: '#ffb786'
  on-secondary-fixed: '#311300'
  on-secondary-fixed-variant: '#723600'
  tertiary-fixed: '#a3f69c'
  tertiary-fixed-dim: '#88d982'
  on-tertiary-fixed: '#002204'
  on-tertiary-fixed-variant: '#005312'
  background: '#f8f9fb'
  on-background: '#191c1e'
  surface-variant: '#e0e3e5'
typography:
  display-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 44px
    fontWeight: '800'
    lineHeight: 52px
    letterSpacing: -0.03em
  display-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 34px
    fontWeight: '800'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 30px
    fontWeight: '700'
    lineHeight: 38px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.015em
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
    letterSpacing: -0.01em
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
    letterSpacing: -0.011em
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
    letterSpacing: -0.006em
  telemetry-lg:
    fontFamily: Inter
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.02em
  telemetry-md:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '700'
    lineHeight: 24px
    letterSpacing: -0.01em
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.04em
  label-sm:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '600'
    lineHeight: 14px
    letterSpacing: 0.05em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-tablet: 1.5rem
  gutter-desktop: 2rem
  margin: 1rem
  margin-tablet: 2rem
  margin-desktop: 3rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2.5rem
---

## Brand & Style
The design system establishes a utilitarian, alpine-ready outdoor navigation interface tailored for mountain expeditions, multi-day trekking, and high-altitude trail tracking. The brand personality balances uncompromising structural clarity with outdoor resilience: authoritative, crisp, and high-visibility. 

Drawing from modern technical minimalism and alpine topographic charting, the visual identity focuses on immediate readability under intense direct sunlight. Visual noise is stripped down in favor of generous touch targets (minimum 56px for tactile glove operation), decisive information hierarchy, and unmistakable functional signaling. Emotional responses should center on unwavering security, navigational competence, and total situational awareness in backcountry environments.

## Colors
The color architecture relies on high-contrast delineation against an immaculate, sunlight-optimized white base canvas (`#FFFFFF`).

- **Base & Canvas**: Primary app surfaces utilize pure white (`#FFFFFF`). Structural cards, segmented panels, and control bases employ light neutral gray (`#F4F6F8`), bound by hairline slate borders (`#E3E7EC`).
- **Primary Navy (`#1E3A5F`)**: Anchors primary interface commitments—key action buttons, structural headings, selected states, and primary route lines on vector maps.
- **Safety Orange (`#F57C00`)**: Restricted exclusively to telemetry highlights, record tracking triggers, current navigation target pins, elevation cursor coordinates, and cautionary hazard warnings.
- **Alert Red (`#D32F2F`)**: Reserved strictly for critical SOS triggers, off-trail deviations, low battery critical thresholds, and emergency callouts.
- **Forest Status Green (`#2E7D32`)**: Confined to low-prominence status micro-pills—e.g., GPS lock verified, offline map pack downloaded, and passed checkpoints.
- **Telemetry Gray (`#64748B`)**: Secondary tabular metadata, units of measurement, and walked trails.

## Typography
The system adopts a dual-font structure: **Plus Jakarta Sans** delivers confident, geometric wayfinding headers, while **Inter** executes resilient, highly legible body copy and telemetry.

All numeric metric outputs (speed, altitude, pacing, coordinates, and battery percentages) must strictly enforce OpenType tabular figures (`font-variant-numeric: tabular-nums;`) to eliminate horizontal jitter during live telemetry updates. 

Label typography applies uppercase transformation with slight positive letter spacing (`0.04em` to `0.05em`) to ensure clear demarcation of unit tags (M, KM/H, DDM, MSL) against prominent numeric readings.

## Layout & Spacing
The layout adheres to a fluid grid optimized for rapid handheld interaction in varying environmental conditions:

- **Mobile (<768px)**: 4-column layout with 16px (`1rem`) outer margins and 16px gutters. Tactical bottom drawer overlays take precedence, ensuring critical actions remain within primary thumb-sweep reach.
- **Tablet (768px–1024px)**: 8-column layout with 32px (`2rem`) margins and 24px (`1.5rem`) gutters, splitting elevation profiles and map panes into cohesive split-views.
- **Desktop / Field Station (>1024px)**: 12-column layout with 48px (`3rem`) margins, anchored to a maximum content width of 1440px.

All core touch interactions observe a minimum footprint of 56px × 56px to ensure fault-tolerant actuation while wearing cold-weather or mountaineering gloves. Non-actionable vertical rhythm operates on a rigid 8pt baseline scale.

## Elevation & Depth
Depth is established through soft surface layering paired with crisp boundary lines rather than heavy drop shadows:

- **Surface Demarcation**: Flat background `#FFFFFF` houses structural containers tinted in `#F4F6F8`. Floating controls use clean `#FFFFFF` with precise, hairline borders (`1px solid #E3E7EC`).
- **Ambient Shadows**: Shadows are strictly subdued and diffused, preventing dirty display banding under bright daylight conditions. Floating navigation widgets and bottom sheets employ `box-shadow: 0 4px 20px -2px rgba(30, 58, 95, 0.08)`.
- **Topographic Overlays**: Cartographic elements layer clean elevation contour paths with light slate strokes (`#DDE2E8`), backed by soft hillshade vectors that do not obstruct telemetry overlays.

## Shapes
The shape language combines rugged structural ergonomics with technical geometry:

- **Cards & Data Modules**: Base corner radius is calibrated at `1rem` (16px), delivering a comfortable, contained look that softens telemetry-dense interfaces.
- **Buttons & Control Pills**: Navigation actions, filter tabs, and track controls adopt continuous curved geometry (`rounded-lg` at 16px or full pill `rounded-full` for micro status chips).
- **Sheet Drawers**: Slide-up metric cards use an asymmetric radius scheme: `16px 16px 0 0` on mobile, snapping cleanly to the display base.

## Components

### Buttons
- **Primary Action (Navigation/Confirm)**: Navy `#1E3A5F` background, `#FFFFFF` text, 16px rounded corners, minimum height 56px. Hover/active states darken to `#152A45`.
- **Tracking Record Button**: High-visibility Safety Orange `#F57C00`, 56px minimum circular or full-width button, featuring an inner crisp white ring during active recording.
- **Emergency SOS**: Vibrant Alert Red `#D32F2F` with white typography, requiring a long-press (3-second duration hold) interaction pattern with a radial perimeter progress gauge.
- **Secondary / Map Controls**: `#FFFFFF` background with 1px `#E3E7EC` border, `#1E3A5F` icons, and 56px square dimensions for glove accessibility.

### Cards & Telemetry Blocks
- Enclosed in `#F4F6F8` background with a crisp `1px solid #E3E7EC` border and 16px border-radius.
- Telemetry grids cluster key metrics into 2-column or 3-column splits: small uppercase label on top (`11px`, `#64748B`), bold numeric value below (`28px`, tabular figures, `#1E3A5F`), with unit tags adjacent.

### Chips & Status Tags
- **Offline Ready**: Soft green background (`rgba(46, 125, 50, 0.1)`), text `#2E7D32`, 8px padding horizontal, circular 6px solid green indicator dot.
- **Active Waypoint / Target**: Safety orange outline, white fill, `#F57C00` bold text.
- **GPS Satellite Status**: `#FFFFFF` container, `#E3E7EC` border, icon-driven satellite lock indicator using `#2E7D32` for full lock, `#F57C00` for degraded accuracy.

### Cartographic & Trail System
- **Completed Walked Path**: Dashed neutral line (`#64748B`, stroke-dasharray 4 4, width 3px).
- **Planned / Base Trail**: Solid deep navy line (`#1E3A5F`, width 4px).
- **Active Segment**: Solid safety orange line (`#F57C00`, width 5px) with subtle ambient directional chevrons pointing toward target summit.

### Input Fields & Search Bars
- Background `#FFFFFF`, border `1.5px solid #E3E7EC`, padding `1rem`, height 56px, typography `16px Inter`. Focus states transition border to `#1E3A5F` with zero blur glow.