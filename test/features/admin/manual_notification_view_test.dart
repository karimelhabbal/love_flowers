import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/admin/domain/entities/notification_audience.dart';
import 'package:love_flowers/admin/domain/repositories/admin_repository.dart';
import 'package:love_flowers/admin/presentation/cubit/admin_cubit.dart';
import 'package:love_flowers/admin/presentation/widgets/admin_manual_notifications_view.dart';
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/auth/domain/entities/app_user.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAdminRepository extends Mock implements AdminRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('selects one or more users and sends to that group only',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    final repository = MockAdminRepository();
    final cubit = AdminCubit(repository);
    addTearDown(cubit.close);

    when(() => repository.getCustomers()).thenAnswer(
      (_) async => const Ok([
        AppUser(
          id: 'customer-1',
          email: '',
          fullName: 'سارة أحمد',
          role: 'customer',
        ),
        AppUser(id: 'admin-1', email: '', fullName: 'Admin', role: 'admin'),
      ]),
    );
    when(
      () => repository.sendBroadcastNotification(
        titleAr: 'عرض',
        titleEn: 'Offer',
        bodyAr: 'نص',
        bodyEn: 'Body',
        audience: NotificationAudience.selected,
        userIds: ['customer-1'],
      ),
    ).thenAnswer((_) async => const Ok(1));

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: LocaleCubit(prefs),
          child: Scaffold(body: AdminManualNotificationsView(cubit: cubit)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'عرض');
    await tester.enterText(fields.at(1), 'Offer');
    await tester.enterText(fields.at(2), 'نص');
    await tester.enterText(fields.at(3), 'Body');

    await tester.tap(find.text('مستخدمون محددون'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سارة أحمد'));
    await tester.pumpAndSettle();

    expect(find.text('المحددون: 1'), findsOneWidget);
    expect(find.text('سيتم الإرسال إلى 1 مستلم'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'إرسال إشعار'));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'إرسال إشعار').last);
    await tester.pumpAndSettle();

    verify(
      () => repository.sendBroadcastNotification(
        titleAr: 'عرض',
        titleEn: 'Offer',
        bodyAr: 'نص',
        bodyEn: 'Body',
        audience: NotificationAudience.selected,
        userIds: ['customer-1'],
      ),
    ).called(1);
    expect(find.text('تم الإرسال إلى 1 مستلم'), findsOneWidget);
  });
}
