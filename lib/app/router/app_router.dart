import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../admin/presentation/pages/admin_manual_order_page.dart';
import '../../admin/presentation/pages/admin_product_addons_page.dart';
import '../../admin/presentation/pages/admin_product_options_page.dart';
import '../../admin/presentation/pages/admin_product_variants_page.dart';
import '../../admin/presentation/pages/admin_page.dart';
import '../../admin/presentation/pages/admin_product_form_page.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';
import '../../features/auth/presentation/pages/account_issue_page.dart';
import '../../features/auth/presentation/pages/email_confirmation_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/onboarding_page.dart';
import '../../features/auth/presentation/pages/profile_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/catalog/domain/entities/product.dart';
import '../../features/catalog/presentation/pages/categories_page.dart';
import '../../features/catalog/presentation/pages/bespoke_builder_page.dart';
import '../../features/catalog/presentation/pages/contact_page.dart';
import '../../features/catalog/presentation/pages/home_page.dart';
import '../../features/catalog/presentation/pages/product_details_page.dart';
import '../../features/catalog/presentation/pages/product_listing_page.dart';
import '../../features/catalog/presentation/pages/search_page.dart';
import '../../features/catalog/presentation/pages/store_location_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/orders/domain/entities/address.dart';
import '../../features/orders/presentation/pages/addresses_page.dart';
import '../../features/orders/presentation/pages/checkout_page.dart';
import '../../features/orders/presentation/pages/order_details_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../di/injection_container.dart';
import '../navigation/back_guard.dart';
import '../../core/widgets/state_views.dart';
import '../localization/app_strings.dart';
import '../pages/info_page.dart';
import '../navigation/main_shell.dart';

/// Route contracts from the approved Flutter Widgets Mapping. Existing paths
/// are kept as aliases so deep links from the previous build keep working.
abstract final class AppRoutes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const onboarding = '/onboarding';
  static const signIn = '/sign-in';
  static const emailConfirmation = '/otp-verify';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';

  static const home = '/home';
  static const categories = '/categories';
  static const shop = '/shop';
  static const search = '/search';
  static const wishlist = '/wishlist';
  static const favorites = '/favorites';
  static const profile = '/profile';

  static const productDetails = '/product/:id';
  static const bespokeBuilder = '/bespoke-builder';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const orderHistory = '/orders';
  static const orderDetails = '/order/:orderId';
  static const legacyOrderDetails = '/orders/:id';
  static const orderConfirmation = '/order-confirmation/:orderId';
  static const addresses = '/addresses';
  static const addressForm = '/address-form';
  static const notifications = '/notifications';
  static const storeLocation = '/store-location';
  static const privacy = '/privacy';
  static const contact = '/contact';

  static const admin = '/admin';
  static const adminProducts = '/admin/products';
  static const adminProductForm = '/admin/products/form';
  static const adminCategories = '/admin/categories';
  static const adminOrders = '/admin/orders';
  static const adminManualOrder = '/admin/orders/manual';
  static const adminOrderDetail = '/admin/orders/:orderId';
  static const adminCustomers = '/admin/customers';
  static const adminInventory = '/admin/inventory';
  static const adminDelivery = '/admin/delivery';
  static const adminBespokeOrders = '/admin/bespoke-orders';
  static const adminReports = '/admin/reports';
  static const adminSettings = '/admin/settings';
  static const adminMedia = '/admin/media';
  static const adminFlowerTypes = '/admin/flower-types';
  static const adminContent = '/admin/content';
  static const adminNotificationTemplates = '/admin/notification-templates';
  static const adminStoreSettings = '/admin/store-settings';
  static const adminManualNotifications = '/admin/notifications/manual';
}

/// Wraps a screen that lives outside the tab shell.
///
/// Without it, pressing back on a screen reached with `go()` (a deep link, the
/// order confirmation, an info page) closes the whole app.
Widget _guarded(Widget child, {String fallback = AppRoutes.home}) =>
    BackGuard(fallback: fallback, child: child);

