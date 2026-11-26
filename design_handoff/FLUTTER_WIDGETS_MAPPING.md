web application/stitch/projects/15703574319482901954/screens/148edfc4c2f34d6087c124e0a9c36e96
# Love Flowers (زهور الحب) — Flutter & Web Dart Widgets Architecture & Implementation Spec
**Target Framework:** Flutter (iOS, Android & Responsive Web)  
**State Management:** Flutter BLoC / Cubit  
**Dependency Injection:** `get_it` / `injectable`  
**Routing:** `go_router`  
**Architecture:** Clean Architecture (Presentation, Domain, Data)  
**Design Tokens / Theme:** Botanical Atelier (`{{DATA:DESIGN_SYSTEM:DESIGN_SYSTEM_1}}`)  

---

## 1. Global Architecture, Theme & Core Foundations

### 1.1 Directory Structure
```
lib/
├── core/
│   ├── di/injection_container.dart
│   ├── network/supabase_client.dart
│   ├── router/app_router.dart
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_typography.dart
│   │   ├── app_theme.dart
│   │   └── app_dimens.dart
│   ├── constants/asset_constants.dart
│   └── utils/currency_formatter.dart (Strict: Whole EGP integers only)
├── features/
│   ├── auth/ (splash, onboarding, sign_in, register, forgot_pw, reset_pw, otp)
│   ├── home/ (dashboard, banner, florist_picks)
│   ├── catalog/ (categories, search, filter, product_details)
│   ├── bespoke/ (builder, stem_selector, vase_picker, gift_card)
│   ├── cart/ (cart_page, order_summary)
│   ├── checkout/ (checkout_page, delivery_window, cod_confirmation)
│   ├── orders/ (order_history, customer_order_details, tracking)
│   ├── profile/ (profile_overview, address_book, add_edit_address)
│   ├── wishlist/ (favorites_page)
│   └── admin/ (dashboard_overview, orders_mgmt, order_detail_admin, products_mgmt, add_edit_product, flower_stock, bespoke_orders)
```

### 1.2 Core Theme & Color Tokens (`lib/core/theme/app_colors.dart`)
```dart
import 'package:flutter/material.dart';

class AppColors {
  // Primary Botanical Palette
  static const Color primary = Color(0xFF354B3D);        // Deep Forest Green
  static const Color primaryDark = Color(0xFF1B3024);    // Dark Botanical Slate
  static const Color primaryDeep = Color(0xFF0F1C15);    // Near-Black Botanical
  
  // Surfaces & Backgrounds
  static const Color surface = Color(0xFFFBF9F4);        // Warm Botanical Cream
  static const Color surfaceLow = Color(0xFFF5F3EE);     // Container Low / Neutral Card
  static const Color surfaceWhite = Color(0xFFFFFFFF);   // Pure White Card Fill
  static const Color surfaceDim = Color(0xFFDBDAD5);     // Dividers & Disabled Borders
  
  // Champagne Metallic Gold
  static const Color gold = Color(0xFFD4AF37);           // Luxury Accent Gold
  static const Color goldLight = Color(0xFFFCEFD2);      // Gold Gradient Highlight
  static const Color goldDark = Color(0xFF9E762F);       // Gold Text / Shadow
  
  // Text Colors
  static const Color textPrimary = Color(0xFF1B3024);    // High contrast readable headline
  static const Color textSecondary = Color(0xFF4D6153);  // Subtitles & Body
  static const Color textMuted = Color(0xFF8A9A8D);      // Placeholders & Captions
  
  // Order Status Accents
  static const Color statusPending = Color(0xFFE0A96D);    // Warm Amber (Preparing)
  static const Color statusConfirmed = Color(0xFF2A6F97);  // Soft Cerulean
  static const Color statusReady = Color(0xFF2D6A4F);      // Forest Emerald
  static const Color statusDelivering = Color(0xFF1B4965); // Chilled Transit
  static const Color statusAlert = Color(0xFFB93838);      // Crimson Out-of-Stock
}
```

### 1.3 Routing Contracts (`lib/core/router/app_router.dart`)
```dart
// Route names adhering to GoRouter
class AppRoutes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const otpVerify = '/otp-verify';
  
  // Mobile Bottom Navigation Shell Branches
  static const home = '/home';
  static const categories = '/categories';
  static const search = '/search';
  static const wishlist = '/wishlist';
  static const profile = '/profile';
  
  // Mobile Stack Pages
  static const productDetails = '/product/:id';
  static const bespokeBuilder = '/bespoke-builder';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const orderConfirmation = '/order-confirmation/:orderId';
  static const addressBook = '/addresses';
  static const addEditAddress = '/address-form';
  static const orderHistory = '/orders';
  static const orderDetails = '/order/:orderId';
  
  // Admin Web Dashboard Routes
  static const adminOverview = '/admin';
  static const adminOrders = '/admin/orders';
  static const adminOrderDetail = '/admin/orders/:orderId';
  static const adminProducts = '/admin/products';
  static const adminProductForm = '/admin/products/form';
  static const adminFlowerStock = '/admin/flower-stock';
  static const adminBespokeOrders = '/admin/bespoke-orders';
}
```

---

## 2. Customer Mobile App Screen Specifications (Flutter)

### Screen 1: Splash Screen
- **Screen Name:** `SplashScreen` (`{{DATA:SCREEN:SCREEN_24}}`)
- **File Path:** `lib/features/auth/presentation/pages/splash_screen.dart`
- **Cubit / Bloc:** `AuthCubit` (checks Supabase session `supabase.auth.currentSession`)
- **Route:** `AppRoutes.splash` (`/`)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.primaryDark)
  └── Stack
      ├── Positioned.fill -> RadialGradientBackground
      └── Center
          └── Column (mainAxisSize: MainAxisSize.min)
              ├── SvgPicture.asset('assets/icons/app_icon.svg', width: 140, height: 140)
              ├── const SizedBox(height: 24)
              ├── Text('زهور الحب', style: AppTypography.displayLarge.copyWith(color: AppColors.surface))
              ├── Text('LOVE FLOWERS ATELIER', style: AppTypography.captionGold)
              ├── const SizedBox(height: 48)
              └── BotanicalCircularProgressIndicator(color: AppColors.gold)
  ```
- **Navigation:** Next -> if authenticated `AppRoutes.home`, else `AppRoutes.welcome`.
- **Assets / Fonts:** `'assets/icons/app_icon.svg'`, Font: `Plus Jakarta Sans`, `Cairo`.
- **Responsive / RTL:** Centered, safe-area padded. Directionality: RTL.
- **Supabase Dependencies:** `supabase.auth.currentSession`.

---

### Screen 2: Welcome / Onboarding Screen
- **Screen Name:** `WelcomeScreen` (`{{DATA:SCREEN:SCREEN_22}}`)
- **File Path:** `lib/features/auth/presentation/pages/welcome_screen.dart`
- **Cubit:** `AuthCubit`
- **Route:** `AppRoutes.welcome` (`/welcome`)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.surface)
  └── SafeArea
      └── Padding(padding: EdgeInsets.symmetric(horizontal: 20))
          └── Column
              ├── TopBrandHeader(logoSvg: 'assets/logos/logo_light.svg')
              ├── const Spacer()
              ├── BotanicalValuePropsCarousel (Fresh cut, 16°C Chilled Transit, 100% COD Guarantee)
              ├── const Spacer()
              ├── PrimaryBotanicalButton(title: 'تسجيل الدخول', onPressed: () => context.push(AppRoutes.signIn))
              ├── const SizedBox(height: 12)
              ├── SecondaryOutlineButton(title: 'إنشاء حساب جديد', onPressed: () => context.push(AppRoutes.register))
              ├── const SizedBox(height: 16)
              └── TextButton(title: 'التصفح كزائر', onPressed: () => context.go(AppRoutes.home))
  ```
