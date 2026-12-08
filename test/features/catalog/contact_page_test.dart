import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:love_flowers/app/theme/app_theme.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/catalog/domain/entities/store_location.dart';
import 'package:love_flowers/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:love_flowers/features/catalog/presentation/cubit/store_location_cubit.dart';
import 'package:love_flowers/features/catalog/presentation/cubit/store_location_state.dart';
import 'package:love_flowers/features/catalog/presentation/pages/contact_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _location = StoreLocation(
  id: 'bdcab566',
  nameAr: 'زهور الحب',
  nameEn: 'Love Flowers',
  phone: '+201066190642',
);

class _StubCatalogRepository implements CatalogRepository {
  @override
  Future<Result<StoreLocation?>> getStoreLocation() async =>
      const Ok<StoreLocation?>(_location);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _TestStoreCubit extends StoreLocationCubit {
  _TestStoreCubit() : super(_StubCatalogRepository());

  @override
  Future<void> load() async {
    emit(
      const StoreLocationState(
        status: StoreLocationStatus.ready,
        location: _location,
      ),
    );
  }
}

void main() {
  testWidgets('contact page offers a call and a WhatsApp button on the shop number',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final locale = LocaleCubit(preferences);
    await locale.setLanguageCode('ar');

    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: locale,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: locale.state.locale,
          home: ContactPage(cubit: _TestStoreCubit()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اتصل الآن'), findsOneWidget);
    expect(find.text('واتساب'), findsOneWidget);
    expect(find.text('+201066190642'), findsOneWidget);

    final call = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'اتصل الآن'),
    );
    final whatsapp = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'واتساب'),
    );
    expect(call.onPressed, isNotNull);
    expect(whatsapp.onPressed, isNotNull);
  });
}