class AppRouter {
  AppRouter() {
    _router = GoRouter(
      initialLocation: '/',
      debugLogDiagnostics: false,
      // Re-run the guard whenever the session changes, otherwise a sign-out or
      // an expired token leaves the user on a protected screen.
      refreshListenable: _AuthRefresh(sl<AuthCubit>()),
      redirect: _redirect,
      errorBuilder: (context, state) {
        final s = AppStrings.of(context);
        return Scaffold(
          appBar: AppBar(),
          body: ErrorView(
            message: s.t('notFound'),
            onRetry: () => context.go(AppRoutes.home),
          ),
        );
      },
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashPage(),
        ),
        GoRoute(
          path: AppRoutes.welcome,
          builder: (context, state) => const OnboardingPage(),
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (context, state) => const OnboardingPage(),
        ),
        GoRoute(
          path: AppRoutes.signIn,
          builder: (context, state) => _guarded(const LoginPage()),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => _guarded(const LoginPage()),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) => _guarded(const ForgotPasswordPage()),
        ),
        GoRoute(
          path: AppRoutes.emailConfirmation,
          builder: (context, state) => _guarded(const EmailConfirmationPage()),
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (context, state) => _guarded(const ResetPasswordPage()),
        ),
        GoRoute(
          path: '/account-issue',
          builder: (context, state) => _guarded(const AccountIssuePage()),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (context, state) => _guarded(const RegisterPage()),
        ),
        ShellRoute(
          builder: (context, state, child) =>
              MainShell(currentPath: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) => const HomePage(),
            ),
            GoRoute(
              path: AppRoutes.categories,
              builder: (context, state) => const CategoriesPage(),
            ),
            GoRoute(
              path: AppRoutes.shop,
              builder: (context, state) => ProductListingPage(
                categoryId: state.uri.queryParameters['category'],
              ),
            ),
            GoRoute(
              path: AppRoutes.search,
              builder: (context, state) => const SearchPage(),
            ),
            GoRoute(
              path: AppRoutes.cart,
              builder: (context, state) => const CartPage(),
            ),
            GoRoute(
              path: AppRoutes.bespokeBuilder,
              builder: (context, state) => const BespokeBuilderPage(),
            ),
            GoRoute(
              path: AppRoutes.favorites,
              builder: (context, state) => const FavoritesPage(),
            ),
            GoRoute(
              path: AppRoutes.wishlist,
              builder: (context, state) => const FavoritesPage(),
            ),
            GoRoute(
              path: AppRoutes.profile,
              builder: (context, state) => const ProfilePage(),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.productDetails,
          builder: (context, state) => _guarded(
            ProductDetailsPage(productId: state.pathParameters['id'] ?? ''),
          ),
        ),
        GoRoute(
          path: AppRoutes.checkout,
          builder: (context, state) => _guarded(const CheckoutPage()),
        ),
        GoRoute(
          path: AppRoutes.addresses,
          builder: (context, state) => _guarded(const AddressesPage()),
        ),
        GoRoute(
          path: AppRoutes.addressForm,
          builder: (context, state) => _guarded(
            AddressFormPage(
              address: state.extra is AddressEntity
                  ? state.extra! as AddressEntity
                  : null,
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.orderHistory,
          builder: (context, state) => _guarded(const OrdersPage()),
        ),
        GoRoute(
          path: AppRoutes.orderDetails,
          builder: (context, state) => _guarded(
            OrderDetailsPage(orderId: state.pathParameters['orderId'] ?? ''),
          ),
        ),
        GoRoute(
          path: AppRoutes.legacyOrderDetails,
          builder: (context, state) => _guarded(
            OrderDetailsPage(
              orderId: state.pathParameters['id'] ?? '',
              placed: state.uri.queryParameters['placed'] == 'true',
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.orderConfirmation,
          builder: (context, state) => _guarded(
            OrderDetailsPage(
              orderId: state.pathParameters['orderId'] ?? '',
              placed: true,
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (context, state) => _guarded(const NotificationsPage()),
        ),
        GoRoute(
          path: AppRoutes.storeLocation,
          builder: (context, state) => _guarded(const StoreLocationPage()),
        ),
        GoRoute(
          path: AppRoutes.privacy,
          builder: (context, state) => _guarded(const InfoPage()),
        ),
        GoRoute(
          path: AppRoutes.contact,
          builder: (context, state) => _guarded(const ContactPage()),
        ),
        GoRoute(
          path: AppRoutes.adminProductForm,
          builder: (context, state) => _guarded(
            AdminProductFormPage(
              product: state.extra is ProductEntity
                  ? state.extra! as ProductEntity
                  : null,
            ),
            fallback: AppRoutes.admin,
          ),
        ),
        GoRoute(
          path: AppRoutes.adminProducts,
          builder: (context, state) => const AdminPage(initialTabIndex: 1),
        ),
        GoRoute(
          path: AppRoutes.adminCategories,
          builder: (context, state) => const AdminPage(initialTabIndex: 2),
        ),
        GoRoute(
          path: AppRoutes.adminOrders,
          builder: (context, state) => AdminPage(
            initialTabIndex: 3,
            initialQuery: state.uri.queryParameters['q'],
          ),
        ),
        GoRoute(
          path: '/admin/products/:productId/addons',
          builder: (context, state) {
            final product = state.extra;
            return _guarded(
              AdminProductAddonsPage(
                productId: state.pathParameters['productId'] ?? '',
                productName: product is ProductEntity ? product.nameAr : '',
              ),
              fallback: AppRoutes.admin,
            );
          },
        ),
        GoRoute(
          path: '/admin/products/:productId/options',
          builder: (context, state) {
            final product = state.extra;
            return _guarded(
              AdminProductOptionsPage(
                productId: state.pathParameters['productId'] ?? '',
                productName: product is ProductEntity ? product.nameAr : '',
              ),
              fallback: AppRoutes.admin,
            );
          },
        ),
        GoRoute(
          path: '/admin/products/:productId/variants',
          builder: (context, state) {
            final product = state.extra;
            return _guarded(
              AdminProductVariantsPage(
                productId: state.pathParameters['productId'] ?? '',
                productName: product is ProductEntity ? product.nameAr : '',
              ),
              fallback: AppRoutes.admin,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.adminManualOrder,
          builder: (context, state) =>
              _guarded(const AdminManualOrderPage(), fallback: AppRoutes.admin),
        ),
        GoRoute(
          path: AppRoutes.adminOrderDetail,
          builder: (context, state) => AdminPage(
            initialTabIndex: 3,
            selectedOrderId: state.pathParameters['orderId'],
          ),
        ),
        GoRoute(
          path: AppRoutes.adminCustomers,
          builder: (context, state) => const AdminPage(initialTabIndex: 4),
        ),
        GoRoute(
          path: AppRoutes.adminInventory,
          builder: (context, state) => const AdminPage(initialTabIndex: 5),
        ),
        GoRoute(
          path: AppRoutes.adminDelivery,
          builder: (context, state) => const AdminPage(initialTabIndex: 6),
        ),
        GoRoute(
          path: AppRoutes.adminBespokeOrders,
          builder: (context, state) => const AdminPage(initialTabIndex: 7),
        ),
        GoRoute(
          path: AppRoutes.adminReports,
          builder: (context, state) => const AdminPage(initialTabIndex: 8),
        ),
        GoRoute(
          path: AppRoutes.adminSettings,
          builder: (context, state) => const AdminPage(initialTabIndex: 9),
        ),
        GoRoute(
          path: AppRoutes.adminMedia,
          builder: (context, state) => const AdminPage(initialTabIndex: 10),
        ),
        GoRoute(
          path: AppRoutes.adminFlowerTypes,
          builder: (context, state) => const AdminPage(initialTabIndex: 11),
        ),
        GoRoute(
          path: AppRoutes.adminContent,
          builder: (context, state) => const AdminPage(initialTabIndex: 12),
        ),
        GoRoute(
          path: AppRoutes.adminNotificationTemplates,
          builder: (context, state) => const AdminPage(initialTabIndex: 13),
        ),
        GoRoute(
          path: AppRoutes.adminStoreSettings,
          builder: (context, state) => const AdminPage(initialTabIndex: 14),
        ),
        GoRoute(
          path: AppRoutes.adminManualNotifications,
          builder: (context, state) => const AdminPage(initialTabIndex: 15),
        ),
        GoRoute(
          path: AppRoutes.admin,
          builder: (context, state) => const AdminPage(),
        ),
      ],
    );
  }

  late final GoRouter _router;
  GoRouter get router => _router;

  String? _redirect(BuildContext context, GoRouterState state) {
    final path = state.uri.path;
    final auth = sl<AuthCubit>().state;
    final requiresLogin =
        path.startsWith(AppRoutes.checkout) ||
        path.startsWith(AppRoutes.addresses) ||
        path.startsWith(AppRoutes.addressForm) ||
        path.startsWith(AppRoutes.orderHistory) ||
        path.startsWith('/order/') ||
        path.startsWith('/order-confirmation') ||
        path.startsWith(AppRoutes.favorites) ||
        path.startsWith(AppRoutes.wishlist) ||
        path.startsWith(AppRoutes.notifications) ||
        path.startsWith(AppRoutes.admin);

    String? safeReturn(String? value) =>
        value != null && value.startsWith('/') && !value.startsWith('//')
        ? value
        : null;

    // Admins belong in the control room, never on the customer auth screens.
    if (auth.isAdmin &&
        (path == AppRoutes.login ||
            path == AppRoutes.signIn ||
            path == AppRoutes.register)) {
      return AppRoutes.admin;
    }
    // A session without a profile has no trustworthy role: stop safely.
    if (auth.status == AuthStatus.profileMissing && path != '/account-issue') {
      return '/account-issue';
    }
    if (path == '/account-issue' && auth.status != AuthStatus.profileMissing) {
      return AppRoutes.home;
    }
    if (requiresLogin && auth.status == AuthStatus.unauthenticated) {
      final then = Uri.encodeComponent(state.uri.toString());
      return '${AppRoutes.login}?then=$then';
    }
    if (path.startsWith(AppRoutes.admin) &&
        auth.isAuthenticated &&
        !auth.isAdmin) {
      return AppRoutes.home;
    }
    if ((path == AppRoutes.login ||
            path == AppRoutes.signIn ||
            path == AppRoutes.register) &&
        auth.isAuthenticated) {
      return safeReturn(state.uri.queryParameters['then']) ?? AppRoutes.home;
    }
    return null;
  }
}

/// Bridges [AuthCubit] state changes to GoRouter's `refreshListenable`.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(AuthCubit cubit) {
    _subscription = cubit.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
