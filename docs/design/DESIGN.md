---
name: "NSE Equities Terminal"
description: "Clean, dense, dark-theme mobile trading interface for Indian equities (NSE) with tabular numerals and high-precision status hierarchy."
---

## Overview

**NSE Equities Terminal** is a clean, high-density, professional mobile trading interface built for active Indian retail investors and traders on the National Stock Exchange (NSE). Inspired by institutional order-entry terminals and Zerodha Kite, every pixel prioritizes legibility, speed of execution, and zero visual noise.

The aesthetic is **Dark Technical Minimalism**: deep slate-obsidian backgrounds (`#0E1116`), crisp hairline dividers (`#232A33`), high-contrast off-white typography (`#E6EDF3`), and disciplined semantic color reserved strictly for market direction (gain green `#26A269`, loss red `#E5484D`) and primary interactive focus (accent blue `#3D8BFD`). There are no decorative illustrations, gradients, or playful flourishes.

## Colors

The palette is strictly dark-mode, engineered to prevent halation and maximize glanceability during live market hours. Semantic colors never appear without a paired `+`/`-` sign and directional arrow (`▲`/`▼`) so market direction is never communicated by color alone.

- **Background (`background`):** `#0E1116` — primary canvas for all screens.
- **Surface (`surface`):** `#161B22` — cards, bottom sheets, summary containers, and bottom navigation bar.
- **Divider (`divider`):** `#232A33` — 1px structural hairlines separating dense list rows and sections.
- **Primary Text (`on-surface` / `on-background`):** `#E6EDF3` — symbols, LTP figures, headings, and primary values.
- **Secondary Text (`text-secondary`):** `#8B949E` — exchange tags, captions, timestamps, and inactive labels.
- **Gain (`gain`):** `#26A269` — positive price changes, P&L gains, and Buy action states.
- **Loss (`loss`):** `#E5484D` — negative price changes, P&L losses, Sell action states, and inline validation errors.
- **Accent (`primary`):** `#3D8BFD` — active navigation indicators, primary CTAs, and focus rings.

```yaml
colors:
  background: "#0E1116"
  on-background: "#E6EDF3"
  surface: "#161B22"
  on-surface: "#E6EDF3"
  surface-elevated: "#1C2128"
  on-surface-elevated: "#E6EDF3"
  divider: "#232A33"
  text-secondary: "#8B949E"
  primary: "#3D8BFD"
  on-primary: "#0E1116"
  gain: "#26A269"
  on-gain: "#0E1116"
  gain-container: "#122620"
  on-gain-container: "#34C782"
  loss: "#E5484D"
  on-loss: "#0E1116"
  loss-container: "#2B1418"
  on-loss-container: "#FF6B6F"
```

## Typography

**Inter** is used across all roles for its crisp x-height, neutral geometry, and native `tabular-nums` (`tnum`) support. Every price, quantity, percentage, P&L figure, and timestamp MUST use `tabular-nums` so columns of live ticks never jitter horizontally.

- **Screen Titles (`headline-md`):** 18px SemiBold, compact header height.
- **Section & Card Titles (`title-md`):** 16px SemiBold.
- **Body & Row Symbols / LTP (`body-md`):** 14px (Regular 400 for labels, SemiBold 600 for symbols and LTP).
- **Captions & Change Metrics (`label-sm`):** 12px Medium for change/percentage rows, exchange tags, and bottom nav labels.

```yaml
typography:
  headline-lg:
    fontFamily: "Inter"
    fontSize: 22px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "Inter"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: -0.2px
  title-md:
    fontFamily: "Inter"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: -0.1px
  body-md:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-md-strong:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  label-md:
    fontFamily: "Inter"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.1px
```

## Layout & Spacing

Designed exclusively for a **390×844 mobile viewport** with one-handed ergonomics. Every interactive control (list rows, chips, segmented toggles, quantity steppers, bottom nav tabs, primary buttons) meets or exceeds a **48px minimum tap target**.

Content uses a single-column dense list architecture with `16px` horizontal page gutters and `1px` full-bleed or inset `#232A33` dividers between rows. Bottom navigation is fixed at the bottom (`64px` height) with generous bottom padding on scrollable lists so no row is obscured.

```yaml
spacing:
  xs: 4px
  sm: 8px
  md: 12px
  lg: 16px
  xl: 24px
  2xl: 32px
  tap-target: 48px
```

## Elevation & Depth

Elevation is flat and structural. Instead of drop shadows or glassmorphic blurs, hierarchy is communicated through tonal surface stepping (`#0E1116` canvas → `#161B22` surface cards/sheets → `#1C2128` elevated inputs/controls) and crisp `1px` `#232A33` hairline borders. Bottom sheets and sticky headers use solid `#161B22` or `#0E1116` backgrounds with a top/bottom `1px` `#232A33` border—never `backdrop-blur`.

## Shapes

Corners are crisp and functional, avoiding pill-heavy softness on primary data containers while keeping chips and segmented controls clearly delineated.

```yaml
rounded:
  none: 0px
  sm: 4px
  DEFAULT: 6px
  md: 8px
  lg: 12px
  full: 9999px
```

## Motion & Micro-interaction

Interactions are immediate and mechanical. Price tick flashes highlight a row briefly in `gain-container` or `loss-container` before fading back to `background`. Transitions never animate layout geometry (`width`, `height`, `top`, `left`).

```yaml
motion:
  tick-flash:
    duration: 180ms
    delay: 0ms
    timingFunction: ease-out
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  sheet-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

- **Tone:** Factual, concise, institutional. Zero marketing fluff, zero exclamation marks, zero emojis.
- **Currency & Numbering:** Always format Indian Rupees with the `₹` prefix and Indian lakh/crore comma grouping (`₹1,23,456.78`). Always show 2 decimal places for prices and P&L values.
- **Directional Indicators:** Every price change and P&L value MUST include both a `+` or `-` sign and an explicit arrow (`▲` or `▼`) alongside semantic color.
- **Action Labels:** Direct, unambiguous trading verbs (`Buy RELIANCE`, `Sell RELIANCE`, `Add stocks`, `Done`).
- **Empty & Error States:** Plain, direct statements with a single clear next action (`No stocks in this watchlist`, `Add stocks`; `Insufficient balance`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **List** → `@components/list.html` — `list-single`, `list-two-line`, `list-leading-icon`, `list-trailing-action`, `list-interactive`, `list-interactive-2`
