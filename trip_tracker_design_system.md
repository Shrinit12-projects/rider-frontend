---
name: "Midnight Rider"
description: "High-contrast dark charcoal and electric lime design system for Trip Tracker motorcycle group riding and offline mesh navigation."
---

## Overview

**Midnight Rider** is built for motorcycle riders who need instant legibility at a glance—whether prepping a convoy in a dim garage or checking rider spacing on a sunlit mountain pass. The aesthetic pairs deep, cool charcoal surfaces with high-visibility electric lime accents, crisp geometric typography, and generous touch targets suited for gloved or quick one-handed interaction.

The primary theme polarity is **dark mode**, anchored by deep slate-charcoal surfaces that prevent halation and preserve night vision, while supporting a clean light-mode counterpart for high-glare conditions.

## Colors

The palette pairs cool midnight charcoal surfaces with an **Electric Lime** primary action color for unmistakable hierarchy on buttons, active navigation, and live rider indicators.

- **Primary (Electric Lime):** Reserved for primary CTAs (`Login`, `Create Account`, `Start Ride`), active nav states, and key links. Dark text on lime guarantees crisp contrast.
- **Surfaces (Midnight Charcoal):** Cool slate-charcoal tiers (`surface` → `surface-container-low` → `surface-container` → `surface-container-high`) establish depth without heavy drop shadows.
- **Status:** Semantic green, amber, and coral-red carry live connection, mesh relay, and SOS alert states only.

```yaml
colors:
  success: "#34D399"
  on-success: "#052E16"
  warning: "#FBBF24"
  on-warning: "#451A03"
  orange: "#FF873D"
  on-orange: "#291200"
  info: "#55B8FF"
  on-info: "#001E30"
  light:
    primary: "#386B00"
    on-primary: "#FFFFFF"
    primary-container: "#84E02B"
    on-primary-container: "#1A3700"
    secondary: "#3D6914"
    on-secondary: "#FFFFFF"
    secondary-container: "#BAEF8A"
    on-secondary-container: "#1A3700"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#410002"
    background: "#F5F7FA"
    on-background: "#11161F"
    surface: "#F5F7FA"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#EDF1F6"
    surface-container: "#E4E9F0"
    surface-container-high: "#DCE2EC"
    surface-container-highest: "#D1D9E6"
    on-surface: "#11161F"
    on-surface-variant: "#475366"
    outline: "#6B788E"
    outline-variant: "#CBD3DF"
  dark:
    primary: "#8CE62C"
    on-primary: "#122900"
    primary-container: "#244700"
    on-primary-container: "#B9F874"
    secondary: "#A2D574"
    on-secondary: "#122900"
    secondary-container: "#263140"
    on-secondary-container: "#DCE4F0"
    error: "#FF6B6B"
    on-error: "#3B0004"
    error-container: "#5C1116"
    on-error-container: "#FFDAD6"
    background: "#0D1117"
    on-background: "#F0F4F8"
    surface: "#0D1117"
    surface-container-lowest: "#080B0F"
    surface-container-low: "#141920"
    surface-container: "#1B212B"
    surface-container-high: "#232B38"
    surface-container-highest: "#2D3646"
    on-surface: "#F0F4F8"
    on-surface-variant: "#9BA6B8"
    outline: "#68758A"
    outline-variant: "#2C3545"
```

## Typography

**Mulish** leads headlines with geometric clarity and strong weight contrast. **Instrument Sans** handles all form labels, inputs, and body copy for clean legibility on mobile screens. **Spline Sans Mono** is reserved for telemetry, coordinates, speeds, and invite codes with tabular numerals.

```yaml
typography:
  display-lg:
    fontFamily: "Mulish"
    fontSize: 40px
    fontWeight: 800
    lineHeight: 46px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Mulish"
    fontSize: 30px
    fontWeight: 800
    lineHeight: 36px
    letterSpacing: -0.4px
  headline-lg:
    fontFamily: "Mulish"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "Mulish"
    fontSize: 22px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: -0.2px
  title-lg:
    fontFamily: "Mulish"
    fontSize: 18px
    fontWeight: 700
    lineHeight: 24px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
  body-lg:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
  body-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 18px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.3px
  mono-md:
    fontFamily: "Spline Sans Mono"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
```

## Layout & Spacing

Mobile screens use a single-column **Fluid Grid** with `24px` horizontal page margins and an `8px` base spacing scale (`4px` half-step for tight icon-to-label pairing). Form fields and primary action buttons stack vertically with `16px` gaps so every touch target meets at least `48px` height.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 40px
  page-margin: 24px
```

## Elevation & Depth

Hierarchy relies on **tonal surface stepping** (`surface` → `surface-container-low` → `surface-container`) paired with subtle `1px` `outline-variant` borders on interactive inputs and secondary buttons. Avoid heavy drop shadows on dark surfaces.

## Shapes

Rounded pill and soft-rectangular geometry keeps the interface approachable yet rugged. Primary CTA buttons and social auth pills use `full` (`9999px`) pill corners; text inputs and feature cards use `lg` (`16px`) corners.

```yaml
rounded:
  sm: 6px
  DEFAULT: 12px
  md: 14px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Interactions are crisp and mechanical, responding within `100ms` on button presses and input focus transitions. No decorative looping animations.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Direct, encouraging, and rider-focused—never corporate or verbose.
- **Capitalisation:** Title Case for screen titles and primary button labels (`Welcome Back`, `Create Account`); sentence case for subtitles and helper text.
- **Action Labels:** Use clear outcome verbs (`Login`, `Create Account`, `Start Ride`, `Join Party`).
- **Terminology:** Use *Rider*, *Party*, *Convoy*, and *Trip* consistently across all screens.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
