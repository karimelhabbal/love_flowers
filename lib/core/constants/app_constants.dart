/// Central, non-secret configuration for Love Flowers.
///
/// The Supabase publishable key is a public, RLS-scoped key. A service-role
/// key must never be present in this file or anywhere in the client app.
abstract final class AppConstants {
  static const String appName = 'Love Flowers';
  static const String appNameAr = 'زهور الحب';
  static const String packageId = 'com.loveflowers.app';
  static const String authRedirectUrl = 'com.loveflowers.app://reset-password';

  /// Deep link used by the official Supabase Google OAuth flow.
  static const String oauthRedirectUrl = 'com.loveflowers.app://login-callback';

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

  static const String lightLogoAsset = 'assets/images/logo_light.png';
  static const String darkLogoAsset = 'assets/images/logo_dark.png';
  static const String officialAppIconAsset = 'assets/images/app_icon.png';
  static const String whiteRoseBouquetAsset =
      'assets/images/bouquet_white_roses.png';
  static const String orchidArrangementAsset = 'assets/images/orchids.png';
  static const String redVelvetRosesAsset = 'assets/images/roses_red.png';
  static const String pastelBouquetAsset = 'assets/images/bouquet_pastel.png';

  /// The shop itself. Shown when the app opens and on the location card; the
  /// owner can replace it from the dashboard (branches.image_path), and this
  /// bundled copy is what the app falls back to when nothing is uploaded.
  static const String storeFrontAsset = 'assets/images/store_front.jpg';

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
  static const List<String> allowedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
}
