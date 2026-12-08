import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/localization/locale_cubit.dart';
import '../../../app/navigation/back_guard.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/directional_icons.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../../features/auth/presentation/cubit/auth_state.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';
import '../widgets/admin_bespoke_orders_view.dart';
import '../widgets/admin_categories_view.dart';
import '../widgets/admin_customers_view.dart';
import '../widgets/admin_dashboard_view.dart';
import '../widgets/admin_delivery_view.dart';
import '../widgets/admin_inventory_view.dart';
import '../widgets/admin_content_blocks_view.dart';
import '../widgets/admin_flower_types_view.dart';
import '../widgets/admin_manual_notifications_view.dart';
import '../widgets/admin_media_view.dart';
import '../widgets/admin_notification_templates_view.dart';
import '../widgets/admin_store_settings_view.dart';
import '../widgets/admin_orders_view.dart';
import '../widgets/admin_products_view.dart';
import '../widgets/admin_reports_view.dart';
import '../widgets/admin_settings_view.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({
    super.key,
    this.initialTabIndex = 0,
    this.selectedOrderId,
    this.initialQuery,
  });

  final int initialTabIndex;
  final String? selectedOrderId;
  final String? initialQuery;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int _index = 0;

  static const _icons = [
    Icons.dashboard_outlined,
    Icons.local_florist_outlined,
    Icons.category_outlined,
    Icons.receipt_long_outlined,
    Icons.people_outline_rounded,
    Icons.inventory_2_outlined,
    Icons.delivery_dining_outlined,
    Icons.auto_awesome_outlined,
    Icons.analytics_outlined,
    Icons.settings_outlined,
    Icons.photo_library_outlined,
    Icons.spa_outlined,
    Icons.view_quilt_outlined,
    Icons.notifications_active_outlined,
    Icons.tune_rounded,
    Icons.campaign_outlined,
  ];

  static const _labels = [
    'dashboard',
    'products',
    'categories',
    'orders',
    'customers',
    'inventory',
    'delivery',
    'bespokeOrders',
    'reports',
    'settings',
    'mediaLibrary',
    'flowerTypes',
    'contentBlocks',
    'notificationTemplates',
    'storeSettings',
    'manualNotifications',
  ];

  static const _paths = [
    '/admin',
    '/admin/products',
    '/admin/categories',
    '/admin/orders',
    '/admin/customers',
    '/admin/inventory',
    '/admin/delivery',
    '/admin/bespoke-orders',
    '/admin/reports',
    '/admin/settings',
    '/admin/media',
    '/admin/flower-types',
    '/admin/content',
    '/admin/notification-templates',
    '/admin/store-settings',
    '/admin/notifications/manual',
  ];

  static const _groups = [
    ('overviewGroup', [0, 8]),
    ('storefrontGroup', [1, 2, 10, 11, 12]),
    ('salesGroup', [3, 7, 4]),
    ('operationsGroup', [5, 6, 9, 13, 14, 15]),
  ];

  void _loadSection(int index) {
    final cubit = di.sl<AdminCubit>();
    switch (index) {
      case 0:
        cubit.loadDashboard();
      case 1:
        cubit.loadProducts();
      case 2:
        cubit.loadCategories();
      case 3:
        cubit.loadOrders();
      case 4:
        cubit.loadCustomers();
      case 5:
        cubit.loadFlowerStock();
      case 6:
        cubit.loadZones();
      case 7:
        cubit.loadOrders();
      case 8:
        cubit.loadDashboard();
      case 9:
        cubit.loadZones();
        cubit.loadStoreLocation();
      case 10:
        cubit.loadMedia();
      case 11:
        cubit.loadFlowerTypes();
      case 12:
        cubit.loadContentBlocks();
      case 13:
        cubit.loadNotificationTemplates();
      case 14:
        cubit.loadStoreSettings();
      case 15:
        cubit.showManualNotifications();
    }
  }

  void _selectSection(int index) {
    context.go(_paths[index]);
  }

  @override
  void initState() {
    super.initState();
    _index = widget.initialTabIndex.clamp(0, _labels.length - 1).toInt();
    _loadSection(_index);
  }

  @override
  void didUpdateWidget(covariant AdminPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      _index = widget.initialTabIndex.clamp(0, _labels.length - 1).toInt();
      _loadSection(_index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 1024;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // Back walks the dashboard first, then the address bar, and only then
        // offers to close the app. It must never drop the owner into the
        // customer storefront.
        if (_index != 0) {
          _selectSection(0);
          return;
        }
        if (context.canPop()) {
          context.pop();
          return;
        }
        if (GoRouterState.of(context).uri.path != AppRoutes.admin) {
          context.go(AppRoutes.admin);
          return;
        }
        await confirmAppExit(context);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkCanvas
            : AppColors.surfaceLow,
        drawer: wide
            ? null
            : Drawer(
                width: 304,
                backgroundColor: Theme.of(context).colorScheme.surface,
                child: _AdminNavigation(
                  selectedIndex: _index,
                  icons: _icons,
                  labels: _labels.map(s.t).toList(),
                  groups: const {
                    'overviewGroup': [0, 8],
                    'storefrontGroup': [1, 2, 10, 11, 12],
                    'salesGroup': [3, 7, 4],
                    'operationsGroup': [5, 6, 9, 13, 14, 15],
                  },
                  onSelect: (index) {
                    Navigator.of(context).pop();
                    _selectSection(index);
                  },
                  onSignOut: () => di.sl<AuthCubit>().signOut(),
                ),
              ),
        appBar: wide
            ? null
            : AppBar(
                backgroundColor: Theme.of(context).colorScheme.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t(_labels[_index]),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      s.t('adminSubtitle'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.isDarkMode
                            ? AppColors.darkMuted
                            : context.isDarkMode
                            ? AppColors.darkMuted
                            : AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: s.t('notifications'),
                    onPressed: () => context.push('/notifications'),
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  IconButton(
                    tooltip: s.t('shop'),
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.storefront_outlined),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
        body: Row(
          children: [
            if (wide)
              _AdminNavigation(
                selectedIndex: _index,
                icons: _icons,
                labels: _labels.map(s.t).toList(),
                groups: {for (final group in _groups) group.$1: group.$2},
                onSelect: _selectSection,
                onSignOut: () => di.sl<AuthCubit>().signOut(),
              ),
            Expanded(
              child: Column(
                children: [
                  if (wide) _AdminTopBar(title: s.t(_labels[_index])),
                  Expanded(
                    child: ClipRect(
                      child: BlocBuilder<AdminCubit, AdminState>(
                        builder: (context, state) {
                          if (state.status == AdminStatus.loading ||
                              state.status == AdminStatus.initial) {
                            return const LoadingView();
                          }
                          if (state.status == AdminStatus.failure) {
                            return ErrorView(
                              message: state.message ?? s.t('errorGeneric'),
                              onRetry: () => _loadSection(_index),
                            );
                          }
                          return switch (_index) {
                            0 => AdminDashboardView(
                              stats: state.stats,
                              orders: state.orders,
                            ),
                            1 => AdminProductsView(
                              products: state.products,
                              categories: state.categories,
                            ),
                            2 => AdminCategoriesView(
                              categories: state.categories,
                            ),
                            3 => AdminOrdersView(
                              orders: state.orders,
                              isSaving: state.status == AdminStatus.saving,
                              selectedOrderId: widget.selectedOrderId,
                              initialQuery: widget.initialQuery,
                            ),
                            4 => AdminCustomersView(customers: state.customers),
                            5 => AdminInventoryView(
                              products: state.products,
                              flowerStock: state.flowerStock,
                              coldStorageLogs: state.coldStorageLogs,
                            ),
                            6 => AdminDeliveryView(zones: state.zones),
                            7 => AdminBespokeOrdersView(
                              orders: state.orders,
                              isSaving: state.status == AdminStatus.saving,
                            ),
                            8 => AdminReportsView(
                              orders: state.orders,
                              products: state.products,
                            ),
                            9 => AdminSettingsView(
                              zones: state.zones,
                              storeLocation: state.storeLocation,
                            ),
                            10 => const AdminMediaView(),
                            11 => const AdminFlowerTypesView(),
                            12 => const AdminContentBlocksView(),
                            13 => const AdminNotificationTemplatesView(),
                            14 => const AdminStoreSettingsView(),
                            _ => const AdminManualNotificationsView(),
                          };
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminNavigation extends StatelessWidget {
  const _AdminNavigation({
    required this.selectedIndex,
    required this.icons,
    required this.labels,
    required this.groups,
    required this.onSelect,
    required this.onSignOut,
  });

  final int selectedIndex;
  final List<IconData> icons;
  final List<String> labels;
  final Map<String, List<int>> groups;
  final ValueChanged<int> onSelect;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      width: 288,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: BorderDirectional(
          end: BorderSide(color: AppColors.sand.withValues(alpha: 0.8)),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 20, 18),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.forestDark, AppColors.forest],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.local_florist_outlined,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('appName'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        s.t('controlRoom'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.isDarkMode
                              ? AppColors.darkMuted
                              : context.isDarkMode
                              ? AppColors.darkMuted
                              : AppColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color:
                    (context.isDarkMode
                            ? AppColors.primaryContainer
                            : AppColors.secondaryContainer)
                        .withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      s.t('adminWorkspace'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    s.t('online'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 12),
              children: [
                for (final entry in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      10,
                      14,
                      10,
                      6,
                    ),
                    child: Text(
                      s.t(entry.key).toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.isDarkMode
                            ? AppColors.darkMuted
                            : AppColors.muted,
                        letterSpacing: 0.6,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  for (final index in entry.value) _navItem(context, index),
                ],
              ],
            ),
          ),
          BlocBuilder<AuthCubit, AuthState>(
            builder: (context, auth) {
              final user = auth.user;
              final name = (user?.displayName ?? s.t('admin')).trim();
              final initial = name.isEmpty ? '?' : name.characters.first;
              return Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.isDarkMode
                      ? AppColors.darkSurface
                      : AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.forest,
                      child: Text(
                        initial.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isEmpty ? s.t('admin') : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            s.t('admin'),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.isDarkMode
                                      ? AppColors.darkMuted
                                      : AppColors.muted,
                                  fontSize: 10,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onSignOut,
                      tooltip: s.t('logout'),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _navItem(BuildContext context, int index) {
    final selected = selectedIndex == index;
    final dark = context.isDarkMode;
    final bodyColor = dark ? AppColors.darkText : AppColors.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      // An explicit Material guarantees the selected row keeps its dark
      // background; ListTile.selectedTileColor was lost under the drawer's
      // theme on some devices, leaving white labels on a white surface.
      child: Material(
        color: selected ? AppColors.forest : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          iconColor: selected
              ? AppColors.white
              : (dark ? AppColors.darkSage : AppColors.sage),
          leading: Icon(icons[index], size: 19),
          title: Text(
            labels[index],
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: selected ? AppColors.white : bodyColor,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          trailing: selected
              ? Icon(
                  DirectionalIcons.forward(context),
                  size: 16,
                  color: AppColors.white,
                )
              : null,
          onTap: () => onSelect(index),
        ),
      ),
    );
  }
}

class _AdminTopBar extends StatelessWidget {
  const _AdminTopBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = s.isArabic ? 'ar_EG' : 'en_US';
    return Container(
      height: 84,
      padding: const EdgeInsetsDirectional.fromSTEB(28, 0, 24, 0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.sand.withValues(alpha: 0.8)),
        ),
      ),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                s.t('adminSubtitle'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.isDarkMode
                      ? AppColors.darkMuted
                      : AppColors.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(width: 28),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Material(
                  color: context.isDarkMode
                      ? AppColors.darkSurface
                      : AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(999),
                  child: TextField(
                    textInputAction: TextInputAction.search,
                    onSubmitted: (value) {
                      final query = value.trim();
                      if (query.isEmpty) return;
                      context.go(
                        '/admin/orders?q=${Uri.encodeComponent(query)}',
                      );
                    },
                    decoration: InputDecoration(
                      hintText: s.t('searchAdminHint'),
                      hintStyle: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(
                            color: context.isDarkMode
                                ? AppColors.darkMuted
                                : AppColors.muted,
                          ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: context.isDarkMode
                            ? AppColors.darkMuted
                            : AppColors.muted,
                      ),
                      suffixText: s.t('controlRoom'),
                      suffixStyle: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(
                            fontSize: 10,
                            color: context.isDarkMode
                                ? AppColors.darkMuted
                                : AppColors.muted,
                          ),
                      filled: true,
                      fillColor: Colors.transparent,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            DateFormat('EEEE d MMMM', locale).format(DateTime.now()),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.isDarkMode ? AppColors.darkMuted : AppColors.muted,
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => context.read<LocaleCubit>().toggleLanguage(),
            child: Text(
              s.isArabic ? 'EN' : s.t('arabic'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: s.t('notifications'),
            onPressed: () => context.push('/notifications'),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          IconButton(
            tooltip: s.t('shop'),
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.storefront_outlined),
          ),
        ],
      ),
    );
  }
}
