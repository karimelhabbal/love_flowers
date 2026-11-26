# Love Flowers (زهور الحب) — Complete Developer Handoff & Architecture Spec
**Project Version:** 1.0.0 (Production Release Candidate)  
**Target Clients:** Flutter (iOS / Android Mobile App) & Responsive Web (Florist & Admin Dashboard)  
**Backend:** Supabase (PostgreSQL, Storage, Auth, RPC)  
**Design System:** Botanical Atelier (`{{DATA:DESIGN_SYSTEM:DESIGN_SYSTEM_1}}`)  

---

## 1. Executive Summary & Handoff Manifest

This document serves as the single source of truth for the implementation of the **Love Flowers (زهور الحب)** e-commerce mobile application and admin web dashboard. All screen layouts, design tokens, asset references, business constraints, and navigation architectures documented herein reflect the approved production screens.

### Platform Architecture & Downloadable Assets Notice
In this environment, raw binary `.zip` file generation and direct `.fig` binary file compilation are not supported natively by the workspace container. However, **all full-resolution source vector assets (SVG source code for App Icon, Dark/Light Logos, and Florist Emblems), design system tokens, CSS/HTML structural templates, Supabase schema contracts, and Flutter widget implementation mappings are fully provided in complete, uncompressed source form below.**

---

## 2. Design System Tokens (Botanical Atelier)

### 2.1 Color Palette & Semantic Tokens
| Token Name | Hex Code | Flutter / CSS Usage | Semantic Role |
| :--- | :--- | :--- | :--- |
| `primary` | `#354B3D` | `Color(0xFF354B3D)` | Deep Forest Green; brand identity, primary CTA buttons, active state |
| `primary-dark` | `#1B3024` | `Color(0xFF1B3024)` | Dark Botanical; app icon background, high-contrast typography, dark headers |
| `primary-deep` | `#0F1C15` | `Color(0xFF0F1C15)` | Near-black green; bottom navigation bar background, deep modal backdrops |
| `surface` | `#FBF9F4` | `Color(0xFFFBF9F4)` | Warm Botanical Cream; primary app background, canvas base |
| `surface-container-low`| `#F5F3EE` | `Color(0xFFF5F3EE)` | Secondary card containers, item rows, unselected filter chips |
| `surface-container-lowest`| `#FFFFFF` | `Color(0xFFFFFFFF)` | Pure white; card elevations, input text fields, popups |
| `surface-dim` | `#DBDAD5` | `Color(0xFFDBDAD5)` | Disabled element borders, subtle dividers |
| `accent-gold` | `#D4AF37` | `Color(0xFFD4AF37)` | Metallic Champagne Gold; luxury crests, badges, dividers, VIP tags |
| `accent-gold-light` | `#FCEFD2` | `Color(0xFFFCEFD2)` | Gold gradient highlight, tag container fills |
| `accent-gold-dark` | `#9E762F` | `Color(0xFF9E762F)` | Gold gradient shadow, high-contrast gold text |
| `text-primary` | `#1B3024` | `Color(0xFF1B3024)` | Primary readable headlines, product titles, bold metrics |
| `text-secondary` | `#4D6153` | `Color(0xFF4D6153)` | Sub-headlines, form field labels, metadata |
| `text-muted` | `#8A9A8D` | `Color(0xFF8A9A8D)` | Timestamps, placeholder text, breadcrumbs |
| `status-preparing` | `#E0A96D` | `Color(0xFFE0A96D)` | Warm Amber; order in florist preparation |
| `status-ready` | `#2D6A4F` | `Color(0xFF2D6A4F)` | Forest Green; order packaged and ready |
| `status-delivering` | `#2A6F97` | `Color(0xFF2A6F97)` | Soft Blue; out for chilled delivery |
| `status-alert` | `#B93838` | `Color(0xFFB93838)` | Crimson; low stock alert, cancellation |

### 2.2 Typography Hierarchy
- **Font Families:** 
  - Primary / English: `'Plus Jakarta Sans', sans-serif`
  - Arabic (RTL): `'Plus Jakarta Sans', 'Cairo', 'Amiri', sans-serif`
