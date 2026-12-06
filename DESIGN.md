---
name: AstroGaze
description: Plan every minute of the night. One visual system for the React web client and the Flutter mobile client.
colors:
  night-sky: "#0A0B10"
  night-sky-deep: "#0C0D13"
  surface: "#111219"
  surface-raised: "#15171F"
  surface-high: "#1A1D26"
  starlight: "#FFFFFF"
  starlight-pressed: "#E8E8E8"
  haze-strong: "#B6B6B6"
  haze: "#8A8A8A"
  haze-dim: "#6F6F74"
  hairline: "#2A2A2A"
  hairline-hover: "#4A4A4A"
  hairline-soft: "rgba(255, 255, 255, 0.09)"
  rim-glow: "#9FB4FF"
  rim-glow-soft: "rgba(159, 180, 255, 0.12)"
  rim-glow-line: "rgba(159, 180, 255, 0.52)"
  rim-deep: "#52668F"
  night-red: "#780A0A"
  field-red: "#FF6A5A"
  field-red-text: "rgba(255, 120, 100, 0.9)"
  status-good: "#34D399"
  status-caution: "#FBBF24"
  status-bad: "#F87171"
typography:
  display:
    fontFamily: "Inter Variable, Inter, system-ui, sans-serif"
    fontSize: "clamp(2.5rem, 6vw, 5rem)"
    fontWeight: 600
    lineHeight: 0.98
    letterSpacing: "-0.038em"
  headline:
    fontFamily: "Inter Variable, Inter, system-ui, sans-serif"
    fontSize: "clamp(2rem, 3.6vw, 3.35rem)"
    fontWeight: 600
    lineHeight: 1.04
    letterSpacing: "-0.03em"
  title:
    fontFamily: "Inter Variable, Inter, system-ui, sans-serif"
    fontSize: "17px"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "-0.01em"
  body:
    fontFamily: "Inter Variable, Inter, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.65
  body-lead:
    fontFamily: "Inter Variable, Inter, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.68
  button:
    fontFamily: "Inter Variable, Inter, system-ui, sans-serif"
    fontSize: "13px"
    fontWeight: 500
    letterSpacing: "0.005em"
  label:
    fontFamily: "ui-monospace, SFMono-Regular, SF Mono, Menlo, monospace"
    fontSize: "11px"
    fontWeight: 400
    letterSpacing: "0.18em"
rounded:
  chip: "999px"
  pill: "999px"
  input: "999px"
  textarea: "14px"
  nested: "12px"
  card: "16px"
  card-app: "18px"
spacing:
  hairline: "1px"
  xs: "4px"
  sm: "8px"
  md: "16px"
  card: "24px"
  section: "clamp(96px, 12vh, 140px)"
  gutter: "clamp(20px, 5vw, 80px)"
  content-max: "1200px"
components:
  button-primary:
    backgroundColor: "{colors.starlight}"
    textColor: "{colors.night-sky}"
    typography: "{typography.button}"
    rounded: "{rounded.pill}"
    height: "42px"
    padding: "0 22px"
  button-primary-hover:
    backgroundColor: "{colors.starlight-pressed}"
    textColor: "{colors.night-sky}"
  button-ghost:
    backgroundColor: "transparent"
    textColor: "{colors.starlight}"
    typography: "{typography.button}"
    rounded: "{rounded.pill}"
    height: "42px"
    padding: "0 22px"
  button-small:
    height: "34px"
    padding: "0 15px"
  button-large:
    height: "50px"
    padding: "0 28px"
  card:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.card-app}"
    padding: "{spacing.card}"
  input:
    backgroundColor: "rgba(255, 255, 255, 0.032)"
    textColor: "{colors.starlight}"
    rounded: "{rounded.input}"
    height: "48px"
    padding: "0 20px"
  chip:
    backgroundColor: "transparent"
    textColor: "{colors.haze}"
    rounded: "{rounded.chip}"
    padding: "4px 8px"
  instrument-label:
    textColor: "{colors.haze}"
    typography: "{typography.label}"
---

# Design System: AstroGaze