- **Navigation:** Buttons to `AppRoutes.signIn`, `AppRoutes.register`, or `AppRoutes.home`.
- **Assets / Fonts:** `assets/logos/logo_light.svg`, Lucide/Phosphor botanical icons.
- **Responsive / RTL:** RTL default.

---

### Screen 3: Sign In Screen
- **Screen Name:** `SignInScreen` (`{{DATA:SCREEN:SCREEN_34}}`)
- **File Path:** `lib/features/auth/presentation/pages/sign_in_screen.dart`
- **Cubit:** `SignInCubit`
- **Route:** `AppRoutes.signIn` (`/sign-in`)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.surface)
  └── SingleChildScrollView
      └── Padding(padding: 24)
          └── Form
              ├── CustomAppBar(leading: BackButton())
              ├── ScreenHeaderTitle(title: 'تسجيل الدخول', subtitle: 'أهلاً بك مجدداً في بوتيك زهور الحب')
              ├── BotanicalTextFormField(label: 'رقم الهاتف أو البريد الإلكتروني', controller: identifierController)
              ├── PasswordTextFormField(label: 'كلمة المرور', controller: passwordController)
              ├── Align(alignment: Alignment.centerLeft, child: TextButton('نسيت كلمة المرور؟', onTap: () => context.push(AppRoutes.forgotPassword)))
              ├── const SizedBox(height: 24)
              ├── PrimaryBotanicalButton(title: 'دخول', isLoading: state.isLoading, onPressed: () => cubit.signIn())
              └── FooterPromptLink(text: 'ليس لديك حساب؟', actionText: 'إنشاء حساب جديد', onTap: () => context.push(AppRoutes.register))
  ```
- **Navigation:** Next -> `AppRoutes.home`, `AppRoutes.forgotPassword`, `AppRoutes.register`.
- **Supabase Dependencies:** `supabase.auth.signInWithPassword(phone/email, password)`.

---

### Screen 4: Create Account Screen
- **Screen Name:** `RegisterScreen` (`{{DATA:SCREEN:SCREEN_36}}`)
- **File Path:** `lib/features/auth/presentation/pages/register_screen.dart`
- **Cubit:** `RegisterCubit`
- **Route:** `AppRoutes.register` (`/register`)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.surface)
  └── SingleChildScrollView
      └── Form
          ├── ScreenHeaderTitle(title: 'إنشاء حساب جديد', subtitle: 'انضم لبوتيك زهور الحب لتجربة تسوق راقية')
          ├── Row(children: [Expanded(BotanicalTextFormField(label: 'الاسم الأول')), Expanded(BotanicalTextFormField(label: 'اسم العائلة'))])
          ├── BotanicalTextFormField(label: 'رقم الهاتف (مصر +20)', keyboardType: TextInputType.phone)
          ├── BotanicalTextFormField(label: 'البريد الإلكتروني', keyboardType: TextInputType.emailAddress)
          ├── PasswordTextFormField(label: 'كلمة المرور', helperText: '8 خانات على الأقل')
          ├── TermsAndConditionsCheckbox(value: isAgreed, onChanged: ...)
          └── PrimaryBotanicalButton(title: 'إنشاء الحساب', onPressed: () => cubit.register())
  ```
- **Navigation:** Next -> `AppRoutes.otpVerify`.
- **Supabase Dependencies:** `supabase.auth.signUp(email, password, data: {...})`.

---

### Screen 5: Forgot Password Screen
- **Screen Name:** `ForgotPasswordScreen` (`{{DATA:SCREEN:SCREEN_32}}`)
- **File Path:** `lib/features/auth/presentation/pages/forgot_password_screen.dart`
- **Cubit:** `PasswordRecoveryCubit`
- **Route:** `AppRoutes.forgotPassword`
- **Widget Hierarchy:**
  ```dart
  Scaffold -> Form -> Column(
    HeaderIcon(Icon(Icons.lock_reset, color: AppColors.gold)),
    ScreenHeaderTitle(title: 'استعادة كلمة المرور', subtitle: 'أدخل رقم هاتفك أو بريدك المسجل لإرسال رمز التحقق'),
    BotanicalTextFormField(label: 'رقم الهاتف أو البريد'),
    PrimaryBotanicalButton(title: 'إرسال رمز التحقق', onPressed: () => context.push(AppRoutes.otpVerify))
  )
  ```
- **Supabase Dependencies:** `supabase.auth.resetPasswordForEmail(email)`.

---

### Screen 6: OTP Verification Screen
- **Screen Name:** `OtpVerificationScreen` (`{{DATA:SCREEN:SCREEN_28}}`)
- **File Path:** `lib/features/auth/presentation/pages/otp_verification_screen.dart`
- **Cubit:** `OtpVerificationCubit`
- **Route:** `AppRoutes.otpVerify`
- **Widget Hierarchy:**
  ```dart
  Scaffold -> Column(
    ScreenHeaderTitle(title: 'تأكيد الحساب', subtitle: 'تم إرسال كود مكوّن من 4 أرقام إلى هاتفك'),
    PinCodeTextField(length: 4, shape: PinCodeFieldShape.box, borderRadius: BorderRadius.circular(8)),
    ResendTimerWidget(secondsRemaining: 45, onResend: () => cubit.resendOtp()),
    PrimaryBotanicalButton(title: 'تأكيد الرمز', onPressed: () => context.push(AppRoutes.resetPassword))
  )
  ```