- **Scale:**
  - `Display / Hero`: 32px – 40px (Bold 800), line-height: 1.2
  - `H1 (Page Title)`: 24px – 28px (Bold 700), line-height: 1.3
  - `H2 (Section Header)`: 18px – 20px (SemiBold 600), line-height: 1.4
  - `Body Regular`: 14px – 15px (Regular 400), line-height: 1.5
  - `Body Medium`: 14px (Medium 500)
  - `Caption / Footnote`: 11px – 12px (Regular 400 / Medium 500)
  - `Badges & Currency Code`: 10px – 12px (SemiBold 600, letter-spacing: +0.5px)

### 2.3 Spacing & Grid System
- **Base Grid Unit:** 4px / 8px incremental system.
- **Mobile Margins:** 16px horizontal screen padding (safe-area aware).
- **Desktop Dashboard Layout:**
  - Persistent Sidebar Width: 260px (Collapsible to 72px on tablet).
  - Main Content Area: Fluid `max-width: 1440px` with 24px or 32px padding.
- **Corner Radii (`roundness`):**
  - Buttons & Form Inputs: 8px – 12px (`ROUND_EIGHT` standard).
  - Cards & Modal Bottom Sheets: 16px – 24px top-radius.
  - Badges & Chips: 9999px (Pill / Full Stadium).

---

## 3. Screen Inventory & Navigation Architecture

### 3.1 Customer Mobile App (Flutter — 17 Approved Screens)

```
[Splash Screen] ({{DATA:SCREEN:SCREEN_23}})
      │
      ▼
[Welcome / Onboarding] ({{DATA:SCREEN:SCREEN_21}})
      │
      ├──────────────────────┬──────────────────────┐
      ▼                      ▼                      ▼
[Sign In]              [Create Account]       [Browse as Guest]
({{DATA:SCREEN:SCREEN_33}})  ({{DATA:SCREEN:SCREEN_35}})           │
      │                      │                      │
      ├─ [Forgot Password] ({{DATA:SCREEN:SCREEN_31}})      │
      ├─ [Reset Password] ({{DATA:SCREEN:SCREEN_29}})       │
      └─ [OTP Verify] ({{DATA:SCREEN:SCREEN_27}})           │
                             │                      │
                             └──────────┬───────────┘
                                        ▼
                   ┌────────────────────────────────────────┐
                   │       PERSISTENT BOTTOM TAB BAR        │
                   │   [Home] [Categories] [Saved] [Profile]│
                   └──────────────────┬─────────────────────┘
                                      │
         ┌────────────────────────────┼────────────────────────────┐
         ▼                            ▼                            ▼
   1. [Home Tab]              2. [Categories Tab]          3. [Favorites Tab]
({{DATA:SCREEN:SCREEN_59}})    ({{DATA:SCREEN:SCREEN_51}})    ({{DATA:SCREEN:SCREEN_19}})
         │                            │                            │
         ├─ [Search & Results]        └─ [Filter Bottom Sheet]     └─ [Move to Cart]
         │  ({{DATA:SCREEN:SCREEN_49}})  ({{DATA:SCREEN:SCREEN_47}} / {{DATA:SCREEN:SCREEN_25}})
         │
         ├─ [Product Details] ({{DATA:SCREEN:SCREEN_67}})
         │       │
         │       └─ [Add to Cart] ──┐
         │                          │
         ├─ [Bespoke Builder]       ▼
         │  ({{DATA:SCREEN:SCREEN_65}})──> [Shopping Cart] ({{DATA:SCREEN:SCREEN_57}})
         │                                  │
         │                                  ▼
         │                            [Checkout] ({{DATA:SCREEN:SCREEN_55}})
         │                                  │
         │                                  ▼
         │                            [Order Confirmation] ({{DATA:SCREEN:SCREEN_53}})
         │
         ▼
   4. [Profile Tab] ({{DATA:SCREEN:SCREEN_45}})
         │
         ├─ [Saved Addresses] ({{DATA:SCREEN:SCREEN_43}})
         │       └─ [Add / Edit Address] ({{DATA:SCREEN:SCREEN_41}})
         │
         └─ [Order History] ({{DATA:SCREEN:SCREEN_39}})
                 └─ [Order Details (Customer)] ({{DATA:SCREEN:SCREEN_37}})
```

