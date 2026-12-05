import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/catalog/domain/entities/category.dart';
import '../../../features/catalog/domain/entities/product.dart';
import 'admin_shared_widgets.dart';

class AdminProductsView extends StatelessWidget {
  const AdminProductsView({
    super.key,
    required this.products,
    required this.categories,
  });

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
                        AdminMetricCard(
                          label: s.t('totalProducts'),
                          value: '${products.length}',
                          icon: Icons.local_florist_outlined,
                        ),
                        AdminMetricCard(
                          label: s.t('lowStock'),
                          value: '$lowStockCount',
                          icon: Icons.warning_amber_rounded,
                          alert: lowStockCount > 0,
                        ),
                        AdminMetricCard(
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
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              20,
                              0,
                              20,
                              8,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLow,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Text(
                                      s.t('products'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      s.t('category'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s.t('price'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s.t('stock'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s.t('status'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  const SizedBox(width: 84),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: ListView.separated(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                20,
                                0,
                                20,
                                20,
                              ),
                              itemCount: filteredProducts.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final product = filteredProducts[index];
                                if (MediaQuery.sizeOf(context).width < 620) {
                                  return _CompactProductTile(
                                    product: product,
                                    onEdit: () =>
                                        _editor(context, product: product),
                                  );
                                }
                                return Card(
                                  margin: EdgeInsets.zero,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 4,
                                          child: Row(
                                            children: [
                                              AppImage(
                                                url: product.coverImage ?? '',
                                                width: 48,
                                                height: 48,
                                                borderRadius: 10,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      product.name(s.isArabic),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .labelLarge,
                                                    ),
                                                    Text(
                                                      product.name(!s.isArabic),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall
                                                          ?.copyWith(
                                                            color:
                                                                AppColors.muted,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            product.categoryName(s.isArabic),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            s.money(product.effectivePrice),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            '${product.stock}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: product.stock <= 5
                                                      ? AppColors.danger
                                                      : null,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Align(
                                            alignment: AlignmentDirectional
                                                .centerStart,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: product.isActive
                                                    ? AppColors
                                                          .secondaryContainer
                                                    : AppColors
                                                          .surfaceContainer,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                s.t(
                                                  product.isActive
                                                      ? 'active'
                                                      : 'inactive',
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: AppColors.forestDark,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => context.push(
                                            '/admin/products/${product.id}/variants',
                                            extra: product,
                                          ),
                                          icon: const Icon(
                                            Icons.tune_rounded,
                                            size: 18,
                                          ),
                                          tooltip: s.t('variants'),
                                        ),
                                        IconButton(
                                          onPressed: () => context.push(
                                            '/admin/products/${product.id}/options',
                                            extra: product,
                                          ),
                                          icon: const Icon(
                                            Icons.checklist_outlined,
                                            size: 18,
                                          ),
                                          tooltip: s.t('options'),
                                        ),
                                        IconButton(
                                          onPressed: () => context.push(
                                            '/admin/products/${product.id}/addons',
                                            extra: product,
                                          ),
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                            size: 18,
                                          ),
                                          tooltip: s.t('addons'),
                                        ),
                                        IconButton(
                                          onPressed: () => _editor(
                                            context,
                                            product: product,
                                          ),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                          ),
                                          tooltip: s.t('edit'),
                                        ),
                                        IconButton(
                                          onPressed: () =>
                                              confirmAndDeleteProduct(
                                                context,
                                                productId: product.id,
                                              ),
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
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Phone layout for the product list. The desktop table squeezes five
/// columns into a fixed Row, which becomes unreadable below ~620px.
class _CompactProductTile extends StatelessWidget {
  const _CompactProductTile({required this.product, required this.onEdit});

  final ProductEntity product;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = context.isDarkMode;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppImage(
                  url: product.coverImage ?? '',
                  width: 44,
                  height: 44,
                  borderRadius: 10,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name(s.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        product.name(!s.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: dark ? AppColors.darkMuted : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  tooltip: s.t('edit'),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
                IconButton(
                  onPressed: () =>
                      confirmAndDeleteProduct(context, productId: product.id),
                  tooltip: s.t('delete'),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => context.push(
                    '/admin/products/${product.id}/variants',
                    extra: product,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 14),
                  label: Text(s.t('variants')),
                ),
                TextButton.icon(
                  onPressed: () => context.push(
                    '/admin/products/${product.id}/options',
                    extra: product,
                  ),
                  icon: const Icon(Icons.checklist_outlined, size: 14),
                  label: Text(s.t('options')),
                ),
                TextButton.icon(
                  onPressed: () => context.push(
                    '/admin/products/${product.id}/addons',
                    extra: product,
                  ),
                  icon: const Icon(Icons.add_circle_outline, size: 14),
                  label: Text(s.t('addons')),
                ),
                Text(
                  product.categoryName(s.isArabic),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  s.money(product.effectivePrice),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${product.stock} ${s.t('stock')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: product.stock <= 5 ? AppColors.danger : null,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: product.isActive
                        ? (dark
                              ? AppColors.primaryContainer
                              : AppColors.secondaryContainer)
                        : (dark
                              ? AppColors.darkOutline
                              : AppColors.surfaceContainer),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s.t(product.isActive ? 'active' : 'inactive'),
                    style: TextStyle(
                      fontSize: 10,
                      color: dark ? AppColors.darkText : AppColors.forestDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
