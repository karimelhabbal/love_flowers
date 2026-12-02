import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/localization/locale_cubit.dart';
import '../../../app/theme/app_theme.dart';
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
import '../widgets/admin_media_view.dart';
import '../widgets/admin_orders_view.dart';
import '../widgets/admin_products_view.dart';
import '../widgets/admin_reports_view.dart';
import '../widgets/admin_settings_view.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key, this.initialTabIndex = 0, this.selectedOrderId});

  final int initialTabIndex;
  final String? selectedOrderId;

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
      case 10:
        cubit.loadMedia();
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
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_index != 0) {
          context.go('/admin');
        } else if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      },
      child: Scaffold(
        appBar: wide
            ? null
            : AppBar(
                title: Text('${s.t('dashboard')} آ· Love Flowers'),
                actions: [
                  IconButton(
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.storefront_outlined),
                    tooltip: s.t('shop'),
                  ),
                ],
              ),
        body: Row(
          children: [
            if (wide)
              _AdminSidebar(
                selectedIndex: _index,
                icons: _icons,
                labels: _labels,
                onDestinationSelected: (value) {
                  _selectSection(value);
                },
                onSignOut: () => di.sl<AuthCubit>().signOut(),
              ),
            Expanded(
              child: Column(
                children: [
                  if (wide) _AdminTopBar(title: s.t(_labels[_index])),
                  Expanded(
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
                          9 => AdminSettingsView(zones: state.zones),
                          _ => const AdminMediaView(),
                        };
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : SafeArea(
                top: false,
                child: SizedBox(
                  height: 192,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth = constraints.maxWidth / 5;
                      return Wrap(
                        children: List.generate(_icons.length, (index) {
                          final selected = _index == index;
                          return SizedBox(
                            width: itemWidth,
                            height: 64,
                            child: InkWell(
                              onTap: () => _selectSection(index),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _icons[index],
                                    size: 20,
                                    color: selected
                                        ? AppColors.forest
                                        : AppColors.muted,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.t(_labels[index]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontSize: 9,
                                          color: selected
                                              ? AppColors.forest
                                              : AppColors.muted,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ),
              ),
      ),
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar({
    required this.selectedIndex,
    required this.icons,
    required this.labels,
    required this.onDestinationSelected,
    required this.onSignOut,
  });

  final int selectedIndex;
  final List<IconData> icons;
  final List<String> labels;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      width: 288,
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        border: BorderDirectional(
          end: BorderSide(color: AppColors.sand.withValues(alpha: 0.8)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 16, 20),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.forestDark,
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
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.muted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 12),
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
                Text(
                  s.t('adminWorkspace'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 10, 12),
              itemCount: labels.length,
              itemBuilder: (context, index) {
                final selected = selectedIndex == index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: ListTile(
                    selected: selected,
                    selectedTileColor: AppColors.forestDark,
                    selectedColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(icons[index], size: 20),
                    title: Text(
                      s.t(labels[index]),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: selected ? AppColors.white : AppColors.ink,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    onTap: () => onDestinationSelected(index),
                  ),
                );
              },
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
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.sand.withValues(alpha: 0.8),
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: AppColors.secondaryContainer,
                      child: Text(
                        initial.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.forestDark,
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
                            user?.displayName ?? s.t('admin'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            s.t('admin'),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.muted,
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
}

class _AdminTopBar extends StatelessWidget {
  const _AdminTopBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = s.isArabic ? 'ar_EG' : 'en_US';
    return Container(
      height: 80,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 0),
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: Border(
          bottom: BorderSide(color: AppColors.sand.withValues(alpha: 0.8)),
        ),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Material(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: () => context.go('/admin/orders'),
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.t('searchAdminHint'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.muted),
                            ),
                          ),
                          Text(
                            'أ¢إ’ع©K',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            DateFormat('EEEE d MMMM', locale).format(DateTime.now()),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => context.read<LocaleCubit>().toggleLanguage(),
            child: Text(
              s.isArabic ? 'EN' : 'ط¹ط±ط¨ظٹ',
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
