# Love Flowers - Web deployment (InfinityFree)

Status: web build verified locally against the live Supabase project on
2026-12-17. Hosting upload and the Supabase Auth URL change still need the
InfinityFree account/domain (see "What is still needed").

## 1. Entry points (verified, not assumed)

The project has **one Flutter entry point**: `lib/main.dart` -> `LoveFlowersApp`
-> `AppRouter` (`lib/app/router/app_router.dart`). There is no second
`main_admin.dart` or separate admin web target. Both interfaces are GoRouter
routes on the same app shell:

| Interface | Route |
| --- | --- |
| Customer storefront | `/`, `/home`, `/shop`, `/product/:id`, `/cart`, `/checkout`, `/orders` ... |
| Admin dashboard | `/admin`, `/admin/products`, `/admin/orders`, `/admin/content`, ... |
| Shared auth | `/login`, `/register`, `/forgot-password`, `/reset-password` |

Login redirects by the `profiles.role` value from Supabase
(`lib/core/utils/auth_navigation.dart`): `admin` -> `/admin`, everyone else ->
`/home`. A customer opening `/admin` is bounced to `/home` by the router
guard. That guard is convenience only; every admin table and RPC is protected
by RLS and `private.is_admin()` in Postgres.

No new entry point or duplicated functionality was added.

## 2. Web-specific changes made

- `lib/main.dart`, `lib/core/web/path_url_strategy*.dart`
  Clean path URLs (`/admin/products`) instead of hash URLs. Implemented with a
  conditional import so Android/iOS keep compiling; adds the SDK dependency
  `flutter_web_plugins`.
- `web/.htaccess` (new)
  Apache SPA fallback: existing files are served, every other path returns
  `index.html`, so direct links and F5 work on nested routes. Also declares
  `.wasm` MIME type, gzip and cache headers.
- `web/index.html`
  Added `viewport` and `theme-color`; set `apple-mobile-web-app-title` to
  `Love Flowers`.
- `lib/features/auth/data/datasources/auth_remote_data_source.dart`
  Password-reset now sends `redirectTo: null` on web (Supabase uses the Site
  URL) instead of the Android custom scheme. Google OAuth and sign-up already
  did this.
- `lib/core/network/storage_urls.dart`
  Already-resolved `http(s)`/`data:` image paths are returned unchanged. This
  fixes double-prefixed Storage URLs (400s) coming from legacy rows and from
  the home hero reusing a decorated product cover.
- `test/widget_test.dart`
  Added a regression test for the absolute-URL pass-through.
- Supabase (approved during this task): applied the pending
  `restrict_product_cost` migration. `cost_egp` is no longer selectable by
  `anon`/`authenticated`; `public.admin_product_costs` exposes it only when
  `private.is_admin()` is true. Recorded in migration history as
  `20261217182039 restrict_product_cost`. No client rebuild was needed.

No redesign, no new package besides the Flutter SDK's `flutter_web_plugins`,
no Supabase project change, no RLS change.

## 3. Build

```powershell
flutter pub get
flutter analyze
flutter test
flutter build web --release `
  --dart-define=SUPABASE_URL=https://kdkgkkoscqexgegrukez.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_3NnCaGJSgqEwaJr39n27Hg__z-DPi1x
```

The publishable key is intended for clients; it is not a secret. Do not put a
service-role key in a web build.

Artifacts:

- Folder to upload: `web_releases/love_flowers-web-2026-12-17/`
- Archive: `web_releases/love_flowers-web-2026-12-17.zip`
- 54 files, 50.55 MB uncompressed (CanvasKit variants), 21.62 MB zipped
- SHA-256: `5D9C218B916346993AFCD8CBE1721859A741A67967437C54B36992A26BB5C904`
- Built from `build/web`; `web_releases/` is gitignored.

The `.htaccess` file is included in the folder and zip, but it is hidden. FTP
clients must show hidden files.

## 4. InfinityFree upload

1. The hosting account and domain are already active: `loveflowers.site.je`
   resolves to the InfinityFree server `185.27.134.168`.
2. TLS is already trusted: the certificate is `CN=site.je` /
   `DNS:*.site.je`, issuer ZeroSSL, valid until 2027-02-03. In the client area
   enable **Force HTTPS** after the new `htdocs` files are in place.
3. Open the FTP details. InfinityFree uses host `ftpupload.net`, port `21`,
   the `if0_...` username and the hosting password.
4. Upload the **contents** of `web_releases/love_flowers-web-2026-12-17/`
   directly into `htdocs/` (not into a subfolder, do not upload the folder
   itself).
   - Required at `htdocs/index.html`, `htdocs/main.dart.js`,
     `htdocs/assets/`, `htdocs/canvaskit/`, `htdocs/.htaccess`, etc.
   - Overwrite the InfinityFree default `index.html`; preserve unrelated files.
5. Verify `https://loveflowers.site.je/` loads. InfinityFree may show its
   one-time JavaScript browser check; click through it once.