- **Supabase Dependencies:** `supabase.auth.verifyOTP(token, type: OtpType.sms/recovery)`.

---

### Screen 7: Reset Password Screen
- **Screen Name:** `ResetPasswordScreen` (`{{DATA:SCREEN:SCREEN_30}}`)
- **File Path:** `lib/features/auth/presentation/pages/reset_password_screen.dart`
- **Cubit:** `PasswordRecoveryCubit`
- **Route:** `AppRoutes.resetPassword`
- **Widget Hierarchy:**
  ```dart
  Scaffold -> Form(
    ScreenHeaderTitle(title: 'إعادة تعيين كلمة المرور', subtitle: 'أنشئ كلمة مرور جديدة قوية'),
    PasswordTextFormField(label: 'كلمة المرور الجديدة'),
    PasswordTextFormField(label: 'تأكيد كلمة المرور'),
    PrimaryBotanicalButton(title: 'تحديث كلمة المرور والدخول', onPressed: () => context.go(AppRoutes.home))
  )
  ```
- **Supabase Dependencies:** `supabase.auth.updateUser(UserAttributes(password: newPassword))`.

---

### Screen 8: Home Dashboard Tab
- **Screen Name:** `HomeDashboardScreen` (`{{DATA:SCREEN:SCREEN_60}}`)
- **File Path:** `lib/features/home/presentation/pages/home_dashboard_screen.dart`
- **Cubit:** `HomeCubit` (loads featured products, active promotions)
- **Route:** `AppRoutes.home` (Tab 1)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.surface)
  └── CustomScrollView
      ├── SliverToBoxAdapter -> HomeBotanicalTopBar (Logo: 'assets/logos/logo_light.svg', SearchBarTrigger, CartBadge)
      ├── SliverToBoxAdapter -> BespokeBuilderHeroBanner (CTA: 'اصنع باقتك بنفسك', onTap: () => context.push(AppRoutes.bespokeBuilder))
      ├── SliverToBoxAdapter -> CategoryHorizontalScrollList(categories: state.categories)
      ├── SliverToBoxAdapter -> SectionTitleWithAction(title: 'مختارات المنسق المميزة (Florist Picks)')
      ├── SliverGrid -> ProductCardGrid(products: state.featuredProducts)
      └── SliverToBoxAdapter -> ChilledTransitGuaranteeCard (16°C Refrigerated Delivery assurance)
  ```
- **Reusable Components:** `ProductCardWidget`, `BespokeBannerWidget`, `CategoryChipWidget`.
- **Supabase Dependencies:** 
  - Table: `products` (`select * from products where is_active = true limit 10`)
  - Storage: `storage.from('product-images')`

---

### Screen 9: Categories Tab
- **Screen Name:** `CategoriesScreen` (`{{DATA:SCREEN:SCREEN_52}}`)
- **File Path:** `lib/features/catalog/presentation/pages/categories_screen.dart`
- **Cubit:** `CategoriesCubit`
- **Route:** `AppRoutes.categories` (Tab 2)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.surface)
  └── CustomScrollView
      ├── SliverAppBar(title: Text('الأقسام والتصنيفات'))
      └── SliverPadding(padding: 16)
          └── SliverGrid.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                CategoryLargeCard(title: 'صناديق المخمل الملكية', count: '14 باقة', imageUrl: '...'),
                CategoryLargeCard(title: 'فازات الأوركيد الإيطالية', count: '8 تنسيقات', imageUrl: '...'),
                CategoryLargeCard(title: 'باقات المناسبات والخطوبة', count: '12 باقة', imageUrl: '...'),
                CategoryLargeCard(title: 'المجفف والفاخر الدائم', count: '6 تصاميم', imageUrl: '...')
              ]
          )
  ```
- **Navigation:** Next -> `AppRoutes.search` with `category_id` query param.
- **Supabase Dependencies:** `categories` table.

---

### Screen 10: Search & Live Results Screen
- **Screen Name:** `SearchScreen` (`{{DATA:SCREEN:SCREEN_50}}`)
- **File Path:** `lib/features/catalog/presentation/pages/search_screen.dart`
- **Cubit:** `SearchCubit`
- **Route:** `AppRoutes.search`
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── Column
      ├── SearchBarWithFilterTrigger(
          controller: searchController,
          onFilterTap: () => showModalBottomSheet(context: context, builder: (_) => const FilterBottomSheet())
      )
      ├── ActiveFilterChipsRow()
      └── Expanded
          └── BlocBuilder<SearchCubit, SearchState>(
              builder: (context, state) {
                if (state.isEmpty) return const SearchEmptyStateWidget();
                return ListView.separated(
                  itemCount: state.results.length,
                  itemBuilder: (ctx, idx) => ProductListItemTile(product: state.results[idx])
                );
              }
          )
  ```
- **Supabase Dependencies:** `products` (full-text search on `name` & `description`).

---

### Screen 11: Product Filter Bottom Sheet
- **Screen Name:** `FilterBottomSheet` (`{{DATA:SCREEN:SCREEN_48}}` / `{{DATA:SCREEN:SCREEN_26}}`)
- **File Path:** `lib/features/catalog/presentation/widgets/filter_bottom_sheet.dart`
- **Cubit:** `SearchCubit` / `FilterCubit`
- **Widget Hierarchy:**
  ```dart
  BotanicalModalBottomSheet (shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))))
  └── Column(mainAxisSize: MainAxisSize.min)
      ├── SheetHeader(title: 'فلترة وترشيح النتائج', onReset: () => cubit.reset())
      ├── PriceRangeSlider(min: 300, max: 5000, divisions: 47, currentRange: state.priceRange)
      ├── FilterChipGroup(label: 'نوع الزهرة الأساسية', chips: ['جوري هولندي', 'بيوني', 'أوركيد', 'توليب'])
      ├── SwitchListTile(title: 'التسليم الفوري اليوم (قاهرة / جيزة)', value: state.sameDayOnly)
      └── PrimaryBotanicalButton(title: 'عرض النتائج (12 باقة)', onPressed: () => Navigator.pop(context))
  ```

---

### Screen 12: Wishlist / Favorites Tab
- **Screen Name:** `FavoritesScreen` (`{{DATA:SCREEN:SCREEN_20}}`)
- **File Path:** `lib/features/wishlist/presentation/pages/favorites_screen.dart`
- **Cubit:** `WishlistCubit`
- **Route:** `AppRoutes.wishlist` (Tab 3)
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── BlocBuilder<WishlistCubit, WishlistState>(
      builder: (context, state) {
        if (state.items.isEmpty) return const WishlistEmptyStateWidget();
        return GridView.builder(
          padding: EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.7),
          itemCount: state.items.length,
          itemBuilder: (ctx, i) => WishlistProductCard(
            product: state.items[i],
            onMoveToCart: () => cubit.moveToCart(state.items[i]),
            onRemove: () => cubit.remove(state.items[i].id)
          )
        );
      }
  )
  ```
