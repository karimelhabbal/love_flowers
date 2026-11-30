import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/entities/cart_item.dart';
import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  @override
  void initState() {
    super.initState();
    if (di.sl<AuthCubit>().state.isAuthenticated) {
      di.sl<CartCubit>().load();
    } else {
      di.sl<CartCubit>().showGuestCart();
    }
  }

  Future<void> _editGift(
    BuildContext context,
    String itemId,
    String current,
  ) async {
    final s = AppStrings.read(context);
    final controller = TextEditingController(text: current);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('giftOptions')),
        content: AppTextField(
          label: s.t('writeMessage'),
          hint: s.t('giftMessageHint'),
          controller: controller,
          maxLines: 3,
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
    if (saved == true) {
      await di.sl<CartCubit>().updateGift(
        itemId: itemId,
        giftMessage: controller.text.trim(),
      );
    }
    controller.dispose();
  }

  Future<void> _confirmClear(BuildContext context) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('clearCartTitle')),
        content: Text(s.t('clearCartConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('clear')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await di.sl<CartCubit>().clear();
    }
  }

  void _checkout(BuildContext context) {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      goToLogin(context, returnTo: '/checkout');
      return;
    }
    context.push('/checkout');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<CartCubit, CartState>(
          builder: (context, state) {
            final loading =
                state.status == CartStatus.loading ||
                state.status == CartStatus.initial;
            return Column(
              children: [
                _CartHeader(
                  count: state.items.fold<int>(
                    0,
                    (total, item) => total + item.quantity,
                  ),
                  showClear: state.items.isNotEmpty && !loading,
                  onClear: () => _confirmClear(context),
                ),
                Expanded(
                  child: loading
                      ? const LoadingView()
                      : state.status == CartStatus.failure
                      ? ErrorView(
                          message: state.message ?? s.t('errorGeneric'),
                          onRetry: () => di.sl<CartCubit>().load(),
                        )
                      : state.items.isEmpty
                      ? _EmptyCart(onExplore: () => context.go('/shop'))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          children: [
                            const _ColdDeliveryBanner(),
                            const SizedBox(height: 16),
                            for (final item in state.items)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _CartItemCard(
                                  item: item,
                                  onQuantity: (value) => di
                                      .sl<CartCubit>()
                                      .updateQuantity(item.id, value),
                                  onGift: () => _editGift(
                                    context,
                                    item.id,
                                    item.giftMessage,
                                  ),
                                  onRemove: () =>
                                      di.sl<CartCubit>().remove(item.id),
                                ),
                              ),
                            const SizedBox(height: 6),
                            _SummaryCard(subtotal: state.subtotal),
                          ],
                        ),
                ),
                if (!loading && state.items.isNotEmpty)
                  _CheckoutBar(
                    total: state.subtotal,
                    onCheckout: () => _checkout(context),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CartHeader extends StatelessWidget {
  const _CartHeader({
    required this.count,
    required this.showClear,
    required this.onClear,
  });

  final int count;
  final bool showClear;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('cart'),
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (count > 0)
                  Text(
                    '$count ${s.t('cartItemsCount')}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.muted),
                  ),
              ],
            ),
          ),
          if (showClear)
            TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              label: Text(s.t('clear')),
            ),
        ],
      ),
    );
  }
}

class _ColdDeliveryBanner extends StatelessWidget {
  const _ColdDeliveryBanner();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.ac_unit_rounded, color: AppColors.forest, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('coldDeliveryTitle'),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  s.t('coldDeliveryBody'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.forestDark.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onQuantity,
    required this.onGift,
    required this.onRemove,
  });

  final CartItemEntity item;
  final ValueChanged<int> onQuantity;
  final VoidCallback onGift;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final custom =
        item.selections.isNotEmpty || item.variantName(s.isArabic).isNotEmpty;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AppImage(url: item.imageUrl ?? '', width: 94, height: 118),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name(s.isArabic),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        onPressed: onRemove,
                        tooltip: s.t('remove'),
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 32,
                          height: 32,
                        ),
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  if (custom)
                    Padding(
                      padding: const EdgeInsets.only(top: 2, bottom: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.blush,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          s.t('customItemLabel'),
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.roseInk,
                          ),
                        ),
                      ),
                    ),
                  if (item.variantName(s.isArabic).isNotEmpty)
                    Text(
                      item.variantName(s.isArabic),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  for (final selection in item.selections.take(3))
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.spa_outlined,
                            size: 12,
                            color: AppColors.sage,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              selection.label(s.isArabic),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          if (selection.amount != 0)
                            Text(
                              s.money(selection.amount),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  if (item.selections.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '+${item.selections.length - 3}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (item.giftMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '"${item.giftMessage}"',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _QuantityControl(
                        quantity: item.quantity,
                        onChanged: onQuantity,
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            s.money(item.lineTotal),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: AppColors.forest,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          if (item.quantity > 1)
                            Text(
                              '${s.money(item.unitPrice)} × ${item.quantity}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    fontSize: 10,
                                    color: AppColors.muted,
                                  ),
                            ),
                        ],
                      ),
                      IconButton(
                        onPressed: onGift,
                        tooltip: s.t('giftOptions'),
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.edit_note_rounded,
                          size: 20,
                          color: AppColors.sage,
                        ),
                      ),
                    ],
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

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({required this.quantity, required this.onChanged});

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: s.t('decrease'),
            onPressed: () => onChanged(quantity - 1),
            icon: const Icon(Icons.remove_rounded, size: 15),
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
          ),
          Text(
            '$quantity',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          IconButton(
            tooltip: s.t('increase'),
            onPressed: () => onChanged(quantity + 1),
            icon: const Icon(Icons.add_rounded, size: 15),
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.subtotal});

  final double subtotal;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('orderSummary'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _SummaryRow(label: s.t('subtotal'), value: s.money(subtotal)),
            _SummaryRow(label: s.t('deliveryFee'), value: s.t('feeAtCheckout')),
            _SummaryRow(label: s.t('vatIncluded'), value: s.t('fullyIncluded')),
            const Divider(height: 20),
            _SummaryRow(
              label: s.t('orderTotal'),
              value: s.money(subtotal),
              bold: true,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.payments_outlined,
                    size: 16,
                    color: AppColors.sage,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.t('cashOnlyNotice'),
                      style: Theme.of(context).textTheme.bodySmall,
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            label,
            style: bold
                ? Theme.of(context).textTheme.titleMedium
                : Theme.of(context).textTheme.bodyMedium,
          ),
          const Spacer(),
          Text(
            value,
            style:
                (bold
                        ? Theme.of(context).textTheme.titleMedium
                        : Theme.of(context).textTheme.bodyMedium)
                    ?.copyWith(
                      fontWeight: bold ? FontWeight.w700 : null,
                      color: bold ? AppColors.forest : null,
                    ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.total, required this.onCheckout});

  final double total;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('orderTotal'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    s.money(total),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: onCheckout,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.forest,
              foregroundColor: AppColors.white,
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.shopping_bag_outlined, size: 18),
            label: Text(s.t('proceedCheckout')),
          ),
        ],
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: const BoxDecoration(
                color: AppColors.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 44,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.t('emptyCart'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              s.t('emptyCartSubtitle'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onExplore,
              icon: const Icon(Icons.local_florist_outlined, size: 18),
              label: Text(s.t('continueShopping')),
            ),
          ],
        ),
      ),
    );
  }
}
