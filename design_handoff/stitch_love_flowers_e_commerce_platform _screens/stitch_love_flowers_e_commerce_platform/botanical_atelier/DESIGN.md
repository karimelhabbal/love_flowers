---
name: Botanical Atelier
colors:
  surface: '#fbf9f4'
  surface-dim: '#dbdad5'
  surface-bright: '#fbf9f4'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f5f3ee'
  surface-container: '#f0eee9'
  surface-container-high: '#eae8e3'
  surface-container-highest: '#e4e2dd'
  on-surface: '#1b1c19'
  on-surface-variant: '#424843'
  inverse-surface: '#30312e'
  inverse-on-surface: '#f2f1ec'
  outline: '#737973'
  outline-variant: '#c2c8c1'
  surface-tint: '#4d6455'
  primary: '#1f3427'
  on-primary: '#ffffff'
  primary-container: '#354b3d'
  on-primary-container: '#a2baa8'
  inverse-primary: '#b4cdba'
  secondary: '#4e6354'
  on-secondary: '#ffffff'
  secondary-container: '#d1e9d5'
  on-secondary-container: '#546959'
  tertiary: '#3f2b29'
  on-tertiary: '#ffffff'
  tertiary-container: '#57413f'
  on-tertiary-container: '#ccaeab'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#cfe9d6'
  primary-fixed-dim: '#b4cdba'
  on-primary-fixed: '#0a2014'
  on-primary-fixed-variant: '#364c3e'
  secondary-fixed: '#d1e9d5'
  secondary-fixed-dim: '#b5ccb9'
  on-secondary-fixed: '#0c1f13'
  on-secondary-fixed-variant: '#374b3d'
  tertiary-fixed: '#fcdbd8'
  tertiary-fixed-dim: '#dfbfbc'
  on-tertiary-fixed: '#281716'
  on-tertiary-fixed-variant: '#58413f'
  background: '#fbf9f4'
  on-background: '#1b1c19'
  surface-variant: '#e4e2dd'
typography:
  display:
    fontFamily: Plus Jakarta Sans
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 34px
    letterSpacing: -0.01em
  headline-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 26px
  title-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 24px
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 26px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 22px
  label-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.01em
  caption:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 15px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1.25rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2.25rem
---

## Brand & Style

The brand identity embodies a bespoke luxury floral atelier: quiet, organic, and poetic. It rejects synthetic e-commerce tropes, hurried flash-sales, and garish neon pinks in favor of mindful curation, artisanal craftsmanship, and the natural elegance of fresh flora. 

The target audience consists of discerning gift-givers, interior aesthetes, and floral connoisseurs across the Middle East who value thoughtful presentation, tactile luxury, and effortless gifting. The emotional response is one of calm delight, sensorial warmth, and reassurance—evoking the atmosphere of entering an air-conditioned boutique filled with fresh-cut stems, linen ribbons, and damp terracotta.

The design movement combines **Minimalist Warmth** and **Tactile Organic Modernism**:
- Generous, airy composition with warm alabaster breathing room.
- Deliberate botanical color blocking anchored by rich forest foliage and powdered blush petals.
- Meticulous RTL-first balance where Arabic typography commands center stage with poise and clarity.
- Micro-interactions that mirror physical floristry: soft tactile presses, gentle blooms, and ribbon-like edge treatments.

## Colors

The palette draws directly from living stems, dried petals, and unbleached papyrus:

- **Primary (`#354B3D` - Forest Shade):** The anchor tone for high-emphasis typography, primary pill buttons, key brand marks, and prominent navigation items.
- **Secondary (`#718776` - Sage Foliage):** Used for interactive chips, secondary controls, category badges, subtle state fills, and botanical highlights.
- **Accent / Tertiary (`#E8C8C5` - Soft Blush):** Reserved for celebration tags, ribbon indicators, romantic gifting highlights, and warm micro-accents.
- **Canvas / Background (`#FAF8F3` - Warm Cream):** The underlying foundational hue that prevents cold optical glare and sets an artisanal tone.
- **Surface (`#FFFFFF` - Pure Lily White):** Applied to product cards, modal sheets, and structured containers to float softly over the warm canvas.
- **Text & Neutral Scale:**
  - Charcoal Body (`#292D29`): High legibility, organic charcoal rather than harsh pitch black.
  - Muted Mist (`#858780`): Secondary descriptions, timestamps, item specs, and inactive icons.
  - Border & Linework (`#EAE6DF`): Gentle botanical divider lines that outline cards without sharp demarcation.
- **Functional Semantics:**
  - Success: `#4B7A58` (Fresh Stem)
  - Warning: `#D9822B` (Amber Blossom)
  - Critical / Sold Out: `#B84236` (Dried Rust)

## Typography

The typography strategy harmonizes modern geometric friendliness with high-clarity Arabic text composition.

### Font Pairing Strategy
- **Arabic Script Default:** `Readex Pro` or `IBM Plex Sans Arabic` serve as the primary rendering engine in the application interface, set natively with RTL direction. Line heights for Arabic strings are budgeted with +2px to +4px baseline allowances compared to Western typography to accommodate ascending and descending diacritics without clipping.
- **Latin & Numerals:** `Plus Jakarta Sans` handles Latin names, secondary codes, and paired typographic locks.
- **Price & Numerals:** Display prices in standard localized notation (e.g., `١,٤٥٠ ج.م` or `1,450 ج.م`), retaining tabular numeric alignment within checkout tables and listing cards.

