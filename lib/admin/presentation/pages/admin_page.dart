import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/auth/presentation/cubit/auth_cubit.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';
import '../widgets/admin_bespoke_orders_view.dart';
import '../widgets/admin_categories_view.dart';
import '../widgets/admin_customers_view.dart';
import '../widgets/admin_dashboard_view.dart';
import '../widgets/admin_delivery_view.dart';
import '../widgets/admin_inventory_view.dart';
import '../widgets/admin_orders_view.dart';
import '../widgets/admin_products_view.dart';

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

    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text('${s.t('dashboard')} · Love Flowers'),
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
                if (wide)
                  _AdminTopBar(
                    title: s.t(_labels[_index]),
                    onOpenStore: () => context.go('/home'),
                  ),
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
                        2 => AdminCategoriesView(categories: state.categories),
                        3 => AdminOrdersView(
                          orders: state.orders,
                          isSaving: state.status == AdminStatus.saving,
                          selectedOrderId: widget.selectedOrderId,
                        ),
                        4 => AdminCustomersView(customers: state.customers),
                        5 => AdminInventoryView(
                          products: state.products,
                          flowerStock: state.flowerStock,
                        ),
                        6 => AdminDeliveryView(zones: state.zones),
                        _ => AdminBespokeOrdersView(
                          orders: state.orders,
                          isSaving: state.status == AdminStatus.saving,
                        ),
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
                height: 72,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(
                      _icons.length,
                      (index) => SizedBox(
                        width: 76,
                        child: InkWell(
                          onTap: () => _selectSection(index),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _icons[index],
                                color: _index == index
                                    ? AppColors.forest
                                    : AppColors.muted,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.t(_labels[index]),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
      width: 252,
      decoration: BoxDecoration(
        color: AppColors.sand.withValues(alpha: 0.28),
        border: BorderDirectional(
          end: BorderSide(color: AppColors.sand.withValues(alpha: 0.8)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 22, 14, 24),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.forestDark,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.local_florist_outlined,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.t('appName'),
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
            child: Text(
              s.t('dashboard'),
              style: Theme.of(context).textTheme.bodySmall,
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
          Padding(
            padding: const EdgeInsets.all(14),
            child: OutlinedButton.icon(
              onPressed: onSignOut,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(s.t('logout')),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminTopBar extends StatelessWidget {
  const _AdminTopBar({required this.title, required this.onOpenStore});

  final String title;
  final VoidCallback onOpenStore;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      height: 72,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 0),
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: Border(
          bottom: BorderSide(color: AppColors.sand.withValues(alpha: 0.8)),
        ),
      ),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const Spacer(),
          IconButton(
            onPressed: onOpenStore,
            icon: const Icon(Icons.storefront_outlined),
            tooltip: s.t('shop'),
          ),
        ],
      ),
    );
  }
}
