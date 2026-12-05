import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/app/theme/app_theme.dart';
import 'package:love_flowers/core/widgets/system_ui_scope.dart';

double _contrast(Color a, Color b) {
  double luminance(Color color) {
    final argb = color.toARGB32();
    double channel(int shift) {
      final c = ((argb >> shift) & 0xFF) / 255;
      return c <= 0.03928
          ? c / 12.92
          : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(16) +
        0.7152 * channel(8) +
        0.0722 * channel(0);
  }

  final first = luminance(a);
  final second = luminance(b);
  return (first > second ? first + 0.05 : second + 0.05) /
      (first > second ? second + 0.05 : first + 0.05);
}

void main() {
  group('system navigation inset', () {
    Future<Size> pumpScope(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.only(bottom: 96),
            viewPadding: EdgeInsets.only(bottom: 96),
          ),
          child: Theme(
            data: ThemeData(),
            child: SystemUiScope(child: child),
          ),
        ),
      );
      return tester.getSize(find.byType(SizedBox).last);
    }

    testWidgets('reserves the inset once and clears it for descendants',
        (tester) async {
      final size = await pumpScope(tester, const SizedBox.expand());
      expect(size.height, tester.view.physicalSize.height / tester.view.devicePixelRatio - 96);

      final media = tester.widget<MediaQuery>(find.byType(MediaQuery).last);
      expect(media.data.padding.bottom, 0);
      expect(media.data.viewPadding.bottom, 0);
    });

    testWidgets('an inner SafeArea does not add a second bottom inset',
        (tester) async {
      final size = await pumpScope(
        tester,
        const SafeArea(top: false, child: SizedBox.expand()),
      );
      expect(size.height, tester.view.physicalSize.height / tester.view.devicePixelRatio - 96);
    });

    testWidgets('keyboard inset is preserved', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            padding: EdgeInsets.only(bottom: 96),
            viewPadding: EdgeInsets.only(bottom: 96),
            viewInsets: EdgeInsets.only(bottom: 320),
          ),
          child: Theme(
            data: ThemeData(),
            child: const SystemUiScope(child: SizedBox.expand()),
          ),
        ),
      );
      final media = tester.widget<MediaQuery>(find.byType(MediaQuery).last);
      expect(media.data.viewInsets.bottom, 320);
    });
  });

  group('text contrast', () {
    test('labelLarge is readable on neutral surfaces in both themes', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final isDark = theme.brightness == Brightness.dark;
        final label = theme.textTheme.labelLarge!.color!;
        final surface = isDark ? AppColors.darkSurface : AppColors.surfaceLow;
        expect(
          _contrast(label, surface),
          greaterThanOrEqualTo(4.5),
          reason: 'labelLarge on ${theme.brightness} surface',
        );
      }
    });

    test('muted tokens meet WCAG AA on their own surfaces', () {
      for (final background in [
        AppColors.cream,
        AppColors.white,
        AppColors.surfaceLow,
      ]) {
        expect(_contrast(AppColors.muted, background), greaterThanOrEqualTo(4.5));
      }
      expect(
        _contrast(AppColors.darkMuted, AppColors.darkSurface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColors.darkMuted, AppColors.darkCanvas),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('white text no longer sits on a light quick-action surface', () {
      expect(_contrast(AppColors.white, AppColors.surfaceLow), lessThan(2));
      expect(
        _contrast(AppColors.ink, AppColors.surfaceLow),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColors.darkText, AppColors.darkSurface),
        greaterThanOrEqualTo(4.5),
      );
    });
  });
}
