/// Central, non-secret configuration for Love Flowers.
///
/// The Supabase publishable key is a public, RLS-scoped key. A service-role
/// key must never be present in this file or anywhere in the client app.
abstract final class AppConstants {
  static const String appName = 'Love Flowers';
  static const String appNameAr = 'زهور الحب';
  static const String packageId = 'com.loveflowers.app';
  static const String authRedirectUrl =
      'com.loveflowers.app://reset-password';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://kdkgkkoscqexgegrukez.supabase.co',
  );

  /// Prefer the newer publishable key. Legacy anon keys are accepted through
  /// the fallback so existing Supabase projects keep working.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: 'sb_publishable_3NnCaGJSgqEwaJr39n27Hg__z-DPi1x',
    ),
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static String get functionsBaseUrl => '$supabaseUrl/functions/v1';

  /// Prices in Supabase are numeric(12,2) EGP, not minor units.
  static const String currencyCode = 'EGP';
  static const String currencySymbol = 'ج.م';

  static const String lightLogoAsset =
      'design_handoff/stitch_love_flowers_e_commerce_platform _screens/'
      'stitch_love_flowers_e_commerce_platform/love_flowers_logo_light_version/'
      'screen.png';
  static const String darkLogoAsset =
      'design_handoff/stitch_love_flowers_e_commerce_platform _screens/'
      'stitch_love_flowers_e_commerce_platform/love_flowers_logo_dark_version/'
      'screen.png';
  static const String officialAppIconAsset =
      'design_handoff/stitch_love_flowers_e_commerce_platform _screens/'
      'stitch_love_flowers_e_commerce_platform/love_flowers_official_app_icon/'
      'screen.png';
  static const String whiteRoseBouquetAsset =
      'design_handoff/stitch_love_flowers_e_commerce_platform _screens/'
      'stitch_love_flowers_e_commerce_platform/'
      'luxury_bespoke_boutique_florist_bouquet_with_white_garden_roses_peonies/'
      'screen.png';
  static const String orchidArrangementAsset =
      'design_handoff/stitch_love_flowers_e_commerce_platform _screens/'
      'stitch_love_flowers_e_commerce_platform/'
      'minimalist_glass_vase_arrangement_with_exotic_white_orchids_and_fresh_greenery/'
      'screen.png';
  static const String redVelvetRosesAsset =
      'design_handoff/stitch_love_flowers_e_commerce_platform _screens/'
      'stitch_love_flowers_e_commerce_platform/'
      'exquisite_deep_red_velvet_roses_arrangement_in_matte_black_box_with_emerald/'
      'screen.png';
  static const String pastelBouquetAsset =
      'design_handoff/stitch_love_flowers_e_commerce_platform _screens/'
      'stitch_love_flowers_e_commerce_platform/'
      'elegant_pastel_pink_tulip_and_peony_bouquet_in_cream_wrap_luxury_florist/'
      'screen.png';

  /// UI fallback shown before a delivery zone is resolved by the server.
  static const double defaultDeliveryFee = 0.0;
  static const double freeDeliveryThreshold = 0.0;
  static const int estimatedDeliveryMinutes = 120;

  static const String localePrefKey = 'app_locale';
  static const String themePrefKey = 'app_theme_mode';
  static const String onboardingPrefKey = 'onboarding_completed';
  static const int onboardingPages = 3;

  static const String productImagesBucket = 'product-images';

  static const int maxImageSizeMb = 8;
  static const List<String> allowedImageExtensions = ['jpg', 'jpeg', 'png', 'webp'];
}
