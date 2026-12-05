import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/localization/locale_cubit.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/theme_cubit.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../catalog/domain/services/store_copy.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/presentation/cubit/orders_cubit.dart';
import '../../../orders/presentation/cubit/orders_state.dart';
import '../../domain/entities/app_user.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    // Load once per page visit, not on every rebuild of this widget.
    di.sl<OrdersCubit>().load();
    di.sl<FavoritesCubit>()
      ..load()
      ..loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: di.sl<OrdersCubit>()),
        BlocProvider.value(value: di.sl<FavoritesCubit>()),
      ],
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, auth) {
        final user = auth.user;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: BlocBuilder<OrdersCubit, OrdersState>(
              builder: (context, ordersState) {
                return BlocBuilder<FavoritesCubit, FavoritesState>(
                  builder: (context, favorites) {
                    final activeOrders = ordersState.orders
                        .where(
                          (order) =>
                              order.status != OrderStatus.delivered &&
                              order.status != OrderStatus.cancelled,
                        )
                        .toList();
                    final activeOrder = activeOrders.isEmpty
                        ? null
                        : activeOrders.first;
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: [
                        _ProfileHeader(userName: user?.displayName ?? ''),
                        const SizedBox(height: 14),
                        if (user == null)
                          _GuestCard(
                            onLogin: () =>
                                goToLogin(context, returnTo: '/profile'),
                          )
                        else ...[
                          _IdentityCard(
                            user: user,
                            onEdit: () => _showEditDialog(
                              context,
                              user.fullName,
                              user.phone,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.local_shipping_outlined,
                                  label: s.t('activeOrdersStat'),
                                  value: '${activeOrders.length}',
                                  onTap: () => context.push('/orders'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.favorite_border_rounded,
                                  label: s.t('savedBouquetsStat'),
                                  value: '${favorites.products.length}',
                                  onTap: () => context.push('/favorites'),
                                ),
                              ),
                            ],
                          ),
                          if (user.phone.trim().isEmpty) ...[
                            const SizedBox(height: 14),
                            _CompletePhoneCard(
                              onTap: () => _showPhoneDialog(context),
                            ),
                          ],
                          if (activeOrder != null) ...[
                            const SizedBox(height: 14),
                            _ActiveOrderCard(
                              order: activeOrder,
                              onTap: () =>
                                  context.push('/orders/${activeOrder.id}'),
                            ),
                          ],
                        ],
                        const SizedBox(height: 22),
                        Text(
                          s.t('quickAccess'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _QuickCard(
                                icon: Icons.receipt_long_outlined,
                                label: s.t('myOrders'),
                                onTap: () => context.push('/orders'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QuickCard(
                                icon: Icons.favorite_border_rounded,
                                label: s.t('favorites'),
                                onTap: () => context.push('/favorites'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QuickCard(
                                icon: Icons.location_on_outlined,
                                label: s.t('addresses'),
                                onTap: () => context.push('/addresses'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          s.t('accountSettings'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _SettingTile(
                                icon: Icons.location_on_outlined,
                                label: s.t('addresses'),
                                onTap: () => context.push('/addresses'),
                              ),
                              _SettingTile(
                                icon: Icons.translate_rounded,
                                label: s.t('appLanguage'),
                                value: s.isArabic ? 'العربية' : 'English',
                                onTap: () => context
                                    .read<LocaleCubit>()
                                    .toggleLanguage(),
                              ),
                              _SettingTile(
                                icon: Icons.notifications_none_rounded,
                                label: s.t('notificationsTitle'),
                                onTap: () => context.push('/notifications'),
                              ),
                              _SettingTile(
                                icon: Icons.storefront_outlined,
                                label: s.t('storeLocation'),
                                onTap: () => context.push('/store-location'),
                              ),
                              _SettingTile(
                                icon: Icons.info_outline_rounded,
                                label: s.t('aboutUs'),
                                onTap: () => context.go('/about'),
                              ),
                              _SettingTile(
                                icon: Icons.privacy_tip_outlined,
                                label: s.t('privacy'),
                                onTap: () => context.go('/privacy'),
                              ),
                              _SettingTile(
                                icon: Icons.contact_support_outlined,
                                label: s.t('contactUs'),
                                onTap: () => context.go('/contact'),
                              ),
                              _SettingTile(
                                icon: Icons.eco_outlined,
                                label: s.t('careGuarantee'),
                                onTap: () => _showInfo(
                                  context,
                                  s.t('careGuarantee'),
                                  s.t('careGuaranteeBody'),
                                  blockKey: 'care_guarantee_body',
                                ),
                              ),
                              _SettingTile(
                                icon: Icons.support_agent_rounded,
                                label: s.t('helpSupport'),
                                onTap: () => _showInfo(
                                  context,
                                  s.t('helpSupport'),
                                  s.t('helpSupportBody'),
                                  blockKey: 'help_support_body',
                                ),
                              ),
                              BlocBuilder<ThemeCubit, ThemeMode>(
                                builder: (context, mode) => _SettingTile(
                                  icon: Icons.brightness_6_outlined,
                                  label: s.t('theme'),
                                  value: s.t(switch (mode) {
                                    ThemeMode.system => 'themeSystem',
                                    ThemeMode.light => 'themeLight',
                                    ThemeMode.dark => 'themeDark',
                                  }),
                                  onTap: () =>
                                      context.read<ThemeCubit>().setMode(
                                        mode == ThemeMode.light
                                            ? ThemeMode.dark
                                            : ThemeMode.light,
                                      ),
                                ),
                              ),
                              if (auth.isAdmin)
                                _SettingTile(
                                  icon: Icons.admin_panel_settings_outlined,
                                  label: s.t('dashboard'),
                                  onTap: () => context.go('/admin'),
                                ),
                            ],
                          ),
                        ),
                        if (user != null) ...[
                          const SizedBox(height: 18),
                          OutlinedButton.icon(
                            onPressed: () {
                              context.read<AuthCubit>().signOut();
                              context.go('/home');
                            },
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: Text(s.t('logout')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(color: AppColors.danger),
                              minimumSize: const Size.fromHeight(48),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Text(
                          s.t('footerTagline'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.mutedText),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _showInfo(
    BuildContext context,
    String title,
    String body, {
    String? blockKey,
  }) async {
    final copy = blockKey != null && di.sl.isRegistered<StoreCopy>()
        ? di.sl<StoreCopy>()
        : null;
    final strings = AppStrings.read(context);
    final resolved = copy == null
        ? body
        : copy.text(
            blockKey!,
            body,
            isArabic: strings.isArabic,
          );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(resolved),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.read(context).t('close')),
          ),
        ],
      ),
    );
  }

  Future<void> _showPhoneDialog(BuildContext context) async {
    final s = AppStrings.read(context);
    final phone = TextEditingController(
      text: di.sl<AuthCubit>().state.user?.phone ?? '',
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('completePhoneTitle')),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.t('completePhoneBody'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: s.t('phone'),
                hint: s.t('phoneHint'),
                controller: phone,
                keyboardType: TextInputType.phone,
                validator: (value) =>
                    Validators.phone(value, message: s.t('validationError')),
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
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context, true);
              }
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    if (saved == true) {
      final ok = await di.sl<AuthCubit>().updateProfile(
        phone: phone.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t(ok ? 'success' : 'errorGeneric')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    phone.dispose();
  }

  Future<void> _showEditDialog(
    BuildContext context,
    String fullName,
    String phone,
  ) async {
    final s = AppStrings.read(context);
    final name = TextEditingController(text: fullName);
    final mobile = TextEditingController(text: phone);
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('editProfile')),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                label: s.t('fullName'),
                controller: name,
                validator: (value) =>
                    Validators.required(value, message: s.t('validationError')),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: s.t('phone'),
                controller: mobile,
                keyboardType: TextInputType.phone,
                validator: (value) =>
                    Validators.phone(value, message: s.t('validationError')),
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
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context, true);
              }
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    if (saved == true) {
      final ok = await di.sl<AuthCubit>().updateProfile(
        fullName: name.text.trim(),
        phone: mobile.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t(ok ? 'success' : 'errorGeneric')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    name.dispose();
    mobile.dispose();
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.userName});

  final String userName;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('profile'),
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                userName.isEmpty ? s.t('welcome') : userName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.mutedText),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => context.read<LocaleCubit>().toggleLanguage(),
          child: Text(
            s.isArabic ? 'EN' : 'عربي',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: s.t('notifications'),
          onPressed: () => context.push('/notifications'),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
      ],
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.user, required this.onEdit});

  final AppUser user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final initial = user.displayName.toString().trim().isEmpty
        ? '?'
        : user.displayName.toString().trim().characters.first;
    final since = user.createdAt == null
        ? ''
        : '${s.t('memberSince')} ${DateFormat('yyyy').format(user.createdAt!)}';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.secondaryContainer,
              child: Text(
                initial,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.forestDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName.toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (since.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_outlined,
                            size: 13,
                            color: AppColors.sage,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            since,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.mutedText),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  if (user.phone.toString().isNotEmpty)
                    _ContactLine(
                      icon: Icons.phone_iphone_rounded,
                      value: user.phone.toString(),
                    ),
                  _ContactLine(
                    icon: Icons.mail_outline_rounded,
                    value: user.email.toString(),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEdit,
              tooltip: s.t('editProfile'),
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: context.mutedText),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(s.t('welcome'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            FilledButton(onPressed: onLogin, child: Text(s.t('login'))),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: AppColors.forest),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: context.mutedText, fontSize: 10),
                    ),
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

class _CompletePhoneCard extends StatelessWidget {
  const _CompletePhoneCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.secondaryContainer.withValues(alpha: 0.5),
      child: ListTile(
        onTap: onTap,
        leading: const Icon(
          Icons.phone_iphone_rounded,
          color: AppColors.forest,
        ),
        title: Text(
          s.t('completePhoneTitle'),
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        subtitle: Text(
          s.t('completePhoneBody'),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.ink),
        ),
        trailing: TextButton(onPressed: onTap, child: Text(s.t('addPhone'))),
      ),
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({required this.order, required this.onTap});

  final OrderEntity order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final item = order.items.isEmpty ? null : order.items.first;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1F3427), Color(0xFF354B3D)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_florist_outlined,
                size: 18,
                color: AppColors.secondaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.t('orderInProgress'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  s.t(order.status.labelKey),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forestDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item?.name(s.isArabic) ?? s.t('yourOrder'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: AppColors.white),
          ),
          if (order.deliveryTimeSlot.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${s.t('expectedDelivery')}: ${order.deliveryTimeSlot}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.white.withValues(alpha: 0.78)),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.forestDark,
                minimumSize: const Size.fromHeight(42),
              ),
              icon: const Icon(Icons.location_searching_rounded, size: 16),
              label: Text(s.t('trackOrder')),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          child: Column(
            children: [
              Icon(icon, size: 22, color: colors.primary),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 34,
        height: 34,
        decoration: const BoxDecoration(
          color: AppColors.surfaceLow,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: AppColors.forest),
      ),
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(
              value!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.mutedText),
            ),
          const SizedBox(width: 4),
          Icon(
            DirectionalIcons.forward(context),
            size: 15,
            color: context.mutedText,
          ),
        ],
      ),
    );
  }
}
