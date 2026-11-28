import 'package:flutter/material.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/auth/domain/entities/app_user.dart';

class AdminCustomersView extends StatelessWidget {
  const AdminCustomersView({super.key, required this.customers});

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