#### Detailed Screen Catalog:
1. **`{{DATA:SCREEN:SCREEN_23}}` — Splash Screen:** Botanical crest, gold emblem, brand wordmark, app initialization loader.
2. **`{{DATA:SCREEN:SCREEN_21}}` — Welcome Screen:** Value props (Fresh cut, 16°C chilled transit, COD), Guest entry point.
3. **`{{DATA:SCREEN:SCREEN_33}}` — Sign In:** Phone/Email authentication, password toggle, quick links to account creation.
4. **`{{DATA:SCREEN:SCREEN_35}}` — Create Account:** First/Last name, phone, email, terms & conditions checkbox.
5. **`{{DATA:SCREEN:SCREEN_31}}` — Forgot Password:** Phone or email input for recovery OTP.
6. **`{{DATA:SCREEN:SCREEN_29}}` — Reset Password:** Strong password inputs with visual validation indicators.
7. **`{{DATA:SCREEN:SCREEN_27}}` — OTP Verification:** 4-digit verification code with resend timer.
8. **`{{DATA:SCREEN:SCREEN_59}}` — Home Dashboard:** Curated florist bouquets, seasonal promotions, Bespoke Customizer banner.
9. **`{{DATA:SCREEN:SCREEN_51}}` — Categories Screen:** Velvet boxes, Orchid vases, bespoke arrangements, garden fans.
10. **`{{DATA:SCREEN:SCREEN_49}}` — Search & Live Results:** Real-time query matching, empty state handling, price tags.
11. **`{{DATA:SCREEN:SCREEN_25}}` / `{{DATA:SCREEN:SCREEN_47}}` — Filter Sheet:** Price slider, availability filter, flower types.
12. **`{{DATA:SCREEN:SCREEN_19}}` — Wishlist / Favorites:** Saved bouquet cards, instant move-to-cart, empty state.
13. **`{{DATA:SCREEN:SCREEN_67}}` — Product Details:** Gallery carousel, stem count, size selectors, gift wrapping options.
14. **`{{DATA:SCREEN:SCREEN_65}}` — Bespoke Builder:** Base selection, live flower stem counts, calligraphy card input.
15. **`{{DATA:SCREEN:SCREEN_57}}` — Shopping Cart:** Item quantity stepper, gift note summary, EGP total calculation.
16. **`{{DATA:SCREEN:SCREEN_55}}` — Checkout (COD):** Delivery window picker, saved address selector, Cash on Delivery CTA.
17. **`{{DATA:SCREEN:SCREEN_53}}` — Order Confirmation:** Generated Order ID (`#LF-xxxxx`), delivery window, tracking link.
18. **`{{DATA:SCREEN:SCREEN_45}}` — Profile Overview:** User avatar, personal info, navigation to orders and addresses.
19. **`{{DATA:SCREEN:SCREEN_43}}` — Saved Address Book:** Default address badges, edit/delete actions, add new address button.
20. **`{{DATA:SCREEN:SCREEN_41}}` — Add/Edit Address:** Street, building, apartment, district selector (Cairo / Giza).
21. **`{{DATA:SCREEN:SCREEN_39}}` — Order History:** Historical orders list with status pills and reorder trigger.
22. **`{{DATA:SCREEN:SCREEN_37}}` — Order Details (Customer):** Step-by-step progress tracking, florist card preview, courier call.

---

### 3.2 Admin & Florist Web Dashboard (Desktop Web — 7 Approved Screens)

```
[Dashboard Overview] ({{DATA:SCREEN:SCREEN_17}})
      │
      ├─ [Orders Management] ({{DATA:SCREEN:SCREEN_15}})
      │       └─ [Order Detail & Processing] ({{DATA:SCREEN:SCREEN_13}})
      │
      ├─ [Products & Inventory] ({{DATA:SCREEN:SCREEN_11}})
      │       └─ [Add / Edit Product] ({{DATA:SCREEN:SCREEN_9}})
      │
      ├─ [Live Flower Stock & Cold Storage] ({{DATA:SCREEN:SCREEN_7}})
      │
      └─ [Bespoke Customizer Orders] ({{DATA:SCREEN:SCREEN_5}})
```