- **Supabase Dependencies:** `user_favorites` table or local storage cache.

---

### Screen 13: Product Details Screen
- **Screen Name:** `ProductDetailsScreen` (`{{DATA:SCREEN:SCREEN_68}}`)
- **File Path:** `lib/features/catalog/presentation/pages/product_details_screen.dart`
- **Cubit:** `ProductDetailsCubit`
- **Route:** `AppRoutes.productDetails` (`/product/:id`)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.surface)
  ├── CustomScrollView
  │   ├── SliverAppBar(expandedHeight: 380, flexibleSpace: ProductImageCarousel(images: state.images))
  │   └── SliverList(delegate: SliverChildListDelegate([
  │       ProductTitleAndPriceRow(title: state.product.nameAr, priceEgp: state.product.price),
  │       BotanicalDivider(),
  │       SizeSelectorWidget(sizes: ['كلاسيكي (24 وردة)', 'ملكي فاخر (50 وردة)']),
  │       ColorBoxSelector(colors: [Color(0xFF1B3024), Color(0xFF000000), Color(0xFFF5F3EE)]),
  │       GiftWrapOptionsSection(),
  │       FloristCareInstructionCard(temperature: '16°C - 20°C', waterSchedule: 'يومياً')
  │   ]))
  └── BottomStickyBar
      ├── QuantityStepper(value: state.qty, onChanged: ...)
      └── PrimaryBotanicalButton(title: 'إضافة إلى السلة • ${state.totalPrice} ج.م', onPressed: () => cubit.addToCart())
  ```
- **Rules:** Currency displayed as integer EGP only (e.g. `1450 ج.م`).
- **Supabase Dependencies:** `products`, `product_variants`, `storage.from('product-images')`.

---

### Screen 14: Bespoke Customizer Builder Screen
- **Screen Name:** `BespokeBuilderScreen` (`{{DATA:SCREEN:SCREEN_66}}`)
- **File Path:** `lib/features/bespoke/presentation/pages/bespoke_builder_screen.dart`
- **Cubit:** `BespokeBuilderCubit`
- **Route:** `AppRoutes.bespokeBuilder`
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── Column
      ├── BespokeStepProgressIndicator(currentStep: state.currentStep) // 1. Base, 2. Stems, 3. Card
      ├── Expanded
      │   └── PageView(
      │       controller: pageController,
      │       children: [
      │         // Step 1: Base Selection
      │         BaseContainerPicker(bases: ['صندوق مخملي دائري', 'فازة زجاجية إيطالية', 'قاعدة فخارية يدوية']),
      │         // Step 2: Fresh Botanical Stem Counter
      │         StemSelectionList(
      │           stems: state.availableStems, // Dutch Rose, Peony, Orchid, Eucalyptus
      │           onStemCountChanged: (stem, count) => cubit.updateStemCount(stem, count)
      │         ),
      │         // Step 3: Calligraphy Gift Card
      │         CalligraphyCardCustomizer(
      │           messageController: noteController,
      │           cardStyle: state.selectedCardStyle,
      │           charLimit: 200
      │         )
      │       ]
      │   )
      └── BespokeStickyFooter(
          stemCount: state.totalStems,
          calculatedTotalEgp: state.totalPrice, // e.g. 2150 ج.م (Strictly whole number)
          onNext: () => cubit.nextStep(),
          onFinish: () => cubit.addCustomBouquetToCart()
      )
  ```
- **Supabase Dependencies:** `flower_stems` (for active live stems & unit prices), `cart`.

---

### Screen 15: Shopping Cart Screen
- **Screen Name:** `CartScreen` (`{{DATA:SCREEN:SCREEN_58}}`)
- **File Path:** `lib/features/cart/presentation/pages/cart_screen.dart`
- **Cubit:** `CartCubit`
- **Route:** `AppRoutes.cart`
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── Column
      ├── Expanded
      │   └── ListView.builder(
      │       itemCount: state.cartItems.length,
      │       itemBuilder: (ctx, i) => CartItemTile(
      │         item: state.cartItems[i],
      │         onQtyChanged: (q) => cubit.updateQty(state.cartItems[i].id, q),
      │         onRemove: () => cubit.removeItem(state.cartItems[i].id)
      │       )
      │   )
      ├── PromoCodeInputBar(controller: promoController, onApply: () => cubit.applyPromo())
      └── CartSummaryOrderCard(
          subtotal: state.subtotalEgp,
          deliveryFee: state.deliveryFeeEgp,
          discount: state.discountEgp,
          grandTotal: state.grandTotalEgp,
          onCheckout: () => context.push(AppRoutes.checkout)
      )
  ```
- **Supabase Dependencies:** `cart_items`, `products`.

---

### Screen 16: Checkout (Cash on Delivery) Screen
- **Screen Name:** `CheckoutScreen` (`{{DATA:SCREEN:SCREEN_56}}`)
- **File Path:** `lib/features/checkout/presentation/pages/checkout_screen.dart`
- **Cubit:** `CheckoutCubit`
- **Route:** `AppRoutes.checkout`
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── SingleChildScrollView(padding: 16)
      └── Column
          ├── SectionHeader(title: 'عنوان التوصيل')
          ├── AddressSelectorCard(selectedAddress: state.defaultAddress, onChangeAddress: () => context.push(AppRoutes.addressBook))
          ├── SectionHeader(title: 'نافذة موعد التسليم')
          ├── DeliveryWindowSelector(windows: ['اليوم 05:00 م - 08:00 م', 'غداً 01:00 م - 04:00 م'])
          ├── SectionHeader(title: 'طريقة الدفع المعتمدة')
          ├── PaymentMethodTile(
              title: 'الدفع نقداً عند الاستلام (COD)',
              subtitle: 'ادفع للمندوب عند وصول باقة الأزهار المبردة',
              icon: Icons.payments_outlined,
              isSelected: true
          )
          ├── OrderNotesInputField(hint: 'ملاحظات إضافية للمندوب أو المنسق...')
          └── PrimaryBotanicalButton(
              title: 'تأكيد الطلب (${state.totalEgp} ج.م)',
              onPressed: () => cubit.placeOrderCod()
          )
  ```
