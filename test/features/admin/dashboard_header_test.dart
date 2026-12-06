import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/admin/presentation/widgets/admin_dashboard_view.dart';
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LocaleCubit> arabicLocale() async {
    SharedPreferences.setMockInitialValues({});
    return LocaleCubit(await SharedPreferences.getInstance());
  }

  Future<void> pumpDashboard(
    WidgetTester tester, {
    required double width,
    required LocaleCubit locale,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: locale,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: AdminDashboardView(
                stats: const {},
                orders: const [],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('phone dashboard keeps the heading horizontal when 7 days is selected',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final locale = await arabicLocale();
    await pumpDashboard(tester, width: 360, locale: locale);

    final title = find.text('لوحة التحكم');
    final before = tester.getSize(title);
    expect(before.height, lessThan(60), reason: 'heading starts on one line');

    await tester.tap(find.text('آخر 7 أيام'));
    await tester.pump();

    final after = tester.getSize(title);
    expect(after.height, lessThan(60), reason: 'heading stays on one line');
    expect(after.width, greaterThan(before.width * 0.9),
        reason: 'range chip no longer squeezes the heading');
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone dashboard stacks the heading above the range picker',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final locale = await arabicLocale();
    await pumpDashboard(tester, width: 360, locale: locale);

    final titleRect = tester.getRect(find.text('لوحة التحكم'));
    final pickerRect = tester.getRect(
      find.byWidgetPredicate((widget) => widget is ChoiceChip).first,
    );
    expect(titleRect.bottom, lessThanOrEqualTo(pickerRect.top + 1));
  });

  testWidgets('wide dashboard keeps the heading and picker on one row',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    final locale = await arabicLocale();
    await pumpDashboard(tester, width: 1200, locale: locale);

    final titleRect = tester.getRect(find.text('لوحة التحكم'));
    final pickerRect = tester.getRect(
      find.byWidgetPredicate((widget) => widget is SegmentedButton),
    );
    expect((titleRect.center.dy - pickerRect.center.dy).abs(), lessThan(8));
    expect(tester.takeException(), isNull);
  });
}
