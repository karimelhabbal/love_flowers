# Love Flowers

A luxury flower e-commerce app for iOS, Android, and the web, built with
Flutter and a Supabase backend. The storefront is bilingual (Arabic/English),
supports light and dark themes, and includes a full admin workspace for
catalogue, orders, inventory, and delivery zones.

## Stack

- Flutter with Dart 3.13+
- Supabase (Postgres, Auth, Storage, RLS, RPC)
- flutter_bloc / Cubit for state management
- go_router for navigation and deep links
- get_it for dependency injection
- equatable, intl, cached_network_image, google_fonts

## Getting started

```bash
flutter pub get
flutter run
```

The app reads its Supabase configuration from compile-time defines. Public
defaults live in `lib/core/constants/app_constants.dart`, so a plain
`flutter run` connects to the staging project. Override them for another
environment:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_<key>
```

Only a publishable/anon key belongs in the client. Never ship a service-role
key.

## Project layout

```
lib/
  app/            app shell, router, DI, theme, localization
  admin/          admin feature (data/domain/presentation)
  core/           shared errors, widgets, network, constants, utils
  features/       auth, catalog, cart, favorites, orders, notifications
supabase/         staging seed data (test rows only)
design_handoff/   approved design references (not bundled in the app)
test/             unit, widget, and live Supabase contract tests
```

Each feature follows the same layers:

- `domain/` — entities, repository contracts
- `data/` — remote data sources and repository implementations
- `presentation/` — pages, widgets, and cubits

## Quality checks

```bash
flutter analyze
flutter test
```

`test/integration/supabase_contract_test.dart` performs read-only checks
against the live Supabase project, including RLS and RPC exposure. It needs
network access.

## Assets

App images are bundled from `assets/images/`. The original design handoff
files stay in `design_handoff/` for reference and are not included in the
build.