6. If Apache returns 500, remove the single line `Options -MultiViews` from
   `.htaccess` and reload. Everything else is wrapped in `IfModule` guards.

No server-side runtime is needed: this is a static Flutter build. Supabase,
Storage and Edge Functions stay on the existing project.

## 5. Supabase Auth configuration (applied and verified 2026-12-17)

Applied through the Supabase Management API for project
`kdkgkkoscqexgegrukez` (`love_flowers`, ACTIVE_HEALTHY, eu-west-1):

- **Site URL**: `https://loveflowers.site.je/`
- **Redirect URLs**: `https://loveflowers.site.je`,
  `https://loveflowers.site.je/**`, plus the preserved Android scheme
  `com.loveflowers.app://login-callback`

Read-back of `GET /v1/projects/kdkgkkoscqexgegrukez/config/auth` confirms the
new Site URL and allow list. `external_google_enabled` is true and
`mailer_autoconfirm` is false (email confirmation preserved).

Google OAuth probe:
`GET /auth/v1/authorize?provider=google&redirect_to=https%3A%2F%2Floveflowers.site.je%2F`
returns `302` to `accounts.google.com` with
`redirect_uri=https://kdkgkkoscqexgegrukez.supabase.co/auth/v1/callback` and
`redirect_to=https://loveflowers.site.je/`, so the provider, callback and
allowlist agree.

Password recovery on web uses `redirectTo: null`, therefore the new Site URL;
the Android custom scheme remains untouched for the app.

## 5b. Live hosting status (2026-12-17, deployed)

- DNS: `loveflowers.site.je` -> `185.27.134.168` (InfinityFree).
- HTTPS: certificate trusted (`*.site.je`, ZeroSSL, valid to 2027-02-03) and the
  app loads over HTTPS.
- FTP upload completed to `/htdocs` with `basic-ftp`; all 54 files were written
  including the hidden `.htaccess`. Verified on the server:
  `index.html` 1704 B, `main.dart.js` 4,686,233 B, `.htaccess` 2159 B,
  `manifest.json` 985 B, `assets/FontManifest.json` 589 B.
- Live `.htaccess` checks (after the InfinityFree `__test` challenge):
  `/admin/store-settings` -> 200 `text/html` (SPA fallback);
  `/canvaskit/canvaskit.wasm` -> 200 `application/wasm`,
  `max-age=31536000`; `/index.html` and `/manifest.json` ->
  `no-cache, must-revalidate`.
- The live app boots from the domain, not the InfinityFree default page:
  title `Love Flowers`, root redirects to `/onboarding` for a fresh visitor.
- HTTP is still served without a 301 redirect. A PHP probe showed the origin
  always receives `HTTPS=on`/`X-Forwarded-Proto=https` even for HTTP requests,
  so an `.htaccess` `%{HTTPS}` rule cannot force the redirect and would be
  ineffective. **Force HTTPS must be enabled in the InfinityFree client area.**
- A temporary `probe_lf.php` used for that check was deleted.

### Branding patch (2026-12-17)

- Replaced the default Flutter favicon and PWA icons with
  `assets/images/app_icon.png` (`AppConstants.officialAppIconAsset`). No other
  asset was redesigned.
- Generated `web/favicon.png` (32x32), `web/icons/Icon-192.png`,
  `Icon-512.png`, `Icon-maskable-192.png` and `Icon-maskable-512.png` from the
  same approved 1024x1024 icon, composited on `AppColors.forestDark`
  (`#1B3024`) so PWA icons are opaque. Maskable variants keep a 6% safe margin.
- `web/index.html` now declares `sizes="32x32"` for the favicon and
  `sizes="192x192"` for the Apple touch icon; paths are unchanged.
- Rebuilt the release, then uploaded only the six changed files:
  `favicon.png`, the four `icons/*.png`, and `index.html`. `main.dart.js`,
  `flutter_service_worker.js`, `manifest.json` and `.htaccess` were unchanged
  and not re-uploaded.
- Live check: all five icons return HTTP 200 with `Content-Type: image/png` and
  decode at 32x32, 192x192 and 512x512; `index.html` serves the new size
  attributes and `manifest.json` still lists the same four icon paths.
- InfinityFree normalises uploaded PNG bytes on the server (for example the
  512 icon is 205,961 B locally and 180,218 B over HTTP). The served files
  decode correctly and are visually identical to the approved asset; the
  release package keeps the original uncompressed PNGs.

### Live verification (Puppeteer against https://loveflowers.site.je)

- Unauthenticated `/admin/products` -> `/login?then=/admin/products`.
- Customer `user@gmail.com` -> `/home`; trying `/admin` -> `/home`.
- Admin `admin@gmail.com` -> `/admin`; `/admin/products` and `/admin/orders`
  loaded, and both nested routes survived a full browser refresh.