- **Rules:** Strictly COD payment method (`payment_method: 'cod'`). No credit card or third party SDKs.
- **Supabase Dependencies:** `orders` (insert order), `order_items`.

---

### Screen 17: Order Confirmation Screen
- **Screen Name:** `OrderConfirmationScreen` (`{{DATA:SCREEN:SCREEN_54}}`)
- **File Path:** `lib/features/checkout/presentation/pages/order_confirmation_screen.dart`
- **Cubit:** `OrderConfirmationCubit`
- **Route:** `AppRoutes.orderConfirmation` (`/order-confirmation/:orderId`)
- **Widget Hierarchy:**
  ```dart
  Scaffold (backgroundColor: AppColors.surface)
  └── Center
      └── Padding(padding: 24)
          └── Column(mainAxisSize: MainAxisSize.min)
              ├── AnimatedSuccessBotanicalCrest(icon: Icons.check_circle, color: AppColors.primary)
              ├── Text('تم استلام طلبك بنجاح!', style: AppTypography.headlineLarge)
              ├── Text('رقم الطلب: #${state.orderNumber}', style: AppTypography.titleMediumBold)
              ├── Text('الاستلام المتوقع: ${state.deliveryWindow}', style: AppTypography.bodyMedium)
              ├── const SizedBox(height: 32)
              ├── PrimaryBotanicalButton(title: 'متابعة حالة الطلب', onPressed: () => context.go('${AppRoutes.orderDetails}/${state.orderId}'))
              ├── const SizedBox(height: 12)
              └── SecondaryOutlineButton(title: 'العودة للرئيسية', onPressed: () => context.go(AppRoutes.home))
  ```

---

### Screen 18: Profile Tab Screen
- **Screen Name:** `ProfileScreen` (`{{DATA:SCREEN:SCREEN_46}}`)
- **File Path:** `lib/features/profile/presentation/pages/profile_screen.dart`
- **Cubit:** `ProfileCubit`
- **Route:** `AppRoutes.profile` (Tab 4)
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── ListView
      ├── UserProfileHeaderTile(name: state.user.fullName, phone: state.user.phone, avatarUrl: state.user.avatarUrl)
      ├── ProfileNavigationGroup(items: [
          ProfileNavTile(icon: Icons.history, title: 'سجل الطلبات', onTap: () => context.push(AppRoutes.orderHistory)),
          ProfileNavTile(icon: Icons.location_on_outlined, title: 'دفتر العناوين المحفوظة', onTap: () => context.push(AppRoutes.addressBook)),
          ProfileNavTile(icon: Icons.notifications_none, title: 'إشعارات التوصيل والتنسيق'),
          ProfileNavTile(icon: Icons.help_outline, title: 'مساعدة وخدمة العملاء (WhatsApp)')
      ])
      └── SignOutTileButton(onTap: () => cubit.signOut())
  ```
- **Supabase Dependencies:** `profiles`, `supabase.auth.signOut()`.

---

### Screen 19: Saved Address Book Screen
- **Screen Name:** `AddressBookScreen` (`{{DATA:SCREEN:SCREEN_44}}`)
- **File Path:** `lib/features/profile/presentation/pages/address_book_screen.dart`
- **Cubit:** `AddressCubit`
- **Route:** `AppRoutes.addressBook`
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── ScaffoldBody
      ├── ListView.builder(
          itemCount: state.addresses.length,
          itemBuilder: (ctx, i) => AddressCard(
            address: state.addresses[i],
            isDefault: state.addresses[i].isDefault,
            onSelect: () => cubit.setDefault(state.addresses[i].id),
            onEdit: () => context.push('${AppRoutes.addEditAddress}?id=${state.addresses[i].id}'),
            onDelete: () => cubit.deleteAddress(state.addresses[i].id)
          )
      )
      └── BottomFloatingButton(title: 'إضافة عنوان جديد +', onPressed: () => context.push(AppRoutes.addEditAddress))
  ```
- **Supabase Dependencies:** `user_addresses`.

---

### Screen 20: Add / Edit Address Screen
- **Screen Name:** `AddEditAddressScreen` (`{{DATA:SCREEN:SCREEN_42}}`)
- **File Path:** `lib/features/profile/presentation/pages/add_edit_address_screen.dart`
- **Cubit:** `AddEditAddressCubit`
- **Route:** `AppRoutes.addEditAddress`
- **Widget Hierarchy:**
  ```dart
  Scaffold -> Form(
    DropdownButtonFormField(label: 'المدينة / المحافظة', items: ['القاهرة', 'الجيزة']),
    DropdownButtonFormField(label: 'الحي / المنطقة', items: ['المعادي', 'الزمالك', 'التجمع الخامس', 'الشيخ زايد', 'مصر الجديدة']),
    BotanicalTextFormField(label: 'اسم الشارع'),
    Row(children: [Expanded(BotanicalTextFormField(label: 'رقم البناية')), Expanded(BotanicalTextFormField(label: 'رقم الطابق / الشقة'))]),
    BotanicalTextFormField(label: 'علامة مميزة (أقرب معلم)'),
    SwitchListTile(title: 'تعيين كعنوان رئيسي للتوصيل', value: state.isDefault),
    PrimaryBotanicalButton(title: 'حفظ العنوان', onPressed: () => cubit.saveAddress())
  )
  ```
- **Supabase Dependencies:** `user_addresses` (insert / update).

---