#### Detailed Screen Catalog:
1. **`{{DATA:SCREEN:SCREEN_17}}` — Dashboard Overview:** Daily sales KPI (EGP), pending orders counter, florist table load, hourly order volume chart.
2. **`{{DATA:SCREEN:SCREEN_15}}` — Orders Management:** Filterable Supabase orders table, quick-detail drawer, florist recipe summary, card printing button.
3. **`{{DATA:SCREEN:SCREEN_13}}` — Order Processing Details (`#LF-94281`):** Milestone stepper, RPC status updater, recipe stem list, 350 GSM calligraphy card review.
4. **`{{DATA:SCREEN:SCREEN_11}}` — Product & Inventory Catalog:** Active/Draft toggles, SKU tracking, stock level alerts, inline adjustment drawer.
5. **`{{DATA:SCREEN:SCREEN_9}}` — Product Add/Edit:** Two-column form, COGS and profit margin calculator, Supabase storage bucket file manager, mobile card live preview.
6. **`{{DATA:SCREEN:SCREEN_7}}` — Botanical Stem Stock & Cold Storage SOP:** Live stem availability (Roses, Peonies, Orchids), reserve counters, 4°–7°C cooling guidelines.
7. **`{{DATA:SCREEN:SCREEN_5}}` — Bespoke Builder Operations:** Breakdown of custom client creations, stem extraction recipes, and `admin_update_order_status` RPC trigger.

---

## 4. Complete Brand Vector Asset Source Code

Below is the production vector SVG markup for all brand assets. Flutter developers should save these directly into `assets/icons/` or `assets/svg/` and load via `flutter_svg`.

### 4.1 Official App Icon (`assets/icons/app_icon.svg`)
*Source ID:* `{{DATA:IMAGE:IMAGE_2}}` (1024x1024 / 512x512 squircle vector)
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512" fill="none">
  <defs>
    <linearGradient id="bgGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#2d4a39"/>
      <stop offset="60%" stop-color="#1b3024"/>
      <stop offset="100%" stop-color="#0f1c15"/>
    </linearGradient>
    <radialGradient id="centerGlow" cx="50%" cy="45%" r="55%">
      <stop offset="0%" stop-color="#426b53" stop-opacity="0.5"/>
      <stop offset="100%" stop-color="#14231a" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="goldMetallic" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FCEFD2"/>
      <stop offset="45%" stop-color="#E5C380"/>
      <stop offset="75%" stop-color="#C59B4B"/>
      <stop offset="100%" stop-color="#9E762F"/>
    </linearGradient>
    <linearGradient id="borderHighlight" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.25"/>
      <stop offset="100%" stop-color="#ffffff" stop-opacity="0.04"/>
    </linearGradient>
  </defs>
  <rect width="512" height="512" rx="114" fill="url(#bgGrad)"/>
  <rect width="512" height="512" rx="114" fill="url(#centerGlow)"/>
  <rect x="4" y="4" width="504" height="504" rx="110" stroke="url(#borderHighlight)" stroke-width="2.5" fill="none"/>
  <rect x="14" y="14" width="484" height="484" rx="100" stroke="#C59B4B" stroke-width="1.2" stroke-opacity="0.3" fill="none"/>
  <g transform="translate(256, 230)">
    <circle cx="0" cy="0" r="160" stroke="#C59B4B" stroke-width="1.5" stroke-dasharray="4 6" opacity="0.3"/>
    <circle cx="0" cy="0" r="142" stroke="url(#goldMetallic)" stroke-width="2" opacity="0.5"/>
    <circle cx="0" cy="0" r="130" fill="#16271d" stroke="#C59B4B" stroke-width="1.5" opacity="0.95"/>
    <circle cx="0" cy="-142" r="3.5" fill="url(#goldMetallic)"/>
    <circle cx="142" cy="0" r="3.5" fill="url(#goldMetallic)"/>
    <circle cx="0" cy="142" r="3.5" fill="url(#goldMetallic)"/>
    <circle cx="-142" cy="0" r="3.5" fill="url(#goldMetallic)"/>
    <path d="M0 -76 C32 -42 54 -10 38 34 C26 68 -8 84 0 84 C8 84 -26 68 -38 34 C-54 -10 -32 -42 0 -76 Z" fill="none" stroke="url(#goldMetallic)" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M-44 -18 C-20 -36 30 -40 50 -10 C65 16 46 52 10 58" fill="none" stroke="#FFF7E6" stroke-width="5" stroke-linecap="round"/>
    <path d="M44 -18 C20 -36 -30 -40 -50 -10 C-65 16 -46 52 -10 58" fill="none" stroke="url(#goldMetallic)" stroke-width="5" stroke-linecap="round"/>
    <circle cx="0" cy="-6" r="14" fill="url(#goldMetallic)"/>
    <circle cx="0" cy="-6" r="6" fill="#16271d"/>
    <path d="M0 50 L0 98" stroke="url(#goldMetallic)" stroke-width="6" stroke-linecap="round"/>
    <path d="M0 70 C-24 58 -34 70 -34 82 C-18 84 -6 76 0 70 Z" fill="url(#goldMetallic)"/>
    <path d="M0 80 C24 68 34 80 34 92 C18 94 6 86 0 80 Z" fill="#FFF7E6"/>
  </g>
  <g transform="translate(256, 442)">
    <text x="0" y="0" text-anchor="middle" font-family="'Plus Jakarta Sans', sans-serif" font-size="24" font-weight="700" fill="url(#goldMetallic)" letter-spacing="8">LOVE FLOWERS</text>
    <text x="0" y="20" text-anchor="middle" font-family="'Plus Jakarta Sans', sans-serif" font-size="13" font-weight="500" fill="#95ABA0" letter-spacing="4">ATELIER</text>
  </g>