- Admin cost query `admin_product_costs` -> 200; customer RPC ->
  `Admin only`; admin RPC passes the gate.
- Product `/product/1bf1e012-...` loaded and survived refresh.
- Storage images returned 200/304 from the live site.
- Cart add succeeded; `/cart` showed "الدفع عند الاستلام"; `/checkout` showed
  the line, 250 + 40 = 290 EGP and the COD notice. The test cart line was
  deleted (204). Orders total stayed 8, the test customer's order count stayed
  1, so no order was created.
- Google button performs `GET /auth/v1/authorize?provider=google` -> Supabase
  `302` to Google with `redirect_uri=.../auth/v1/callback` and PKCE. Because
  `redirect_to` is omitted, the post-login destination is the Site URL
  `https://loveflowers.site.je/`.
- Forgot-password page exposes `إرسال رابط التعيين`; the intercepted
  `POST /auth/v1/recover` has no `redirect_to`, so it also uses the Site URL.
  The request was aborted for the test, so no recovery email was sent.
- Responsive screenshots at 1280x1000 and 390x844 for the live customer home,
  product, cart, checkout, admin dashboard, admin orders and admin mobile
  dashboard: no overflow or console errors.

## 6. Verification results (local server emulating the .htaccess fallback)

- `flutter analyze`: no issues.
- `flutter test`: 117 passed, 3 skipped (live-credential tests disabled).
- Production web build: success; clean rebuild required because an incremental
  build had skipped asset copying (missing `FontManifest.json` caused a blank
  page). The shipped build contains `assets/FontManifest.json`,
  `manifest.json`, `favicon.png`, `.htaccess`.
- Real Supabase connectivity from the browser: 200 on
  `content_blocks`, `store_settings`, `branches`, `products`,
  `product_variants`, `product_images`, `categories`, `inventory`,
  `cart_items`, `orders`, `profiles`, `admin_product_costs`; Storage images
  200/304.
- Backend cost privacy after the migration:
  - anon `products?select=id,cost_egp` -> 401 `42501` permission denied;
  - authenticated customer `products?select=id,cost_egp` -> 403 `42501`;
  - anon `admin_product_costs` -> 401 permission denied;
  - admin `admin_product_costs` -> 200 with cost rows;
  - customer `admin_product_costs` -> 200 `[]` (view row filter).
- Unauthenticated `GET /admin/products` -> `/login?then=/admin/products`.
- Admin `admin@gmail.com` -> `/admin`; `/admin/products` survived a full reload.
- Customer `user@gmail.com` -> `/home`; visiting `/admin` -> `/home`.
- Backend authorization with the customer token:
  `POST /rest/v1/rpc/admin_set_primary_product_image` -> 400 `Admin only`.
  With the admin token the same call passes the admin gate and fails later with
  `Product image not found`, proving the server-side role check.
- Customer product route `/product/1bf1e012-...` survived a full reload.
- Cart: add-to-cart -> `201 cart_items` + `201 cart_item_flowers`; cart shows
  the line and "الدفع عند الاستلام".
- `/checkout`: shows address, delivery date/slot, "الدفع عند الاستلام",
  250 EGP item + 40 EGP delivery = 290 EGP, and the confirm button. The test
  cart line was deleted afterwards (`DELETE` -> 204); no order was created.
- Responsive screenshots at 1280x1000 and 390x844 for customer home, product,
  cart, checkout, admin dashboard and admin products: no overflow or errors.

## 7. Known pre-existing issues (not caused by web deployment)

- Several seeded product images (`white-roses.png`, `gift-box.png`,
  `ribbon.png`) are 480x600 **solid-colour placeholder files** in Storage, so
  they render as colour blocks. `red-roses.png` and `orchid.png` are real
  photos. Replace the placeholders in the admin media library for a client demo.
- Test logins still use short passwords (`admin`, `user`), intentionally
  configured for the demo. Change them before production.
- The checkout delivery-zone field has low text contrast (white text on a light
  field). This is an existing theme issue, unchanged by this task.
- The new migration is recorded remotely as `20261217182039`, while the local
  file is still `20261203150000_restrict_product_cost.sql`. The SQL is identical
  and idempotent; this is migration bookkeeping only, consistent with the drift
  already documented in `supabase/PRODUCTION_RELEASE.md`.

## 8. What is still needed to finish the live deploy

- Enable **Force HTTPS** in the InfinityFree client area (the origin always
  reports HTTPS, so this cannot be done from `.htaccess`).
- Optional end-to-end checks that need external accounts: complete a Google
  consent flow with a real Google account, and click a real password-recovery
  email. The redirect configuration and request chain are already verified.
- Delete `C:\Users\HG\AppData\Local\Temp\kilo\infinityfree.json` when FTP
  access is no longer needed; it holds the hosting password in plain text and
  is outside the repo.
