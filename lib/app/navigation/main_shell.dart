import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_strings.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child, required this.currentPath});

  final Widget child;
  final String currentPath;

  static const _paths = [
    '/home',
    '/categories',
    '/bespoke-builder',
    '/cart',
    '/profile',
  ];

  static const _icons = [
    Icons.home_outlined,
    Icons.grid_view_outlined,
    Icons.local_florist_outlined,
    Icons.shopping_bag_outlined,
    Icons.person_outline_rounded,
  ];

  static const _activeIcons = [
    Icons.home_rounded,
    Icons.grid_view_rounded,
    Icons.local_florist_rounded,
    Icons.shopping_bag_rounded,
    Icons.person_rounded,
  ];

  static const _labels = [
    'home',
    'categories',
    'bespokeBuilder',
    'cart',
    'profile',
  ];

  int get _selectedIndex {
    final normalized = currentPath.replaceAll(RegExp(r'/$'), '');
    final exact = _paths.indexOf(normalized);
    if (exact != -1) return exact;
    if (normalized.startsWith('/shop') ||
        normalized.startsWith('/categories') ||
        normalized.startsWith('/product') ||
        normalized.startsWith('/search')) {
      return 1;
    }
    if (normalized.startsWith('/bespoke-builder')) return 2;
    if (normalized.startsWith('/cart')) return 3;
    if (normalized.startsWith('/favorites') ||
        normalized.startsWith('/wishlist')) {
      return 4;
    }
    if (normalized.startsWith('/profile') ||
        normalized.startsWith('/orders') ||
        normalized.startsWith('/order/') ||
        normalized.startsWith('/addresses') ||
        normalized.startsWith('/notifications')) {
      return 4;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final index = _selectedIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout = constraints.maxWidth >= 900;
        return Scaffold(
          body: wideLayout
              ? Row(
                  children: [
                    _navigationRail(context, s, index),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: child,
                        ),
                      ),
                    ),
                  ],
                )
              : child,
          bottomNavigationBar: wideLayout
              ? null
              : _bottomNavigationBar(context, s, index),
        );
      },
    );
  }

  Widget _bottomNavigationBar(
    BuildContext context,
    AppStrings s,
    int index,
  ) => NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => context.go(_paths[value]),
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: Theme.of(context).colorScheme.secondaryContainer,
        destinations: List.generate(5, (i) => _destination(s, i)),
      );

  Widget _navigationRail(
    BuildContext context,
    AppStrings s,
    int index,
  ) => NavigationRail(
        selectedIndex: index,
        onDestinationSelected: (value) => context.go(_paths[value]),
        labelType: NavigationRailLabelType.all,
        destinations: List.generate(
          5,
          (i) => NavigationRailDestination(
            icon: Icon(_icons[i]),
            selectedIcon: Icon(_activeIcons[i]),
            label: Text(s.t(_labels[i])),
          ),
        ),
      );

  NavigationDestination _destination(AppStrings s, int index) =>
      NavigationDestination(
        icon: Icon(_icons[index]),
        selectedIcon: Icon(_activeIcons[index]),
        label: s.t(_labels[index]),
      );
}