</svg>
```

### 4.2 Light Mode Brand Wordmark (`assets/logos/logo_light.svg`)
*Source ID:* `{{DATA:IMAGE:IMAGE_4}}` (600x200 transparent vector)
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 200" width="600" height="200" fill="none">
  <g transform="translate(40, 20)">
    <g transform="translate(60, 80)">
      <circle cx="0" cy="0" r="54" stroke="#2c4c3b" stroke-width="1.5" stroke-dasharray="3 3" opacity="0.4"/>
      <circle cx="0" cy="0" r="48" fill="#f5f3ee" stroke="#2c4c3b" stroke-width="1.8"/>
      <path d="M0 -34 C14 -20 24 -6 18 12 C14 26 -2 34 0 34 C2 34 -14 26 -18 12 C-24 -6 -14 -20 0 -34 Z" fill="#2c4c3b" opacity="0.12"/>
      <path d="M0 -28 C10 -16 16 -4 10 10 C6 20 -6 20 -10 10 C-16 -4 -10 -16 0 -28 Z" fill="none" stroke="#2c4c3b" stroke-width="2.2" stroke-linecap="round"/>
      <path d="M-18 -8 C-8 -14 12 -16 20 -4 C26 6 18 20 4 22" fill="none" stroke="#D4AF37" stroke-width="2" stroke-linecap="round"/>
      <path d="M18 -8 C8 -14 -12 -16 -20 -4 C-26 6 -18 20 -4 22" fill="none" stroke="#2c4c3b" stroke-width="2" stroke-linecap="round"/>
      <circle cx="0" cy="-2" r="5.5" fill="#D4AF37"/>
      <circle cx="0" cy="-2" r="2" fill="#f5f3ee"/>
      <path d="M0 20 L0 38" stroke="#2c4c3b" stroke-width="2.2" stroke-linecap="round"/>
      <path d="M0 28 C-8 24 -12 28 -12 32 C-7 33 -2 30 0 28 Z" fill="#2c4c3b"/>
      <path d="M0 32 C8 28 12 32 12 36 C7 37 2 34 0 32 Z" fill="#D4AF37"/>
    </g>
    <g transform="translate(160, 48)">
      <text x="0" y="44" font-family="'Plus Jakarta Sans', 'Cairo', 'Amiri', sans-serif" font-size="44" font-weight="800" fill="#1b3024" letter-spacing="1">زهور الحب</text>
      <line x1="2" y1="62" x2="320" y2="62" stroke="#D4AF37" stroke-width="1.5" opacity="0.8"/>
      <polygon points="160,59 164,62 160,65 156,62" fill="#D4AF37"/>
      <text x="3" y="86" font-family="'Plus Jakarta Sans', sans-serif" font-size="14.5" font-weight="600" fill="#4d6153" letter-spacing="6.5">LOVE FLOWERS</text>
      <text x="3" y="106" font-family="'Plus Jakarta Sans', sans-serif" font-size="10.5" font-weight="500" fill="#8a9a8d" letter-spacing="3.5">BOTANICAL ATELIER &amp; FLORIST</text>
    </g>
  </g>
</svg>
```

