import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/app/di/injection_container.dart' as di;
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:love_flowers/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:love_flowers/features/auth/presentation/cubit/auth_state.dart';
import 'package:love_flowers/features/auth/presentation/pages/reset_password_page.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthCubit extends Mock implements AuthCubit {}

class MockPreferences extends Mock implements SharedPreferences {}

void main() {
  late MockAuthCubit auth;

  setUp(() async {
    await di.sl.reset();
    auth = MockAuthCubit();
    di.sl.registerSingleton<AuthCubit>(auth);
    when(() => auth.stream).thenAnswer((_) => const Stream<AuthState>.empty());
  });

  Future<void> pumpPage(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: BlocProvider<LocaleCubit>(
        create: (_) => LocaleCubit(MockPreferences()),
        child: const ResetPasswordPage(),
      ),
    ),
  );

  testWidgets('a link without a recovery session offers a new one', (
    tester,
  ) async {
    when(() => auth.state).thenReturn(
      const AuthState(status: AuthStatus.unauthenticated),
    );
    await pumpPage(tester);

    expect(find.text('رابط التعيين غير صالح أو منتهي. اطلب رابطاً جديداً للمتابعة.'), findsOneWidget);
    expect(find.text('اطلب رابطاً جديداً'), findsOneWidget);
    expect(find.text('كلمة المرور الجديدة'), findsNothing);
  });

  testWidgets('a failed update shows the mapped error instead of nothing', (
    tester,
  ) async {
    when(() => auth.state).thenReturn(
      const AuthState(status: AuthStatus.failure, errorCode: 'same_password'),
    );
    await pumpPage(tester);

    expect(find.text('الكلمة الجديدة لازم تختلف عن القديمة'), findsOneWidget);
    expect(find.text('كلمة المرور الجديدة'), findsOneWidget);
  });
}
