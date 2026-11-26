import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/network/storage_urls.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/auth/domain/entities/app_user.dart';
import '../../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../../features/catalog/domain/entities/category.dart';
import '../../../features/orders/domain/entities/address.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../../../features/orders/domain/entities/order.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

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
  ];

  static const _labels = [
    'dashboard',
    'products',
    'categories',
    'orders',
    'customers',
    'inventory',
    'delivery',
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
        cubit.loadProducts();
      case 6:
        cubit.loadZones();
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSection(0);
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
                setState(() => _index = value);
                _loadSection(value);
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
                        0 => _DashboardView(
                          stats: state.stats,
                          orders: state.orders,
                        ),
                        1 => _ProductsView(products: state.products),
                        2 => _CategoriesView(categories: state.categories),
                        3 => _AdminOrdersView(orders: state.orders),
                        4 => _CustomersView(customers: state.customers),
                        5 => _InventoryView(products: state.products),
                        _ => _DeliveryView(zones: state.zones),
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
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (value) {
                setState(() => _index = value);
                _loadSection(value);
              },
              destinations: List.generate(
                _icons.length,
                (i) => NavigationDestination(
                  icon: Icon(_icons[i]),
                  label: s.t(_labels[i]),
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

class _DashboardView extends StatelessWidget {
  const _DashboardView({required this.stats, required this.orders});

  final Map<String, num> stats;
  final List<OrderEntity> orders;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cards = [
      (
        s.t('revenue'),
        s.money(stats['revenue'] ?? 0),
        Icons.attach_money_rounded,
      ),
      (
        s.t('totalOrders'),
        '${stats['orders'] ?? 0}',
        Icons.receipt_long_outlined,
      ),
      (
        s.t('totalCustomers'),
        '${stats['customers'] ?? 0}',
        Icons.people_outline_rounded,
      ),
      (
        s.t('lowStock'),
        '${stats['lowStock'] ?? 0}',
        Icons.warning_amber_rounded,
      ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('dashboard'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: cards
                .map(
                  (card) => SizedBox(
                    width: 210,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(card.$3, color: AppColors.sage),
                            const SizedBox(height: 12),
                            Text(
                              card.$1,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              card.$2,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 28),
          Text(s.t('orders'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Card(
            child: orders.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(s.t('noOrders')),
                  )
                : Column(
                    children: orders.take(6).map((order) {
                      return ListTile(
                        title: Text(
                          '#${order.id.substring(0, order.id.length.clamp(0, 8))}',
                        ),
                        subtitle: Text(s.t(order.status.labelKey)),
                        trailing: Text(s.money(order.total)),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ProductsView extends StatelessWidget {
  const _ProductsView({required this.products});

  final List<ProductEntity> products;

  Future<void> _editor(BuildContext context, {ProductEntity? product}) async {
    final s = AppStrings.read(context);
    final nameAr = TextEditingController(text: product?.nameAr ?? '');
    final nameEn = TextEditingController(text: product?.nameEn ?? '');
    final price = TextEditingController(
      text: '${product?.effectivePrice ?? 0}',
    );
    final sale = TextEditingController(
      text: '${product != null && product.hasDiscount ? product.price : 0}',
    );
    final stock = TextEditingController(text: '${product?.stock ?? 0}');
    final image = TextEditingController(
      text: product?.imageUrls.isEmpty ?? true ? '' : product!.imageUrls.first,
    );
    bool active = product?.isActive ?? true;
    bool featured = product?.isFeatured ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(product == null ? s.t('addProduct') : s.t('editProduct')),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    label: '${s.t('name')} (AR)',
                    controller: nameAr,
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: '${s.t('name')} (EN)',
                    controller: nameEn,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: s.t('price'),
                          controller: price,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppTextField(
                          label: s.t('compareAtPrice'),
                          controller: sale,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: s.t('stock'),
                    controller: stock,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  AppTextField(label: s.t('imagePath'), controller: image),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: active,
                    onChanged: (v) => setDialogState(() => active = v ?? true),
                    title: Text(s.t('active')),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: featured,
                    onChanged: (v) =>
                        setDialogState(() => featured = v ?? false),
                    title: Text(s.t('bestSellers')),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.t('cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.t('save')),
            ),
          ],
        ),
      ),
    );

    if (saved == true && nameAr.text.isNotEmpty && nameEn.text.isNotEmpty) {
      final imagePath = image.text.trim();
      if (imagePath.toLowerCase().startsWith('http')) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.t('imagePath'))));
        }
      } else {
        final current = double.tryParse(price.text) ?? 0;
        final compareAt = double.tryParse(sale.text) ?? 0;
        final images = imagePath.isEmpty ? <String>[] : <String>[imagePath];
        final ok = await di.sl<AdminCubit>().saveProduct(
          ProductEntity(
            id: product?.id ?? '',
            categoryId: product?.categoryId ?? '',
            nameAr: nameAr.text.trim(),
            nameEn: nameEn.text.trim(),
            // Admin form writes current price + optional compare-at price.
            price: compareAt,
            salePrice: current,
            stock: int.tryParse(stock.text) ?? 0,
            isActive: active,
            isFeatured: featured,
            imageUrls: images,
          ),
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.t(ok ? 'success' : 'errorGeneric'))),
          );
        }
      }
    }
    for (final controller in [nameAr, nameEn, price, sale, stock, image]) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editor(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: products.isEmpty
          ? EmptyView(
              title: s.t('noProducts'),
              subtitle: s.t('addProduct'),
              icon: Icons.local_florist_outlined,
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  child: ListTile(
                    leading: AppImage(
                      url: product.coverImage ?? '',
                      width: 56,
                      height: 56,
                      borderRadius: 10,
                    ),
                    title: Text(product.name(s.isArabic)),
                    subtitle: Text(
                      '${s.money(product.effectivePrice)} · ${s.t('stock')}: ${product.stock}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _editor(context, product: product),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: s.t('edit'),
                        ),
                        IconButton(
                          onPressed: () =>
                              di.sl<AdminCubit>().deleteProduct(product.id),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.danger,
                          ),
                          tooltip: s.t('delete'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CategoriesView extends StatelessWidget {
  const _CategoriesView({required this.categories});

  final List<CategoryEntity> categories;

  Future<void> _editor(BuildContext context, {CategoryEntity? category}) async {
    final s = AppStrings.read(context);
    final ar = TextEditingController(text: category?.nameAr ?? '');
    final en = TextEditingController(text: category?.nameEn ?? '');
    final image = TextEditingController(text: category?.imagePath ?? '');
    final sort = TextEditingController(text: '${category?.sortOrder ?? 0}');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? s.t('create') : s.t('edit')),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(label: '${s.t('name')} (AR)', controller: ar),
              const SizedBox(height: 10),
              AppTextField(label: '${s.t('name')} (EN)', controller: en),
              const SizedBox(height: 10),
              AppTextField(label: s.t('imagePath'), controller: image),
              const SizedBox(height: 10),
              AppTextField(
                label: s.t('sort'),
                controller: sort,
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    if (saved == true && ar.text.isNotEmpty && en.text.isNotEmpty) {
      await di.sl<AdminCubit>().saveCategory(
        CategoryEntity(
          id: category?.id ?? '',
          nameAr: ar.text.trim(),
          nameEn: en.text.trim(),
          imageUrl: StorageUrls.publicUrl(image.text.trim()) ?? '',
          imagePath: image.text.trim(),
          sortOrder: int.tryParse(sort.text) ?? 0,
        ),
      );
    }
    ar.dispose();
    en.dispose();
    image.dispose();
    sort.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editor(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          return Card(
            child: ListTile(
              title: Text(category.name(s.isArabic)),
              subtitle: Text(category.name(!s.isArabic)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _editor(context, category: category),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    tooltip: s.t('edit'),
                  ),
                  IconButton(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(s.t('delete')),
                          content: Text('${category.name(s.isArabic)}؟'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text(s.t('cancel')),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: Text(s.t('delete')),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await di.sl<AdminCubit>().deleteCategory(category.id);
                      }
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    tooltip: s.t('delete'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AdminOrdersView extends StatelessWidget {
  const _AdminOrdersView({required this.orders});

  final List<OrderEntity> orders;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (orders.isEmpty) {
      return EmptyView(
        title: s.t('noOrders'),
        subtitle: s.t('noOrdersSubtitle'),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          child: ListTile(
            title: Text(
              '#${order.id.substring(0, order.id.length.clamp(0, 8))}',
            ),
            subtitle: Text(
              '${order.customerName} · ${order.items.length} ${s.t('items')}',
            ),
            trailing: DropdownButton<OrderStatus>(
              value: order.status,
              underline: const SizedBox.shrink(),
              items: order.status.allowedNextStatuses
                  .map(
                    (status) => DropdownMenuItem<OrderStatus>(
                      value: status,
                      child: Text(s.t(status.labelKey)),
                    ),
                  )
                  .toList(),
              onChanged: (status) {
                if (status != null) {
                  di.sl<AdminCubit>().setOrderStatus(order.id, status);
                }
              },
            ),
          ),
        );
      },
    );
  }
}

class _CustomersView extends StatelessWidget {
  const _CustomersView({required this.customers});

  final List<AppUser> customers;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (customers.isEmpty) {
      return EmptyView(title: s.t('customers'), subtitle: s.t('noResults'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: customers.length,
      itemBuilder: (context, index) {
        final customer = customers[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.blush,
              child: Text(
                customer.displayName.substring(
                  0,
                  customer.displayName.length.clamp(0, 1),
                ),
              ),
            ),
            title: Text(customer.displayName),
            subtitle: Text(customer.email),
            trailing: customer.role == 'admin'
                ? Chip(
                    label: Text(s.t('admin')),
                    backgroundColor: AppColors.blush,
                  )
                : null,
          ),
        );
      },
    );
  }
}

class _DeliveryView extends StatelessWidget {
  const _DeliveryView({required this.zones});

  final List<DeliveryZoneEntity> zones;

  Future<void> _editor(BuildContext context, {DeliveryZoneEntity? zone}) async {
    final s = AppStrings.read(context);
    final formKey = GlobalKey<FormState>();
    final nameAr = TextEditingController(text: zone?.nameAr ?? '');
    final nameEn = TextEditingController(text: zone?.nameEn ?? '');
    final fee = TextEditingController(text: '${zone?.fee ?? 0}');
    final minimum = TextEditingController(text: '${zone?.minimumOrder ?? 0}');
    final minutes = TextEditingController(
      text: '${zone?.estimatedMinutes ?? 120}',
    );
    bool active = zone?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(zone == null ? s.t('addAddress') : s.t('editAddress')),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    label: '${s.t('name')} (AR)',
                    controller: nameAr,
                    validator: (value) => Validators.required(
                      value,
                      message: s.t('validationError'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: '${s.t('name')} (EN)',
                    controller: nameEn,
                    validator: (value) => Validators.required(
                      value,
                      message: s.t('validationError'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: s.t('deliveryFee'),
                          controller: fee,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppTextField(
                          label: s.t('minimumOrder'),
                          controller: minimum,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: s.t('deliveryTime'),
                    controller: minutes,
                    keyboardType: TextInputType.number,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: active,
                    onChanged: (value) =>
                        setDialogState(() => active = value ?? true),
                    title: Text(s.t('active')),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.t('cancel')),
            ),
            TextButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(context, true);
                }
              },
              child: Text(s.t('save')),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final ok = await di.sl<AdminCubit>().saveZone(
        DeliveryZoneEntity(
          id: zone?.id ?? '',
          branchId: zone?.branchId ?? '',
          nameAr: nameAr.text.trim(),
          nameEn: nameEn.text.trim(),
          fee: double.tryParse(fee.text) ?? 0,
          minimumOrder: double.tryParse(minimum.text) ?? 0,
          estimatedMinutes: int.tryParse(minutes.text) ?? 0,
          isActive: active,
          sortOrder: zone?.sortOrder ?? 0,
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t(ok ? 'success' : 'errorGeneric'))),
        );
      }
    }
    for (final controller in [nameAr, nameEn, fee, minimum, minutes]) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editor(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: zones.isEmpty
          ? EmptyView(
              title: s.t('deliveryZoneRequired'),
              subtitle: s.t('addAddress'),
              icon: Icons.delivery_dining_outlined,
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: zones.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final zone = zones[index];
                return Card(
                  child: ListTile(
                    title: Text(zone.name(s.isArabic)),
                    subtitle: Text(
                      '${s.t('deliveryFee')}: ${s.money(zone.fee)} · '
                      '${s.t('minimumOrder')}: ${s.money(zone.minimumOrder)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: s.t('edit'),
                          onPressed: () => _editor(context, zone: zone),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: s.t('delete'),
                          onPressed: () =>
                              di.sl<AdminCubit>().deleteZone(zone.id),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _InventoryView extends StatelessWidget {
  const _InventoryView({required this.products});

  final List<ProductEntity> products;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (products.isEmpty) {
      return EmptyView(title: s.t('noInventory'), subtitle: s.t('addProduct'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final low = product.stock <= 5;
        return Card(
          child: ListTile(
            title: Text(product.name(s.isArabic)),
            subtitle: Text(product.categoryName(s.isArabic)),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: low
                    ? AppColors.danger.withValues(alpha: 0.1)
                    : AppColors.sage.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${product.stock}',
                style: TextStyle(
                  color: low ? AppColors.danger : AppColors.sage,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
