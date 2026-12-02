import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_strings.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.child, required this.currentPath});

  final Widget child;
  final String currentPath;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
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

  DateTime? _lastBackAt;

  int get _selectedIndex {
    final normalized = widget.currentPath.replaceAll(RegExp(r'/$'), '');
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

  void _handleSystemBack() {
    final path = widget.currentPath.replaceAll(RegExp(r'/$'), '');
    if (path != '/home') {
      context.go('/home');
      return;
    }
    final now = DateTime.now();
    final last = _lastBackAt;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackAt = now;
    final s = AppStrings.read(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.t('pressBackAgainToExit')),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final index = _selectedIndex;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wideLayout = constraints.maxWidth >= 900;
          return Scaffold(
            body: wideLayout
                ? SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        _navigationRail(context, s, index),
                        const VerticalDivider(width: 1),
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1200),
                              child: widget.child,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : widget.child,
            bottomNavigationBar: wideLayout
                ? null
                : _bottomNavigationBar(context, s, index),
          );
        },
      ),
    );
  }

  Widget _bottomNavigationBar(BuildContext context, AppStrings s, int index) =>
      SafeArea(
        top: false,
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (value) => context.go(_paths[value]),
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          height: 72,
          indicatorColor: Theme.of(context).colorScheme.secondaryContainer,
          destinations: List.generate(5, (i) => _destination(s, i)),
        ),
      );

  Widget _navigationRail(BuildContext context, AppStrings s, int index) =>
      NavigationRail(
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