### Screen 21: Order History Screen
- **Screen Name:** `OrderHistoryScreen` (`{{DATA:SCREEN:SCREEN_40}}`)
- **File Path:** `lib/features/orders/presentation/pages/order_history_screen.dart`
- **Cubit:** `OrderHistoryCubit`
- **Route:** `AppRoutes.orderHistory`
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── BlocBuilder<OrderHistoryCubit, OrderHistoryState>(
      builder: (context, state) {
        if (state.orders.isEmpty) return const NoOrdersEmptyWidget();
        return ListView.builder(
          itemCount: state.orders.length,
          itemBuilder: (ctx, i) => OrderHistoryCard(
            order: state.orders[i],
            onTap: () => context.push('${AppRoutes.orderDetails}/${state.orders[i].id}'),
            onReorder: () => cubit.reorder(state.orders[i].id)
          )
        );
      }
  )
  ```
- **Supabase Dependencies:** `orders` (`where user_id = auth.uid() order by created_at desc`).

---

### Screen 22: Order Details (Customer View) Screen
- **Screen Name:** `CustomerOrderDetailsScreen` (`{{DATA:SCREEN:SCREEN_38}}`)
- **File Path:** `lib/features/orders/presentation/pages/customer_order_details_screen.dart`
- **Cubit:** `CustomerOrderDetailsCubit`
- **Route:** `AppRoutes.orderDetails` (`/order/:orderId`)
- **Widget Hierarchy:**
  ```dart
  Scaffold
  └── SingleChildScrollView
      └── Column
          ├── OrderStatusHeader(orderNumber: state.order.id, status: state.order.status)
          ├── OrderMilestoneProgressStepper(
              steps: ['تم التأكيد', 'تنسيق الباقة بالمشغل', 'في الطريق (توصيل مبرد)', 'تم التسليم'],
              currentStepIndex: state.currentStepIndex
          )
          ├── BotanicalCardPreview(cardMessage: state.order.cardMessage, fontStyle: 'Calligraphy Hand')
          ├── OrderedItemsList(items: state.order.items)
          ├── PaymentSummaryTile(paymentMethod: 'نقداً عند الاستلام (COD)', totalEgp: state.order.totalEgp)
          └── CourierContactButton(phone: state.order.courierPhone, onCall: ...)
  ```
- **Supabase Dependencies:** `orders`, `order_items`, `products`.

---

## 3. Admin & Florist Web Dashboard Screen Specifications (Flutter Web)

### Architecture of Persistent Web Shell
All 7 admin desktop screens share the persistent outer frame (`AdminWebShell`):
- Persistent Left Sidebar (`AdminSidebarWidget`, width: 260px)
- Top Navigation Bar (`AdminTopNavBarWidget`, height: 70px with branch selector, clock, profile)
- Dynamic Center Canvas (`Padding(padding: EdgeInsets.all(24), child: child)`)

---

### Screen 23: Dashboard Overview Screen
- **Screen Name:** `AdminOverviewScreen` (`{{DATA:SCREEN:SCREEN_18}}`)
- **File Path:** `lib/features/admin/presentation/pages/admin_overview_screen.dart`
- **Cubit:** `AdminOverviewCubit`
- **Route:** `AppRoutes.adminOverview`
- **Widget Hierarchy:**
  ```dart
  AdminWebShell
  └── Column
      ├── Row(children: [
          AdminKpiMetricCard(title: 'إجمالي مبيعات اليوم', value: '46,850 ج.م', delta: '+14%'),
          AdminKpiMetricCard(title: 'طلبات قيد التجهيز بالمشغل', value: '18 طلب', status: 'نشط'),
          AdminKpiMetricCard(title: 'حالة غرفة التبريد', value: '5.2° م (نطاق مثالي)', isSafe: true),
          AdminKpiMetricCard(title: 'تنبيهات نقص سيقان الزهور', value: '2 أصناف', isAlert: true)
      ])
      ├── const SizedBox(height: 24)
      ├── Row(children: [
          Expanded(flex: 3, child: HourlyOrderVolumeChartCard(data: state.hourlyData)),
          const SizedBox(width: 24),
          Expanded(flex: 2, child: FloristWorkstationStatusCard(florists: state.activeFlorists))
      ])
      └── const SizedBox(height: 24)
      └── RecentOrdersMiniTable(orders: state.recentOrders)
  ```
- **Supabase Dependencies:** `orders`, `flower_stems`, `branch_inventory`.

---

### Screen 24: Orders Management Screen
- **Screen Name:** `AdminOrdersScreen` (`{{DATA:SCREEN:SCREEN_16}}`)
- **File Path:** `lib/features/admin/presentation/pages/admin_orders_screen.dart`
- **Cubit:** `AdminOrdersCubit`
- **Route:** `AppRoutes.adminOrders`
- **Widget Hierarchy:**
  ```dart
  AdminWebShell
  └── Row
      ├── Expanded(flex: 7)
      │   └── Column
      │       ├── OrdersFilterBar(
      │           statusEnumChips: ['الكل', 'pending', 'confirmed', 'preparing', 'ready', 'out_for_delivery'],
      │           datePicker: ...
      │       )
      │       └── PaginatedDataTable2(
      │           columns: [DataColumn('كود الطلب'), DataColumn('العميل'), DataColumn('الباقة'), DataColumn('التسليم'), DataColumn('الإجمالي'), DataColumn('الحالة')],
      │           rows: state.orders.map((o) => DataRow(onSelectChanged: (_) => cubit.selectOrder(o), ...))
      │       )
      └── if (state.selectedOrder != null)
          Expanded(flex: 3, child: OrderQuickDrawer(
            order: state.selectedOrder,
            onPrintCard: () => cubit.printCardPdf(state.selectedOrder),
            onUpdateStatus: (newStatus) => cubit.updateStatusViaRpc(state.selectedOrder.id, newStatus)
          ))
  ```
- **Supabase Dependencies:** 
  - Table: `orders`
  - RPC: `admin_update_order_status(p_order_id, p_status)`

---

### Screen 25: Order Processing & Florist Recipe Detail Screen
- **Screen Name:** `AdminOrderDetailScreen` (`{{DATA:SCREEN:SCREEN_14}}`)
- **File Path:** `lib/features/admin/presentation/pages/admin_order_detail_screen.dart`
- **Cubit:** `AdminOrderDetailCubit`
- **Route:** `AppRoutes.adminOrderDetail` (`/admin/orders/:orderId`)
- **Widget Hierarchy:**
  ```dart
  AdminWebShell
  └── Row(crossAxisAlignment: CrossAxisAlignment.start)
      ├── Expanded(flex: 6)
      │   └── Column
      │       ├── OrderLifeCycleStepperCard(currentStatus: state.order.status)
      │       ├── FloristRecipeStemTable(
      │           stems: state.recipe.stems, // 8 Red Naomi roses, 4 Sarah Bernhardt peonies, etc.
      │           vaseType: state.recipe.vaseType,
      │           wrapping: state.recipe.wrapping
      │       )
      │       └── AuditLogTimeline(logs: state.order.auditLogs)
      └── Expanded(flex: 4)
          └── Column
              ├── CalligraphyCardReviewBox(
                  message: state.order.cardMessage,
                  cardPaperSpec: '350 GSM Natural Cotton Paper'
              )
              ├── RecipientAndDeliveryDetailsCard(recipient: state.order.recipient)
              └── RpcStatusUpdateControlPanel(
                  currentStatus: state.order.status,
                  onExecuteRpc: (s) => cubit.triggerStatusRpc(s)
              )
  ```
- **Supabase Dependencies:** `orders`, `order_items`, RPC `admin_update_order_status`.

---

### Screen 26: Products Catalog & Inventory Screen
- **Screen Name:** `AdminProductsScreen` (`{{DATA:SCREEN:SCREEN_12}}`)
- **File Path:** `lib/features/admin/presentation/pages/admin_products_screen.dart`
- **Cubit:** `AdminProductsCubit`
- **Route:** `AppRoutes.adminProducts`
- **Widget Hierarchy:**
  ```dart
  AdminWebShell
  └── Row
      ├── Expanded(flex: 7)
      │   └── Column
      │       ├── CatalogToolbar(
      │           searchField: ...,
      │           categoryDropdown: ...,
      │           onAddNewProduct: () => context.push(AppRoutes.adminProductForm)
      │       )
      │       └── ProductsDataTable(
      │           products: state.products,
      │           onToggleActive: (id, val) => cubit.toggleProductActive(id, val),
      │           onSelectForAdjustment: (p) => cubit.openInventoryAdjustment(p)
      │       )
      └── if (state.adjustingProduct != null)
          Expanded(flex: 3, child: QuickInventoryAdjustmentDrawer(
            product: state.adjustingProduct,
            onSaveAdjustment: (reason, amount) => cubit.saveStockAdjustment(reason, amount)
          ))
  ```
- **Supabase Dependencies:** `products`, `product_variants`, `branch_inventory`.

---

### Screen 27: Add / Edit Product Screen
- **Screen Name:** `AdminProductFormScreen` (`{{DATA:SCREEN:SCREEN_10}}`)
- **File Path:** `lib/features/admin/presentation/pages/admin_product_form_screen.dart`
- **Cubit:** `AdminProductFormCubit`
- **Route:** `AppRoutes.adminProductForm`
- **Widget Hierarchy:**
  ```dart
  AdminWebShell
  └── Row(crossAxisAlignment: CrossAxisAlignment.start)
      ├── Expanded(flex: 6)
      │   └── Form
      │       ├── BasicInfoCard(nameAr: ..., nameEn: ..., sku: ..., descAr: ..., descEn: ...)
      │       ├── PricingAndCogsCard(
      │           priceEgp: ..., // Whole EGP integer
      │           compareAtPriceEgp: ...,
      │           cogsEgp: ...,
      │           profitMarginDisplay: '43.4%'
      │       )
      │       ├── SupabaseStorageImageManager(
      │           bucket: 'product-images',
      │           heroImageUrl: state.heroImage,
      │           galleryUrls: state.gallery
      │       )
      │       └── VariantsAndCustomizationConfig(sizes: ..., boxColors: ...)
      └── Expanded(flex: 4)
          └── Column
              ├── StickySaveBar(onSave: () => cubit.saveProduct(), onCancel: () => context.pop())
              └── MobileCardLivePreview(
                  title: state.previewTitle,
                  priceEgp: state.previewPrice,
                  imageUrl: state.previewImageUrl
              )
  ```
- **Supabase Dependencies:** `products`, `product_variants`, `storage.buckets['product-images']`.

---

### Screen 28: Live Botanical Stem Stock & Cold Storage SOP Screen
- **Screen Name:** `AdminFlowerStockScreen` (`{{DATA:SCREEN:SCREEN_8}}`)
- **File Path:** `lib/features/admin/presentation/pages/admin_flower_stock_screen.dart`
- **Cubit:** `AdminFlowerStockCubit`
- **Route:** `AppRoutes.adminFlowerStock`
- **Widget Hierarchy:**
  ```dart
  AdminWebShell
  └── Column
      ├── ColdStorageSopBanner(
          standardRange: '4°م - 7°م',
          waterSchedule: 'تغيير المياه مرتين يومياً (08:00 ص / 04:00 م)',
          lastInspection: 'اليوم، 08:30 ص بواسطة نورهان كريم',
          isInformationalOnly: true // Strict rule: No fake IoT sensors
      )
      ├── FlowerStockKpiRow(
          totalStems: '1,420 ساق',
          reservedStems: '340 ساق',
          availableFreeStems: '1,080 ساق',
          lowStockAlertsCount: 2
      )
      └── StemsInventoryTable(
          stems: [
            StemRow('ورد جوري أحمر ملكي (Red Naomi)', available: 330, reserved: 120, costEgp: 35),
            StemRow('بيوني وردي فاخر (Sarah Bernhardt)', available: 20, reserved: 45, costEgp: 75, isAlert: true),
            StemRow('زهور الأوركيد البيضاء الملكية', available: 85, reserved: 25, costEgp: 90)
          ],
          onAdjustQty: (stemId) => cubit.showStemAdjustmentDialog(stemId)
      )
  ```
- **Supabase Dependencies:** `flower_stems`, `branch_flower_stock`.

---

### Screen 29: Bespoke Customizer Orders Management Screen
- **Screen Name:** `AdminBespokeOrdersScreen` (`{{DATA:SCREEN:SCREEN_6}}`)
- **File Path:** `lib/features/admin/presentation/pages/admin_bespoke_orders_screen.dart`
- **Cubit:** `AdminBespokeOrdersCubit`
- **Route:** `AppRoutes.adminBespokeOrders`
- **Widget Hierarchy:**
  ```dart
  AdminWebShell
  └── Row
      ├── Expanded(flex: 6)
      │   └── Column
      │       ├── BespokeKpiRow(activeOrders: 14, inStudioWork: 5, reservedStems: 340, avgTicketEgp: 2150)
      │       └── BespokeOrdersFilterableList(
      │           orders: state.bespokeOrders,
      │           onSelectOrder: (o) => cubit.selectBespokeOrder(o)
      │       )
      └── Expanded(flex: 4)
          └── if (state.selectedOrder != null)
              CustomBouquetRecipeInspectionPanel(
                order: state.selectedOrder,
                stemExtractionList: state.selectedOrder.stems,
                handwrittenCardText: state.selectedOrder.cardNote,
                onUpdateStatusRpc: (status) => cubit.updateStatusViaRpc(state.selectedOrder.id, status)
              )
  ```
- **Supabase Dependencies:** `orders` (where `is_bespoke = true`), `order_bespoke_items`, RPC `admin_update_order_status`.

---

## 4. Reusable Shared Botanical Components Mapping

| Component Name | File Path | Usage & Description |
| :--- | :--- | :--- |
| `PrimaryBotanicalButton` | `lib/core/components/buttons/primary_botanical_button.dart` | Forest green background (`#354B3D`), 8px border radius, gold/cream text, loading indicator |
| `SecondaryOutlineButton` | `lib/core/components/buttons/secondary_outline_button.dart` | Outline stroke (`#354B3D` / `#D4AF37`), transparent fill, luxury typography |
| `BotanicalTextFormField` | `lib/core/components/forms/botanical_text_form_field.dart` | Cream container background (`#F5F3EE`), subtle focus border, Arabic RTL text support |
| `PasswordTextFormField` | `lib/core/components/forms/password_text_form_field.dart` | Obscure text toggle with eye icon, custom validation styles |
| `ProductCardWidget` | `lib/core/components/cards/product_card_widget.dart` | 16px corner radius, image aspect 1:1, EGP integer price badge, quick add-to-cart |
| `CalligraphyCardPreview` | `lib/core/components/cards/calligraphy_card_preview.dart` | 350 GSM cotton paper simulation, handwritten font preview, gold wax seal icon |
| `BotanicalStatusBadge` | `lib/core/components/badges/botanical_status_badge.dart` | Pill shape with semantic background and dot indicator (`preparing`, `ready`, etc.) |
| `AdminKpiMetricCard` | `lib/core/components/admin/admin_kpi_metric_card.dart` | Metric card with botanical icon, numeric value, and percentage delta |
| `AdminWebShell` | `lib/core/components/admin/admin_web_shell.dart` | Persistent Left Sidebar + Top Bar wrapper for desktop admin screens |