### Typographic Hierarchy Rules
- Product collection headers use `headline-lg` with tight tracking.
- Product card titles rely on `title-md` to maintain balanced card heights when Arabic titles extend to two lines.
- Product descriptions and care guides use `body-md` with relaxed line spacing (`22px`) to enhance readability.
- Status, tags, and delivery slots utilize `label-md` inside pill-shaped bounding boxes.

## Layout & Spacing

The layout is built for a thumb-driven, native mobile retail experience using an RTL fluid grid system:

- **Mobile Viewport Grid:** 4-column fluid layout with an edge margin of `1.25rem` (20px) and a gutter of `1rem` (16px). Product listings adapt cleanly to a 2-column card grid or full-width editorial feature cards.
- **RTL Geometry (`dir="rtl"`):**
  - Content flows from right to left.
  - Back buttons, navigation flows, breadcrumbs, and swipeable product carousels reverse directionality naturally.
  - Trailing icons in LTR (such as forward chevrons) mirror to point leftwards.
- **Vertical Rhythm:** 
  - Standard spacing increments operate on an 8px base grid (`space-xs`: 4px, `space-sm`: 8px, `space-md`: 16px, `space-lg`: 24px, `space-xl`: 36px).
  - Editorial spacing between distinct showcase blocks (e.g., "Seasonal Blooms" into "Curated Vases") demands `space-xl` to maintain an unhurried, boutique atmosphere.
- **Bottom Navigation & Safe Areas:** 
  - A fixed bottom action area (56px-72px height + `env(safe-area-inset-bottom)`) houses primary conversion triggers (e.g., "Add to Cart", "Instant Gifting").

## Elevation & Depth

Visual hierarchy is communicated through soft, tinted ambient shadows and light tonal surfaces rather than stark, heavy drop-shadows:

- **The Botanical Glow (Base Elevation):**
  Shadows are infused with the deep primary forest pigment: `box-shadow: 0 4px 20px -2px rgba(53, 75, 61, 0.06)`. This produces a soft, organic lift that mimics diffuse natural daylight in a sunlit greenhouse.
- **Floating Bottom Sheets & Sticky Bars (High Elevation):**
  Modals and bottom order bars use `box-shadow: 0 -8px 30px 0 rgba(53, 75, 61, 0.08)` coupled with an ultra-thin hairline border (`#EAE6DF`, 0.5px) to separate the element distinctly from the scrollable canvas.
- **Layered Surfaces:**
  - Base canvas: Warm Cream (`#FAF8F3`).
  - Active card surface: Pure White (`#FFFFFF`) with a 1px border of `#EAE6DF`.
  - Recessed interactive wells (e.g., delivery date pickers, quantity controls): Subtle tint of Sage Pale (`#F2F5F3`).

## Shapes

The shape system balances organic curves with structural discipline:

- **Containers & Product Cards:** Styled with `rounded-lg` (16px) up to `rounded-xl` (24px) for prominent featured arrangements, emulating rounded porcelain vases and smooth river stones.
- **Form Controls & Inputs:** Standardized at `rounded` (12px) to ensure structured input zones for recipient addresses and gift message notes.
- **Pills & Interactive Badges:** Buttons, category chips, and filter tags utilize full pill radiuses (`rounded-full` / 9999px) to convey softness and encourage fingertip interaction.
- **Image Frames:** Floral photography features soft top radii (16px to 20px) matching their parent card borders, avoiding harsh unrounded crops.

## Components

### Buttons & Interactive Controls
- **Primary Action Button:** Full-width pill (`9999px`), background `#354B3D`, label in `#FFFFFF` (`label-lg`). Minimum height 52px for comfortable thumb touch targets.
- **Secondary Action Button:** Bordered pill with a 1.5px stroke of `#718776`, background transparent or `#FAF8F3`, label in `#354B3D`.
- **Ghost / Tertiary Button:** Text button with `#718776` label and soft `#E8C8C5` active ripple or hover state.

### Botanical Chips & Filter Tags
- **Default State:** Height 36px, `rounded-full`, background `#FFFFFF`, border 1px solid `#EAE6DF`, text `#292D29` (`label-md`).
- **Selected State:** Background `#354B3D`, border 1px solid `#354B3D`, text `#FFFFFF`. Optional leading leaf or petal glyph.

### Cards (Product & Arrangement Showcase)
- **Structure:** Vertical card on `#FFFFFF` surface, corner radius 20px, organic glow shadow, subtle 1px border in `#EAE6DF`.
- **Top Zone:** High-aspect photo (4:5 ratio) with rounded top corners (18px), featuring a floating wishlist heart button (blush-tinted circle) anchored to the top-left in RTL mode.
- **Bottom Zone:** Arabic arrangement title (`title-md`), flower species list (`caption`, `#858780`), and price lockup (`1,450 ج.م` in bold `#354B3D`).

### Quantity Counters
- Circular pill capsule (`#F2F5F3` or `#FFFFFF` with `#EAE6DF` outline).
- Minus and plus steppers: 36px circular target zones with `#354B3D` iconography.
- Center counter: Bold tabular number in `#292D29`.

### Form Fields & Gift Message Composer
- **Input Fields:** Height 50px, border-radius 12px, background `#FFFFFF`, border 1px solid `#EAE6DF`. Focused border transitions smoothly to `#718776`.
- **Gift Card Message Textarea:** Background `#FAF8F3`, 12px radius, embossed with a subtle botanical watermark icon; provides counter for character length (e.g., max 250 characters).

### Bottom Sticky Action Bar
- Docked to screen bottom with blur backdrop (`backdrop-filter: blur(12px); background: rgba(255, 255, 255, 0.92)`).
- Contains real-time price summary aligned right (RTL start) and primary "Add to Bouquet" / "Complete Gift" CTA button aligned left (RTL end).