import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../core/widgets/state_views.dart';
import '../cubit/store_location_cubit.dart';
import '../cubit/store_location_state.dart';
import '../widgets/store_location_card.dart';

/// Where to find the shop: address, opening hours, phone and the three actions
/// that leave the app (maps, dialer, share sheet).
class StoreLocationPage extends StatelessWidget {
  const StoreLocationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocProvider<StoreLocationCubit>.value(
      value: di.sl<StoreLocationCubit>()..load(),
      child: Scaffold(
        appBar: AppBar(title: Text(s.t('storeLocation'))),
        body: SafeArea(
          child: BlocBuilder<StoreLocationCubit, StoreLocationState>(
            builder: (context, state) {
              switch (state.status) {
                case StoreLocationStatus.initial:
                case StoreLocationStatus.loading:
                  return const LoadingView();
                case StoreLocationStatus.failure:
                  return ErrorView(
                    message: state.message ?? s.t('errorGeneric'),
                    onRetry: () => context.read<StoreLocationCubit>().load(),
                  );
                case StoreLocationStatus.empty:
                  return EmptyView(
                    title: s.t('storeLocationUnavailable'),
                    subtitle: s.t('storeLocationUnavailableBody'),
                    icon: Icons.storefront_outlined,
                  );
                case StoreLocationStatus.ready:
                  final location = state.location!;
                  return RefreshIndicator(
                    onRefresh: () => context.read<StoreLocationCubit>().load(),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      children: [
                        Text(
                          s.t('visitOurStore'),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.t('visitOurStoreBody'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        StoreLocationCard(location: location),
                        const SizedBox(height: 18),
                        Text(
                          s.t('storeDirectionsHint'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
              }
            },
          ),
        ),
      ),
    );
  }
}