This file is the shared reference for both clients. The React app in `web/` is the visual source of truth. The Flutter app in `mobile/` follows it, translated to native controls. When a token changes here, it changes in `web/src/styles/global.css` (and `dashboard.css` for app surfaces) and in `mobile/lib/app/theme.dart` in the same change.

## Overview

**Creative North Star: "The Dark Adaptation"**

AstroGaze is used by people who are about to stand in a field at night, and by the same people at 2 a.m. once they are there. Every surface protects night vision. The palette is grayscale on a blue-black sky. Contrast comes from white type, not from color. The one chromatic note is a faint moon-blue rim glow (#9FB4FF) that outlines what matters. Deep red replaces it in night mode, because red light does not ruin dark adaptation.

The marketing surfaces (landing, auth) are cinematic: a real moon, a slow starfield, large tight headlines and generous darkness. The app surfaces (dashboard, plan builder, live session, the whole mobile app) are instruments. They have hairline borders, mono uppercase labels, calm data and one obvious primary action per view. Both share the same type, the same white pill button, the same 1px borders and the same restraint.

The UI recedes so the sky can lead. If something on screen is brighter or more colorful than the moon, it is wrong.

**Key Characteristics:**
- Blue-black sky (#0A0B10) everywhere, never pure #000 and never gray.
- White pill buttons for the primary action, outlined pills for the rest.
- Mono, uppercase, wide-tracked labels for data: metadata keys, units, steps.
- 1px hairline borders do the structural work; shadows only add soft depth.
- A faint blue rim glow on the featured element only.
- Night mode swaps the glow for deep red and removes blur and shadow.

## Colors

A grayscale night with a single moon-blue accent and a red night-vision mode.

### Primary
- **Starlight** (#FFFFFF): Primary text, headings, the primary pill button fill, icons that carry meaning. White is the brand's only loud color.
- **Moon Rim Glow** (#9FB4FF): The accent. Use it only as light: a 1px rim on the featured card, a focus ring (18% opacity), the wordmark's soft drop glow, a selected dot or chart line. Its tints (`rim-glow-soft` at 12%, `rim-glow-line` at 52%) are the only forms it should take on large areas.
- **Deep Rim** (#52668F): The darker partner of the glow for chart fills and inactive accent states where #9FB4FF would be too bright.

### Neutral
- **Night Sky** (#0A0B10): Page background on every surface and both platforms.
- **Night Sky Deep** (#0C0D13): Sidebar and other fixed chrome that sits one step behind content.
- **Surface / Raised / High** (#111219, #15171F, #1A1D26): Card, nested panel and hovered or selected panel fills, in that order. Each step is subtle; borders separate them, not brightness.
- **Haze Strong** (#B6B6B6): Secondary text that must stay readable, such as values and supporting lines inside cards.
- **Haze** (#8A8A8A): Body copy on marketing surfaces, captions, instrument labels, inactive navigation.
- **Haze Dim** (#6F6F74): Tertiary metadata and timestamps. Never body text.
- **Hairline** (#2A2A2A): Default 1px border on buttons, inputs and chips. **Hairline Hover** (#4A4A4A) on hover.
- **Hairline Soft** (rgba 255,255,255 at 9%): Card borders and dividers on app surfaces.

### Night mode
- **Night Red** (#780A0A): The background wash of the night section on the landing page.
- **Field Red** (#FF6A5A) with **Field Red Text** (rgba 255,120,100 at 90%): The accent and text color when the plan builder, live session or mobile app is in red night mode. In red mode every white and blue becomes a red tint; nothing stays white.

### Status
- **Good / Caution / Bad** (#34D399, #FBBF24, #F87171): Only for state that the observer must act on, such as weather verdicts, validation and errors. Show them as text or a thin border with a 10% tint fill, never as a solid block.

### Named Rules
**The Brighter Than The Moon Rule.** Nothing on screen may be brighter or more saturated than the moon. White type and the white primary button are the ceiling; the blue glow is always a tint or a line.

**The One Glow Rule.** One element per view carries the rim glow: the featured card, the focused field or the active step. Glow on everything is glow on nothing.

**The Red Means Night Rule.** Red is a mode, not an accent. Never use red for decoration or emphasis in the normal theme; use it only for night mode and for errors (as #F87171).

## Typography

**Display and body font:** Inter Variable (Inter, then the system sans-serif stack).
**Label font:** the platform monospace (ui-monospace, SF Mono, Menlo).

**Character:** One neutral, precise grotesk carries everything. Tight negative tracking on large headings gives them weight without boldness. Wide-tracked mono capitals act as instrument labels and keep the app feeling like equipment.

Flutter bundles Inter (weights 400, 500, 600 from the variable font) and uses `monospace` for labels. Manrope is retired.

### Hierarchy
- **Display** (600, clamp(2.5rem, 6vw, 5rem), line-height 0.98, -0.038em): The hero line only. A second line can step down to Haze for contrast ("The night is yours. / Plan every minute of it."). On mobile: 40-46px.
- **Headline** (600, clamp(2rem, 3.6vw, 3.35rem), 1.04, -0.03em): Section and page titles. On mobile: 30-34px.
- **Title** (600, 17px, 1.2, -0.01em): Card titles, list item titles, dialog titles. Dashboard page titles use 22px at -0.025em.
- **Body** (400, 14px, 1.65): App copy and supporting text, in Haze Strong inside cards and Haze on open backgrounds. Keep lines under 68ch.
- **Body Lead** (400, 15px, 1.68): The paragraph right under a display or headline.
- **Button** (500, 13px, +0.005em): Every button. Small buttons use 12.5px, large ones 14px.
- **Label** (mono 400, 10.5-11px, +0.18em, uppercase): Metadata keys, units, column headers, step numbers ("01") where the sequence matters.

### Named Rules
**The Instrument Label Rule.** Mono uppercase labels name data, never decorate headings. Use them for metadata keys, units, column headers and step markers. A heading stands on its own; do not stack a category label above it. Existing web eyebrows above headings are legacy and are removed when a surface is next touched.

**The Two Weights Rule.** Use 400 and 600, plus 500 for buttons. Never bold body text, never use 700 or heavier.

## Layout

Web pages use a 1200px content column with a fluid gutter (clamp(20px, 5vw, 80px)). Landing sections are full-height (100svh) and overlap by 10vh so the moon can travel between them. App surfaces use a 256px sidebar plus a 12-column card grid with 16-24px gaps.

The mobile app is single-column with a 20-22px edge gutter, content capped at 760px on tablets, a bottom navigation bar and 96px of bottom padding so the last card clears the bar. Section rhythm on mobile is 28px between groups, 10-12px between cards in a group.

Spacing steps are 4, 8, 12, 16 and 24px inside components. Cards pad 24px on web and 18-20px on mobile. Density is calm: one primary action per view, and secondary actions as ghost pills or text links.

## Elevation & Depth

Depth is mostly tonal: a darker sky, slightly lighter surfaces and 1px borders. Shadows are long, soft and dark, and they only push a card off the starfield. They never glow white. The featured card may add a blue-tinted shadow on hover. Blur (16px backdrop) appears only on floating panels over the scene. Night mode removes all shadows and blur.

### Shadow Vocabulary
- **Card rest** (`0 18px 44px -28px rgba(0, 0, 0, 0.9)`): Every app card on web. Flutter cards stay flat and rely on the border.
- **Panel float** (`0 20px 60px -30px rgba(0, 0, 0, 0.8)`): Floating plan-builder panels over the map or scene.
- **Featured hover** (`0 30px 60px -34px rgba(159, 180, 255, 0.4)`): The single featured card when hovered, with a lift of 3px.

### Named Rules
**The Border Before Shadow Rule.** A surface is defined by its 1px border first. If removing the shadow makes the card disappear, the border or the fill is wrong.

## Shapes

Two shapes do almost everything. Interactive controls are full pills (999px): buttons, single-line inputs and selects, chips, segmented controls, nav indicators. Containers are softly rounded rectangles: 16px for marketing cards, 18px for app cards, 14px for multi-line text areas, 12px for nested panels. Borders are always 1px. Avatars and icon buttons are circles. There are no sharp corners and no radii above 20px.

## Components

### Buttons
Quiet until pressed; the white pill is the only loud thing on the page.
- **Shape:** Full pill (999px), 1px border.
- **Primary:** White fill, Night Sky text, 13px weight 500, 42px tall, 22px side padding. Hover goes to #E8E8E8 and lifts 1px.
- **Ghost:** Transparent fill, Hairline border, white text. Hover brightens the border to #4A4A4A and adds a 4% white fill.
- **Sizes:** Small 34px (12.5px text), default 42px, large 50px (14px text). Mobile primary actions use 48px for touch.
- **Text link:** Haze 13.5px with a trailing arrow that slides 3px right on hover, going to white.
- **Focus:** a 2px rim-glow outline at 18% opacity offset by 2px.

### Chips
- **Style:** Transparent, 1px Hairline border, pill, 10.5px weight 500 in Haze, 4px by 8px.
- **State:** Success chips switch to a green border at 28% and #6EE7B7 text. Selected filter chips take a white border and white text, never a fill.

### Cards / Containers
- **Corner Style:** 18px (app), 16px (marketing), 12px (nested).
- **Background:** Surface (#111219) with a faint top highlight (2% white fading out by 30%).
- **Border:** 1px Hairline Soft. The featured card uses the rim-glow line at 52% and a soft radial blue wash in its corner.
- **Internal Padding:** 24px web, 18-20px mobile.

### Inputs / Fields
- **Style:** 3.2% white fill, 1px Hairline border, full pill (999px) like the buttons beside it, 48px tall, 20px side padding, floating label in Haze.
- **Text areas:** Multi-line fields keep 14px corners, because a pill breaks once text wraps.
- **Focus:** Border goes to the rim glow and a 3px rim-glow ring at 18%.
- **Error:** Border and helper text in #FF7A7A with a 14% ring. **Disabled:** 40% opacity.

### Navigation
- **Web landing:** A fixed 72px bar fading from the sky to transparent, wordmark left, links center in Haze 13px turning white when active, sign-in ghost and sign-up primary pills on the right.
- **Web app:** 256px sidebar on Night Sky Deep with the brand lockup on top, quiet group labels and rows that light to Surface High with white text when active.
- **Mobile:** Bottom bar on Night Sky with a top hairline, five destinations, 22px outline icons, 10.5px labels. The active item gets a white icon and label inside a Surface High pill indicator; inactive items are Haze.

### Instrument label
A mono uppercase label in Haze, 11px at +0.18em, naming a value: "SUNSET", "SEEING", "02 / 06". It sits beside or above the value it names, never above a heading.

### Brand mark
The AstroGaze mark is an eye whose iris is a four-point star, with two small sparkles above it. It is drawn as a single-weight line with rounded caps. The full lockup puts the mark left of the uppercase geometric ASTROGAZE wordmark. Files live in `web/public/brand/` and are mirrored in `mobile/assets/brand/`.
- **Full lockup** (mark plus wordmark): navbar, sidebar, auth and splash screens. Minimum 96px wide.
- **Mark** (eye and star, no sparkles below 24px): app icon, favicon, compact headers, loading states.
- **Color:** White on Night Sky only, with the optional rim-glow drop shadow (6px blur, 55%). Never recolor, outline, gradient-fill or place it on a photo without a dark scrim.
- **Clear space:** the height of the star iris on every side.

## Do's and Don'ts

### Do:
- **Do** keep every background on Night Sky (#0A0B10) and every surface within the three surface steps.
- **Do** make the white pill the single primary action per view, with everything else as a ghost pill or text link.
- **Do** use mono uppercase labels for data keys and units, and let headings stand alone.
- **Do** carry state with 1px borders and text color before fills.
- **Do** give red night mode the same layout with every color swapped to red tints and all shadows and blur removed.
- **Do** respect reduced motion: reveals become instant, and the moon and starfield hold still.
- **Do** keep all text as real text, never baked into images or the 3D canvas.

### Don't:
- **Don't** use emoji, stock photography, neon colors or multi-color gradients.
- **Don't** use pure black (#000000) or a mid-gray background.
- **Don't** fill large areas with #9FB4FF or use it for body text.
- **Don't** use red anywhere outside night mode, except error text and borders.
- **Don't** use font weights above 600 or fonts other than Inter and the system monospace.
- **Don't** square off controls: buttons and chips are always pills, cards always rounded.
- **Don't** use the old star-plus-text wordmark, or any version of the logo other than the files in `brand/`.