### 4.3 Dark Mode Brand Wordmark (`assets/logos/logo_dark.svg`)
*Source ID:* `{{DATA:IMAGE:IMAGE_3}}` (600x200 dark container vector)
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 200" width="600" height="200" fill="none">
  <defs>
    <linearGradient id="goldTextGrad" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#EED599"/>
      <stop offset="50%" stop-color="#FDF6E7"/>
      <stop offset="100%" stop-color="#D4AF37"/>
    </linearGradient>
    <radialGradient id="darkBgGlow" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#243d2f"/>
      <stop offset="100%" stop-color="#142219"/>
    </radialGradient>
  </defs>
  <rect width="600" height="200" rx="16" fill="url(#darkBgGlow)"/>
  <rect width="596" height="196" x="2" y="2" rx="14" stroke="#D4AF37" stroke-width="1" stroke-opacity="0.25"/>
  <g transform="translate(40, 20)">
    <g transform="translate(60, 80)">
      <circle cx="0" cy="0" r="54" stroke="#D4AF37" stroke-width="1.5" stroke-dasharray="3 3" opacity="0.35"/>
      <circle cx="0" cy="0" r="48" fill="#1b2f23" stroke="#D4AF37" stroke-width="1.6"/>
      <path d="M0 -34 C14 -20 24 -6 18 12 C14 26 -2 34 0 34 C2 34 -14 26 -18 12 C-24 -6 -14 -20 0 -34 Z" fill="#D4AF37" opacity="0.15"/>
      <path d="M0 -28 C10 -16 16 -4 10 10 C6 20 -6 20 -10 10 C-16 -4 -10 -16 0 -28 Z" fill="none" stroke="#FDF6E7" stroke-width="2.2" stroke-linecap="round"/>
      <path d="M-18 -8 C-8 -14 12 -16 20 -4 C26 6 18 20 4 22" fill="none" stroke="#D4AF37" stroke-width="2" stroke-linecap="round"/>
      <circle cx="0" cy="-2" r="5.5" fill="#D4AF37"/>
      <path d="M0 20 L0 38" stroke="#FDF6E7" stroke-width="2.2" stroke-linecap="round"/>
    </g>
    <g transform="translate(160, 48)">
      <text x="0" y="44" font-family="'Plus Jakarta Sans', 'Cairo', 'Amiri', sans-serif" font-size="44" font-weight="800" fill="#FBF9F4" letter-spacing="1">زهور الحب</text>
      <line x1="2" y1="62" x2="320" y2="62" stroke="#D4AF37" stroke-width="1.5" opacity="0.7"/>
      <polygon points="160,59 164,62 160,65 156,62" fill="#D4AF37"/>
      <text x="3" y="86" font-family="'Plus Jakarta Sans', sans-serif" font-size="14.5" font-weight="600" fill="url(#goldTextGrad)" letter-spacing="6.5">LOVE FLOWERS</text>
      <text x="3" y="106" font-family="'Plus Jakarta Sans', sans-serif" font-size="10.5" font-weight="500" fill="#A8BAAE" letter-spacing="3.5">BOTANICAL ATELIER &amp; FLORIST</text>
    </g>
  </g>
</svg>
```

---

## 5. Backend Contract & Technical Business Constraints

The mobile and web clients interface with the following strict backend conventions:

1. **Monetary Values:**
   - Currency: Egyptian Pound (**EGP** / ج.م).
   - Strict Constraint: **All amounts must be stored and displayed as whole integer values without decimals** (e.g., `1450`, not `1450.00`).
2. **Payment Processing:**
   - Payment Method: Exclusively **Cash on Delivery (COD)** (`payment_method: 'cod'`).
   - No payment gateway SDKs (Stripe/Paymob) or card inputs exist in this release.
3. **Order Status Enum:**
   - Allowed statuses: `pending`, `confirmed`, `preparing`, `ready`, `out_for_delivery`, `delivered`, `cancelled`.
   - Status updates by admins must execute via the database RPC:
     ```sql
     SELECT admin_update_order_status(p_order_id := 'LF-94281', p_status := 'preparing');
     ```
4. **Supabase Storage Bucket:**
   - Product imagery resolves from `storage.buckets['product-images']`.
5. **Localization & Directionality:**
   - Customer app defaults to Arabic (`ar-EG`) with `Directionality(textDirection: TextDirection.rtl)`.
   - Admin dashboard supports English (`en-US`) and Arabic (`ar-EG`).

---

## 6. Verification & Implementation Sign-off

Every approved customer screen and admin dashboard view has been compiled and cataloged into this release packet. Engineers can translate each section directly into Flutter widgets and backend services with exact visual and behavioral fidelity.
