import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:love_flowers/app/theme/app_theme.dart';
import 'package:love_flowers/features/catalog/domain/entities/store_location.dart';
import 'package:love_flowers/features/catalog/presentation/widgets/store_location_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _location = StoreLocation(
  id: 'bdcab566-fe92-40ae-ae22-3ac5d3acd9b3',
  nameAr: 'زهور الحب',
  nameEn: 'Love Flowers',
  city: 'المنزلة',
  address: 'شارع العاشر من رمضان، المنزلة، الدقهلية، مصر',
  addressEn: '10th of Ramadan Street, El Manzala, Dakahlia, Egypt',
  phone: '+201066190642',
  openingHoursAr: 'يوميًا من 9 صباحًا حتى 11 مساءً',
  openingHoursEn: 'Daily, 9:00 AM – 11:00 PM',
  latitude: 31.1592506,
  longitude: 31.9308495,
);

Future<Widget> _wrap(
  Widget child, {
  required bool arabic,
  ThemeMode mode = ThemeMode.light,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final locale = LocaleCubit(preferences);
  await locale.setLanguageCode(arabic ? 'ar' : 'en');
  return BlocProvider<LocaleCubit>.value(
    value: locale,
    child: MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      locale: locale.state.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: locale.state.textDirection,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Arabic card shows the shop, address, hours and actions', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap(
      const StoreLocationCard(location: _location),
      arabic: true,
    ));
    await tester.pumpAndSettle();

    expect(find.text('زهور الحب'), findsOneWidget);
    expect(find.textContaining('شارع العاشر من رمضان'), findsOneWidget);
    expect(find.textContaining('9 صباحًا'), findsOneWidget);
    expect(find.text('+201066190642'), findsOneWidget);
    expect(find.text('الاتجاهات'), findsOneWidget);
    expect(find.text('اتصال'), findsOneWidget);
    expect(find.text('مشاركة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English card renders LTR with English copy', (tester) async {
    await tester.pumpWidget(await _wrap(
      const StoreLocationCard(location: _location),
      arabic: false,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Love Flowers'), findsOneWidget);
    expect(find.textContaining('10th of Ramadan'), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark mode keeps the card readable', (tester) async {
    await tester.pumpWidget(await _wrap(
      const StoreLocationCard(location: _location),
      arabic: true,
      mode: ThemeMode.dark,
    ));
    await tester.pumpAndSettle();

    expect(find.text('زهور الحب'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a narrow phone does not overflow the card', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await _wrap(
      const StoreLocationCard(location: _location),
      arabic: true,
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('the home banner summarises the shop and is tappable', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(await _wrap(
      StoreLocationBanner(
        location: _location,
        onTap: () => taps += 1,
      ),
      arabic: true,
    ));
    await tester.pumpAndSettle();

    expect(find.text('زوروا محلنا'), findsOneWidget);
    expect(find.textContaining('شارع العاشر من رمضان'), findsOneWidget);
    await tester.tap(find.text('زوروا محلنا'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a branch without hours or phone degrades quietly', (
    tester,
  ) async {
    const bare = StoreLocation(
      id: 'x',
      nameAr: 'زهور الحب',
      nameEn: 'Love Flowers',
      address: 'شارع العاشر من رمضان',
    );
    await tester.pumpWidget(await _wrap(
      const StoreLocationCard(location: bare),
      arabic: true,
    ));
    await tester.pumpAndSettle();

    // Call is disabled rather than dialling nothing.
    final call = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('اتصال'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(call.onPressed, isNull);
    expect(find.textContaining('ساعات العمل'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