---

## 5. Implementation Sign-off & Verification Matrix

| Screen Name | Approved Mockup ID | Device Type | Route | State Cubit | RPC / Supabase Action |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Splash Screen** | `{{DATA:SCREEN:SCREEN_24}}` | Mobile | `/` | `AuthCubit` | `auth.currentSession` |
| **Welcome** | `{{DATA:SCREEN:SCREEN_22}}` | Mobile | `/welcome` | `AuthCubit` | Guest / Route redirect |
| **Sign In** | `{{DATA:SCREEN:SCREEN_34}}` | Mobile | `/sign-in` | `SignInCubit` | `auth.signInWithPassword` |
| **Register** | `{{DATA:SCREEN:SCREEN_36}}` | Mobile | `/register` | `RegisterCubit` | `auth.signUp` |
| **Forgot Password** | `{{DATA:SCREEN:SCREEN_32}}` | Mobile | `/forgot-password`| `PasswordCubit` | `auth.resetPasswordForEmail` |
| **OTP Verify** | `{{DATA:SCREEN:SCREEN_28}}` | Mobile | `/otp-verify` | `OtpCubit` | `auth.verifyOTP` |
| **Reset Password** | `{{DATA:SCREEN:SCREEN_30}}` | Mobile | `/reset-password` | `PasswordCubit` | `auth.updateUser` |
| **Home Dashboard** | `{{DATA:SCREEN:SCREEN_60}}` | Mobile | `/home` | `HomeCubit` | `products.select(active)` |
| **Categories** | `{{DATA:SCREEN:SCREEN_52}}` | Mobile | `/categories` | `CategoriesCubit` | `categories.select()` |
| **Search & Results**| `{{DATA:SCREEN:SCREEN_50}}` | Mobile | `/search` | `SearchCubit` | `products.textSearch()` |
| **Filter Sheet** | `{{DATA:SCREEN:SCREEN_48}}` | Mobile | Modal Sheet | `FilterCubit` | Local filter / Query filter |
| **Wishlist** | `{{DATA:SCREEN:SCREEN_20}}` | Mobile | `/wishlist` | `WishlistCubit` | `user_favorites.select()` |
| **Product Details** | `{{DATA:SCREEN:SCREEN_68}}` | Mobile | `/product/:id` | `ProductDetailsCubit` | `products.select(id)` |
| **Bespoke Builder** | `{{DATA:SCREEN:SCREEN_66}}` | Mobile | `/bespoke-builder`| `BespokeCubit` | `flower_stems.select()` |
| **Cart** | `{{DATA:SCREEN:SCREEN_58}}` | Mobile | `/cart` | `CartCubit` | `cart_items` table |
| **Checkout (COD)** | `{{DATA:SCREEN:SCREEN_56}}` | Mobile | `/checkout` | `CheckoutCubit` | `orders.insert(payment_method: 'cod')` |
| **Order Confirmation**| `{{DATA:SCREEN:SCREEN_54}}`| Mobile | `/order-confirmation/:id`| `CheckoutCubit` | Read confirmed order |
| **Profile** | `{{DATA:SCREEN:SCREEN_46}}` | Mobile | `/profile` | `ProfileCubit` | `profiles.select()`, `signOut` |
| **Address Book** | `{{DATA:SCREEN:SCREEN_44}}` | Mobile | `/addresses` | `AddressCubit` | `user_addresses.select()` |
| **Add/Edit Address**| `{{DATA:SCREEN:SCREEN_42}}` | Mobile | `/address-form` | `AddEditAddressCubit`| `user_addresses.upsert()` |
| **Order History** | `{{DATA:SCREEN:SCREEN_40}}` | Mobile | `/orders` | `OrderHistoryCubit`| `orders.select(user_id)` |
| **Order Details** | `{{DATA:SCREEN:SCREEN_38}}` | Mobile | `/order/:id` | `CustomerOrderDetailCubit`| `orders.select(id)` |
| **Admin Overview** | `{{DATA:SCREEN:SCREEN_18}}` | Desktop | `/admin` | `AdminOverviewCubit`| Aggregated queries on `orders` |
| **Admin Orders** | `{{DATA:SCREEN:SCREEN_16}}` | Desktop | `/admin/orders` | `AdminOrdersCubit` | `admin_update_order_status` |
| **Admin Order Detail**| `{{DATA:SCREEN:SCREEN_14}}`| Desktop | `/admin/orders/:id`| `AdminOrderDetailCubit`| `admin_update_order_status` |
| **Admin Products** | `{{DATA:SCREEN:SCREEN_12}}` | Desktop | `/admin/products` | `AdminProductsCubit` | `products.select()`, stock update |
| **Admin Add/Edit Product**|`{{DATA:SCREEN:SCREEN_10}}`| Desktop | `/admin/products/form`| `AdminProductFormCubit`| `products.upsert()`, storage |
| **Admin Flower Stock**| `{{DATA:SCREEN:SCREEN_8}}` | Desktop | `/admin/flower-stock`| `AdminFlowerStockCubit`| `flower_stems.update()` |
| **Admin Bespoke Orders**| `{{DATA:SCREEN:SCREEN_6}}`| Desktop | `/admin/bespoke-orders`| `AdminBespokeOrdersCubit`| `admin_update_order_status` |
