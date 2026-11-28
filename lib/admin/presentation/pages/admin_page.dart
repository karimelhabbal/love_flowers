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
import '../../domain/entities/flower_stock.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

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
                        0 => _DashboardView(
                          stats: state.stats,
                          orders: state.orders,
                        ),
                        1 => _ProductsView(
                          products: state.products,
                          categories: state.categories,
                        ),
                        2 => _CategoriesView(categories: state.categories),
                        3 => _AdminOrdersView(
                          orders: state.orders,
                          isSaving: state.status == AdminStatus.saving,
                          selectedOrderId: widget.selectedOrderId,
                        ),
                        4 => _CustomersView(customers: state.customers),
                        5 => _InventoryView(
                          products: state.products,
                          flowerStock: state.flowerStock,
                        ),
                        6 => _DeliveryView(zones: state.zones),
                        _ => _BespokeOrdersView(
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

class _DashboardView extends StatefulWidget {
  const _DashboardView({required this.stats, required this.orders});

  final Map<String, num> stats;
  final List<OrderEntity> orders;

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  int _range = 0;

  List<OrderEntity> _filteredOrders() {
    final now = DateTime.now();
    return widget.orders.where((order) {
      final created = order.createdAt;
      if (created == null) return false;
      final localCreated = created.toLocal();
      final today = DateTime(now.year, now.month, now.day);
      final orderDate = DateTime(
        localCreated.year,
        localCreated.month,
        localCreated.day,
      );
      final diff = today.difference(orderDate).inDays;
      return switch (_range) {
        0 => diff == 0,
        1 => diff == 1,
        _ => diff >= 0 && diff < 7,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final stats = widget.stats;
    final orders = _filteredOrders();
    // KPIs must follow the selected range; showing global totals above a
    // filtered order list is misleading.
    final rangeRevenue = orders.fold<double>(
      0,
      (sum, order) => sum + order.total,
    );
    final preparingOrders = orders
        .where(
          (order) =>
              order.status == OrderStatus.preparing ||
              order.status == OrderStatus.ready,
        )
        .toList();
    final cards = [
      (s.t('revenue'), s.money(rangeRevenue), Icons.attach_money_rounded),
      (s.t('totalOrders'), '${orders.length}', Icons.receipt_long_outlined),
      (
        s.t('preparingOrders'),
        '${preparingOrders.length}',
        Icons.hourglass_top_rounded,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('dashboard'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              SegmentedButton<int>(
                segments: [
                  ButtonSegment(value: 0, label: Text(s.t('today'))),
                  ButtonSegment(value: 1, label: Text(s.t('yesterday'))),
                  ButtonSegment(value: 2, label: Text(s.t('last7DaysLabel'))),
                ],
                selected: {_range},
                onSelectionChanged: (value) =>
                    setState(() => _range = value.first),
                style: ButtonStyle(
                  padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ),
            ],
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
          LayoutBuilder(
            builder: (context, constraints) {
              final chart = _OrdersVolumeCard(
                orders: orders,
                range: _range,
                isArabic: s.isArabic,
              );
              final workstation = _WorkstationCard(orders: preparingOrders);
              if (constraints.maxWidth < 900) {
                return Column(
                  children: [chart, const SizedBox(height: 16), workstation],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: chart),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: workstation),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const _ColdStorageSopCard(),
          const SizedBox(height: 28),
          Text(
            s.t('recentOrders'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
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
                        onTap: () => context.go('/admin/orders/${order.id}'),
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

class _OrdersVolumeCard extends StatelessWidget {
  const _OrdersVolumeCard({
    required this.orders,
    required this.range,
    required this.isArabic,
  });

  final List<OrderEntity> orders;
  final int range;
  final bool isArabic;

  List<int> _values() {
    final values = List<int>.filled(range == 2 ? 7 : 6, 0);
    final now = DateTime.now();
    for (final order in orders) {
      final createdAt = order.createdAt?.toLocal();
      if (createdAt == null) continue;
      final index = range == 2
          ? 6 -
                DateTime(now.year, now.month, now.day)
                    .difference(
                      DateTime(createdAt.year, createdAt.month, createdAt.day),
                    )
                    .inDays
          : createdAt.hour ~/ 4;
      if (index >= 0 && index < values.length) values[index]++;
    }
    return values;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.t('ordersByPeriod'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              s.t(range == 2 ? 'last7DaysLabel' : 'orderVolume'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 190,
              child: CustomPaint(
                painter: _OrdersVolumePainter(
                  values: _values(),
                  lineColor: AppColors.forest,
                  fillColor: AppColors.forest.withValues(alpha: 0.12),
                  gridColor: AppColors.sand,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${orders.length} ${s.t('orders').toLowerCase()}',
              textAlign: isArabic ? TextAlign.start : TextAlign.end,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersVolumePainter extends CustomPainter {
  const _OrdersVolumePainter({
    required this.values,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
  });

  final List<int> values;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const horizontalInset = 8.0;
    const verticalInset = 8.0;
    final chartWidth = size.width - horizontalInset * 2;
    final chartHeight = size.height - verticalInset * 2;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var row = 0; row < 4; row++) {
      final y = verticalInset + chartHeight * row / 3;
      canvas.drawLine(
        Offset(horizontalInset, y),
        Offset(size.width - horizontalInset, y),
        gridPaint,
      );
    }
    if (values.isEmpty) return;

    final maximum = values.fold<int>(0, (current, value) {
      return value > current ? value : current;
    });
    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          horizontalInset + chartWidth * index / (values.length - 1),
          verticalInset +
              chartHeight -
              chartHeight * values[index] / (maximum == 0 ? 1 : maximum),
        ),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final middleX = (previous.dx + current.dx) / 2;
      line.cubicTo(
        middleX,
        previous.dy,
        middleX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height - verticalInset)
      ..lineTo(points.first.dx, size.height - verticalInset)
      ..close();
    canvas.drawPath(area, Paint()..color = fillColor);
    canvas.drawPath(
      line,
      Paint()
        ..color = lineColor
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    for (final point in points) {
      canvas.drawCircle(point, 4, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _OrdersVolumePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.gridColor != gridColor;
}

class _WorkstationCard extends StatelessWidget {
  const _WorkstationCard({required this.orders});

  final List<OrderEntity> orders;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('workstationStatus'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Icon(Icons.content_cut_rounded, color: AppColors.forest),
              ],
            ),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(s.t('noActiveOrders')),
              )
            else
              ...orders.take(4).map((order) {
                final number = order.orderNumber.isNotEmpty
                    ? order.orderNumber
                    : order.id.substring(0, order.id.length.clamp(0, 8));
                final productName = order.items.isEmpty
                    ? s.t('orderItems')
                    : order.items.first.name(s.isArabic);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('#$number · ${s.t(order.status.labelKey)}'),
                  trailing: Text(s.money(order.total)),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ColdStorageSopCard extends StatelessWidget {
  const _ColdStorageSopCard();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      color: AppColors.secondaryContainer.withValues(alpha: 0.36),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 12,
          spacing: 20,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('coldStorageSop'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.t('informationalOnly'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            _SopFact(
              icon: Icons.thermostat_outlined,
              label: s.t('recommendedTemperature'),
              value: s.t('temperatureRange'),
            ),
            _SopFact(
              icon: Icons.water_drop_outlined,
              label: s.t('waterChangeSchedule'),
              value: s.t('twiceDaily'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SopFact extends StatelessWidget {
  const _SopFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: AppColors.forest),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(value, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ],
    );
  }
}

class _ProductsView extends StatelessWidget {
  const _ProductsView({required this.products, required this.categories});

  final List<ProductEntity> products;
  final List<CategoryEntity> categories;

  Future<void> _editor(BuildContext context, {ProductEntity? product}) async {
    await context.push<bool>('/admin/products/form', extra: product);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    String query = '';
    String? categoryId;
    final lowStockCount = products
        .where((product) => product.stock <= 5)
        .length;
    final inactiveCount = products.where((product) => !product.isActive).length;
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editor(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: StatefulBuilder(
        builder: (context, setState) {
          final normalizedQuery = query.trim().toLowerCase();
          final filteredProducts = products.where((product) {
            if (categoryId != null && product.categoryId != categoryId) {
              return false;
            }
            if (normalizedQuery.isEmpty) return true;
            return [
              product.id,
              product.nameAr,
              product.nameEn,
              product.categoryNameAr,
              product.categoryNameEn,
            ].join(' ').toLowerCase().contains(normalizedQuery);
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('products'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _ProductMetric(
                          label: s.t('totalProducts'),
                          value: '${products.length}',
                          icon: Icons.local_florist_outlined,
                        ),
                        _ProductMetric(
                          label: s.t('lowStock'),
                          value: '$lowStockCount',
                          icon: Icons.warning_amber_rounded,
                          alert: lowStockCount > 0,
                        ),
                        _ProductMetric(
                          label: s.t('inactive'),
                          value: '$inactiveCount',
                          icon: Icons.visibility_off_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final search = TextField(
                          onChanged: (value) => setState(() => query = value),
                          decoration: InputDecoration(
                            hintText: s.t('searchProducts'),
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: Theme.of(context).colorScheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        );
                        final category = DropdownButtonFormField<String?>(
                          initialValue: categoryId,
                          decoration: InputDecoration(
                            labelText: s.t('category'),
                            border: const OutlineInputBorder(),
                          ),
                          items: [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(s.t('all')),
                            ),
                            ...categories.map(
                              (item) => DropdownMenuItem<String?>(
                                value: item.id,
                                child: Text(item.name(s.isArabic)),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => categoryId = value),
                        );

                        if (constraints.maxWidth < 620) {
                          return Column(
                            children: [
                              search,
                              const SizedBox(height: 10),
                              category,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(flex: 3, child: search),
                            const SizedBox(width: 12),
                            Expanded(child: category),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredProducts.isEmpty
                    ? EmptyView(
                        title: products.isEmpty
                            ? s.t('noProducts')
                            : s.t('noMatchingProducts'),
                        subtitle: s.t('addProduct'),
                        icon: Icons.local_florist_outlined,
                      )
                    : ListView.separated(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          20,
                          0,
                          20,
                          20,
                        ),
                        itemCount: filteredProducts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final product = filteredProducts[index];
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
                                '${product.categoryName(s.isArabic)} · '
                                '${s.money(product.effectivePrice)} · '
                                '${s.t('stock')}: ${product.stock}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () =>
                                        _editor(context, product: product),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    tooltip: s.t('edit'),
                                  ),
                                  IconButton(
                                    onPressed: () => di
                                        .sl<AdminCubit>()
                                        .deleteProduct(product.id),
                                    icon: const Icon(
                                      Icons.archive_outlined,
                                      size: 18,
                                      color: AppColors.danger,
                                    ),
                                    tooltip: s.t('archive'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProductMetric extends StatelessWidget {
  const _ProductMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.alert = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: alert ? AppColors.danger : AppColors.forest),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                    Text(value, style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
              ),
            ],
          ),
        ),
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

class _AdminOrdersView extends StatefulWidget {
  const _AdminOrdersView({
    required this.orders,
    required this.isSaving,
    this.selectedOrderId,
  });

  final List<OrderEntity> orders;
  final bool isSaving;
  final String? selectedOrderId;

  @override
  State<_AdminOrdersView> createState() => _AdminOrdersViewState();
}

class _AdminOrdersViewState extends State<_AdminOrdersView> {
  final _searchController = TextEditingController();
  OrderStatus? _statusFilter;
  late String? _selectedOrderId = widget.selectedOrderId;

  @override
  void didUpdateWidget(covariant _AdminOrdersView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedOrderId != oldWidget.selectedOrderId) {
      _selectedOrderId = widget.selectedOrderId;
    }
    final selected = _selectedOrderId;
    if (selected != null &&
        !widget.orders.any((order) => order.id == selected)) {
      _selectedOrderId = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<OrderEntity> _filteredOrders() {
    final query = _searchController.text.trim().toLowerCase();
    return widget.orders.where((order) {
      if (_statusFilter != null && order.status != _statusFilter) return false;
      if (query.isEmpty) return true;
      final searchable = [
        order.id,
        order.orderNumber,
        order.customerName,
        order.customerPhone,
        ...order.items.expand(
          (item) => [item.productNameAr, item.productNameEn],
        ),
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();
  }

  void _openOrderDetails(BuildContext context, OrderEntity order, bool wide) {
    if (wide) {
      setState(() => _selectedOrderId = order.id);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.92,
        child: _AdminOrderDetailsPanel(
          order: order,
          isSaving: widget.isSaving,
          onUpdateStatus: (status) {
            di.sl<AdminCubit>().setOrderStatus(order.id, status);
            Navigator.pop(sheetContext);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final filtered = _filteredOrders();
    OrderEntity? selectedOrder;
    for (final order in filtered) {
      if (order.id == _selectedOrderId) {
        selectedOrder = order;
        break;
      }
    }
    selectedOrder ??= filtered.isEmpty ? null : filtered.first;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('orders'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              Text(
                '${filtered.length} / ${widget.orders.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: s.t('searchOrders'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: s.t('clear'),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('${s.t('all')} (${widget.orders.length})'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...OrderStatus.values.map((status) {
                  final count = widget.orders
                      .where((order) => order.status == status)
                      .length;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text('${s.t(status.labelKey)} ($count)'),
                      selected: _statusFilter == status,
                      onSelected: (_) => setState(() => _statusFilter = status),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: filtered.isEmpty
                ? EmptyView(
                    title: widget.orders.isEmpty
                        ? s.t('noOrders')
                        : s.t('noMatchingOrders'),
                    subtitle: s.t('noOrdersSubtitle'),
                    icon: Icons.receipt_long_outlined,
                  )
                : wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _OrderList(
                          orders: filtered,
                          selectedOrderId: selectedOrder?.id,
                          onSelect: (order) =>
                              _openOrderDetails(context, order, true),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 4,
                        child: selectedOrder == null
                            ? const SizedBox.shrink()
                            : _AdminOrderDetailsPanel(
                                order: selectedOrder,
                                isSaving: widget.isSaving,
                                onUpdateStatus: (status) => di
                                    .sl<AdminCubit>()
                                    .setOrderStatus(selectedOrder!.id, status),
                              ),
                      ),
                    ],
                  )
                : _OrderList(
                    orders: filtered,
                    selectedOrderId: null,
                    onSelect: (order) =>
                        _openOrderDetails(context, order, false),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BespokeOrdersView extends StatefulWidget {
  const _BespokeOrdersView({required this.orders, required this.isSaving});

  final List<OrderEntity> orders;
  final bool isSaving;

  @override
  State<_BespokeOrdersView> createState() => _BespokeOrdersViewState();
}

class _BespokeOrdersViewState extends State<_BespokeOrdersView> {
  String? _selectedOrderId;
  OrderStatus? _statusFilter;

  List<OrderEntity> get _customOrders => widget.orders
      .where(
        (order) =>
            order.items.any((item) => item.customizationLines.isNotEmpty),
      )
      .toList();

  List<OrderEntity> get _visibleOrders => _customOrders
      .where((order) => _statusFilter == null || order.status == _statusFilter)
      .toList();

  void _openOrder(BuildContext context, OrderEntity order, bool wide) {
    if (wide) {
      setState(() => _selectedOrderId = order.id);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.92,
        child: _AdminOrderDetailsPanel(
          order: order,
          isSaving: widget.isSaving,
          onUpdateStatus: (status) {
            di.sl<AdminCubit>().setOrderStatus(order.id, status);
            Navigator.pop(sheetContext);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final orders = _visibleOrders;
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    OrderEntity? selectedOrder;
    for (final order in orders) {
      if (order.id == _selectedOrderId) {
        selectedOrder = order;
        break;
      }
    }
    selectedOrder ??= orders.isEmpty ? null : orders.first;
    final activeCount = _customOrders
        .where(
          (order) =>
              order.status != OrderStatus.delivered &&
              order.status != OrderStatus.cancelled,
        )
        .length;
    final preparingCount = _customOrders
        .where((order) => order.status == OrderStatus.preparing)
        .length;
    final averageValue = _customOrders.isEmpty
        ? 0
        : _customOrders.fold<double>(0, (total, order) => total + order.total) /
              _customOrders.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.t('bespokeOrders'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _ProductMetric(
                label: s.t('activeBespokeOrders'),
                value: '$activeCount',
                icon: Icons.auto_awesome_outlined,
              ),
              _ProductMetric(
                label: s.t('preparingOrders'),
                value: '$preparingCount',
                icon: Icons.content_cut_rounded,
              ),
              _ProductMetric(
                label: s.t('averageOrderValue'),
                value: s.money(averageValue),
                icon: Icons.payments_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('${s.t('all')} (${_customOrders.length})'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...OrderStatus.values.map((status) {
                  final count = _customOrders
                      .where((order) => order.status == status)
                      .length;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text('${s.t(status.labelKey)} ($count)'),
                      selected: _statusFilter == status,
                      onSelected: (_) => setState(() => _statusFilter = status),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: orders.isEmpty
                ? EmptyView(
                    title: _customOrders.isEmpty
                        ? s.t('noActiveOrders')
                        : s.t('noMatchingOrders'),
                    subtitle: s.t('bespokeOrders'),
                    icon: Icons.auto_awesome_outlined,
                  )
                : wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _OrderList(
                          orders: orders,
                          selectedOrderId: selectedOrder?.id,
                          onSelect: (order) => _openOrder(context, order, true),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 4,
                        child: selectedOrder == null
                            ? const SizedBox.shrink()
                            : _AdminOrderDetailsPanel(
                                order: selectedOrder,
                                isSaving: widget.isSaving,
                                onUpdateStatus: (status) => di
                                    .sl<AdminCubit>()
                                    .setOrderStatus(selectedOrder!.id, status),
                              ),
                      ),
                    ],
                  )
                : _OrderList(
                    orders: orders,
                    selectedOrderId: null,
                    onSelect: (order) => _openOrder(context, order, false),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({
    required this.orders,
    required this.selectedOrderId,
    required this.onSelect,
  });

  final List<OrderEntity> orders;
  final String? selectedOrderId;
  final ValueChanged<OrderEntity> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return ListView.separated(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final order = orders[index];
        final orderNumber = order.orderNumber.isNotEmpty
            ? order.orderNumber
            : order.id.substring(0, order.id.length.clamp(0, 8));
        return Card(
          color: order.id == selectedOrderId
              ? AppColors.secondaryContainer
              : null,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelect(order),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#$orderNumber',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          order.customerName.isEmpty
                              ? order.customerPhone
                              : order.customerName,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${order.items.length} ${s.t('items')} · ${s.t(order.status.labelKey)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.money(order.total),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AdminOrderDetailsPanel extends StatefulWidget {
  const _AdminOrderDetailsPanel({
    required this.order,
    required this.isSaving,
    required this.onUpdateStatus,
  });

  final OrderEntity order;
  final bool isSaving;
  final ValueChanged<OrderStatus> onUpdateStatus;

  @override
  State<_AdminOrderDetailsPanel> createState() =>
      _AdminOrderDetailsPanelState();
}

class _AdminOrderDetailsPanelState extends State<_AdminOrderDetailsPanel> {
  late OrderStatus _nextStatus;

  @override
  void initState() {
    super.initState();
    _nextStatus = widget.order.status;
  }

  @override
  void didUpdateWidget(covariant _AdminOrderDetailsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.status != widget.order.status) {
      _nextStatus = widget.order.status;
    }
  }

  String _addressValue(String key) {
    final value = widget.order.addressSnapshot[key];
    return value is String ? value.trim() : '';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final order = widget.order;
    final orderNumber = order.orderNumber.isNotEmpty
        ? order.orderNumber
        : order.id.substring(0, order.id.length.clamp(0, 8));
    final addressParts = [
      _addressValue('delivery_city'),
      _addressValue('delivery_district'),
      _addressValue('delivery_street'),
      _addressValue('delivery_building'),
      _addressValue('delivery_floor'),
      _addressValue('delivery_apartment'),
      _addressValue('delivery_landmark'),
    ].where((part) => part.isNotEmpty).toList();
    final giftMessage = order.giftSnapshot['gift_message'];
    final allowedStatuses = [order.status, ...order.status.allowedNextStatuses];

    return Card(
      margin: EdgeInsets.zero,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.t('orderNumber')} #$orderNumber',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Chip(label: Text(s.t(order.status.labelKey))),
              ],
            ),
            const Divider(height: 24),
            _OrderDetailSection(
              title: s.t('recipientDetails'),
              icon: Icons.person_outline_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.customerName.isEmpty
                        ? s.t('customer')
                        : order.customerName,
                  ),
                  if (order.customerPhone.isNotEmpty) Text(order.customerPhone),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('deliveryAddressDetails'),
              icon: Icons.location_on_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (addressParts.isEmpty)
                    Text(s.t('noDeliveryAddress'))
                  else
                    ...addressParts.map(
                      (part) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(part),
                      ),
                    ),
                  if (order.deliveryDate.isNotEmpty ||
                      order.deliveryTimeSlot.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        [
                          order.deliveryDate,
                          order.deliveryTimeSlot,
                        ].where((value) => value.isNotEmpty).join(' · '),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('orderItems'),
              icon: Icons.local_florist_outlined,
              child: order.items.isEmpty
                  ? Text(s.t('noProducts'))
                  : Column(
                      children: order.items.map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.name(s.isArabic)} × ${item.quantity}',
                                    ),
                                    for (final line in item.customizationLines)
                                      Text(
                                        '• $line',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(s.money(item.computedLineTotal)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
            if (giftMessage is String && giftMessage.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              _OrderDetailSection(
                title: s.t('giftMessage'),
                icon: Icons.mail_outline_rounded,
                child: Text(giftMessage),
              ),
            ],
            if (order.deliveryInstructions.isNotEmpty) ...[
              const SizedBox(height: 16),
              _OrderDetailSection(
                title: s.t('deliveryInstructions'),
                icon: Icons.notes_rounded,
                child: Text(order.deliveryInstructions),
              ),
            ],
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('paymentMethod'),
              icon: Icons.payments_outlined,
              child: Text(
                order.paymentMethod == 'cash_on_delivery'
                    ? s.t('cashOnDelivery')
                    : order.paymentMethod,
              ),
            ),
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('total'),
              icon: Icons.receipt_long_outlined,
              child: Column(
                children: [
                  _OrderAmountRow(
                    label: s.t('subtotal'),
                    amount: order.subtotal,
                  ),
                  _OrderAmountRow(
                    label: s.t('deliveryFee'),
                    amount: order.deliveryFee,
                  ),
                  if (order.discount > 0)
                    _OrderAmountRow(
                      label: s.t('discount'),
                      amount: -order.discount,
                    ),
                  const Divider(height: 18),
                  _OrderAmountRow(
                    label: s.t('grandTotal'),
                    amount: order.total,
                    emphasize: true,
                  ),
                ],
              ),
            ),
            if (order.events.isNotEmpty) ...[
              const SizedBox(height: 16),
              _OrderDetailSection(
                title: s.t('orderStatus'),
                icon: Icons.history_rounded,
                child: Column(
                  children: order.events.map((event) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(
                        Icons.circle,
                        size: 10,
                        color: AppColors.sage,
                      ),
                      title: Text(s.t(event.status.labelKey)),
                      subtitle: event.note.isEmpty ? null : Text(event.note),
                    );
                  }).toList(),
                ),
              ),
            ],
            if (order.status.allowedNextStatuses.isNotEmpty) ...[
              const SizedBox(height: 18),
              DropdownButtonFormField<OrderStatus>(
                initialValue: _nextStatus,
                decoration: InputDecoration(
                  labelText: s.t('updateStatus'),
                  border: const OutlineInputBorder(),
                ),
                items: allowedStatuses
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(s.t(status.labelKey)),
                      ),
                    )
                    .toList(),
                onChanged: widget.isSaving
                    ? null
                    : (status) {
                        if (status != null) {
                          setState(() => _nextStatus = status);
                        }
                      },
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: widget.isSaving || _nextStatus == order.status
                    ? null
                    : () => widget.onUpdateStatus(_nextStatus),
                icon: widget.isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
                label: Text(s.t('updateStatus')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderDetailSection extends StatelessWidget {
  const _OrderDetailSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: AppColors.forest),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _OrderAmountRow extends StatelessWidget {
  const _OrderAmountRow({
    required this.label,
    required this.amount,
    this.emphasize = false,
  });

  final String label;
  final double amount;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = emphasize
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(AppStrings.of(context).money(amount), style: style),
        ],
      ),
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

class _InventoryView extends StatefulWidget {
  const _InventoryView({required this.products, required this.flowerStock});

  final List<ProductEntity> products;
  final List<FlowerStockEntity> flowerStock;

  @override
  State<_InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<_InventoryView> {
  final _searchController = TextEditingController();
  bool _lowStockOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _adjustFlowerQuantity(FlowerStockEntity stem) async {
    final s = AppStrings.read(context);
    final controller = TextEditingController(text: '${stem.quantity}');
    final formKey = GlobalKey<FormState>();
    final quantity = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${s.t('adjustStock')} · ${stem.name(s.isArabic)}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: s.t('quantity')),
            validator: (value) {
              final parsed = int.tryParse(value?.trim() ?? '');
              if (parsed == null || parsed < 0) {
                return s.t('stockMustBeNonNegative');
              }
              if (parsed < stem.reservedQuantity) {
                return s.t('quantityBelowReserved');
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, int.parse(controller.text.trim()));
              }
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (quantity == null) return;

    final saved = await di.sl<AdminCubit>().updateFlowerStockQuantity(
      stem.id,
      quantity,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t(saved ? 'success' : 'errorGeneric'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final lowStockCount = widget.flowerStock
        .where((stem) => stem.available <= 5)
        .length;
    final totalStems = widget.flowerStock.fold<int>(
      0,
      (total, stem) => total + stem.quantity,
    );
    final reservedStems = widget.flowerStock.fold<int>(
      0,
      (total, stem) => total + stem.reservedQuantity,
    );
    final availableStems = widget.flowerStock.fold<int>(
      0,
      (total, stem) => total + stem.available,
    );
    final query = _searchController.text.trim().toLowerCase();
    final filteredProducts = widget.products.where((product) {
      if (_lowStockOnly && product.stock > 5) return false;
      if (query.isEmpty) return true;
      return [
        product.id,
        product.nameAr,
        product.nameEn,
        product.categoryNameAr,
        product.categoryNameEn,
      ].join(' ').toLowerCase().contains(query);
    }).toList()..sort((a, b) => a.stock.compareTo(b.stock));

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 24),
      children: [
        Text(
          s.t('flowerStock'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        const _ColdStorageSopCard(),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _ProductMetric(
              label: s.t('totalStems'),
              value: '$totalStems',
              icon: Icons.local_florist_outlined,
            ),
            _ProductMetric(
              label: s.t('reservedQuantity'),
              value: '$reservedStems',
              icon: Icons.bookmark_border_rounded,
            ),
            _ProductMetric(
              label: s.t('availableStems'),
              value: '$availableStems',
              icon: Icons.inventory_2_outlined,
            ),
            _ProductMetric(
              label: s.t('lowStock'),
              value: '$lowStockCount',
              icon: Icons.warning_amber_rounded,
              alert: lowStockCount > 0,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.flowerStock.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              s.t('noFlowerStock'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(s.t('flowerStock'))),
                  DataColumn(label: Text(s.t('quantity'))),
                  DataColumn(label: Text(s.t('reservedQuantity'))),
                  DataColumn(label: Text(s.t('availableStems'))),
                  DataColumn(label: Text(s.t('edit'))),
                ],
                rows: widget.flowerStock.map((stem) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_florist_outlined,
                              color: AppColors.forest,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(stem.name(s.isArabic)),
                          ],
                        ),
                      ),
                      DataCell(Text('${stem.quantity}')),
                      DataCell(Text('${stem.reservedQuantity}')),
                      DataCell(
                        Text(
                          '${stem.available}',
                          style: TextStyle(
                            color: stem.available <= 5
                                ? AppColors.danger
                                : AppColors.forest,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(
                        IconButton(
                          tooltip: s.t('adjustStock'),
                          onPressed: () => _adjustFlowerQuantity(stem),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        const SizedBox(height: 18),
        Text(
          s.t('productsInventory'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: s.t('searchInventory'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: s.t('clear'),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilterChip(
          label: Text(s.t('showLowStockOnly')),
          selected: _lowStockOnly,
          onSelected: (value) => setState(() => _lowStockOnly = value),
        ),
        if (filteredProducts.isEmpty)
          SizedBox(
            height: 180,
            child: EmptyView(
              title: widget.products.isEmpty
                  ? s.t('noInventory')
                  : s.t('noInventoryMatches'),
              subtitle: widget.products.isEmpty
                  ? s.t('addProduct')
                  : s.t('clearFilters'),
            ),
          )
        else
          ...filteredProducts.map((product) {
            return Card(
              child: ListTile(
                onTap: () =>
                    context.push('/admin/products/form', extra: product),
                leading: AppImage(
                  url: product.coverImage ?? '',
                  width: 52,
                  height: 52,
                  borderRadius: 10,
                ),
                title: Text(product.name(s.isArabic)),
                subtitle: Text(
                  '${product.categoryName(s.isArabic)} · '
                  '${s.t('availableStock')}: ${product.stock}',
                ),
                trailing: IconButton(
                  tooltip: s.t('adjustStock'),
                  onPressed: () =>
                      context.push('/admin/products/form', extra: product),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ),
            );
          }),
      ],
    );
  }
}
