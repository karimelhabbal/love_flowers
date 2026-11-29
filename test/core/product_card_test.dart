import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:love_flowers/core/widgets/product_card.dart';
import 'package:love_flowers/features/catalog/domain/entities/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LocaleCubit> localeCubit() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    return LocaleCubit(preferences);
  }

  Widget host(LocaleCubit locale, ProductCard card) {
    return MaterialApp(
      home: BlocProvider.value(
        value: locale,
        child: Scaffold(
          body: Center(child: SizedBox(width: 220, height: 300, child: card)),
        ),
      ),
    );
  }

  testWidgets('shows the best-seller badge and discount pricing', (
    tester,
  ) async {
    final locale = await localeCubit();
    var added = false;
    const product = ProductEntity(
      id: 'p1',
      categoryId: 'c1',
      nameAr: 'باقة ورد',
      nameEn: 'Rose bouquet',
      price: 1450,
      salePrice: 1200,
      stock: 4,
      isFeatured: true,
    );

    await tester.pumpWidget(
      host(
        locale,
        ProductCard(
          product: product,
          isFavorite: false,
          onTap: () {},
          onFavorite: () {},
          onAdd: () => added = true,
        ),
      ),
    );

    expect(find.text('الأكثر طلباً'), findsOneWidget);
    expect(find.text('1,200 ج.م'), findsOneWidget);
    expect(find.text('1,450 ج.م'), findsOneWidget);
    expect(find.text('Rose bouquet'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(added, isTrue);
    await locale.close();
  });

  testWidgets('shows out-of-stock badge and disables adding', (tester) async {
    final locale = await localeCubit();
    var added = false;
    const product = ProductEntity(
      id: 'p2',
      categoryId: 'c1',
      nameAr: 'باقة نادرة',
      nameEn: 'Rare bouquet',
      price: 900,
      stock: 0,
    );

    await tester.pumpWidget(
      host(
        locale,
        ProductCard(
          product: product,
          isFavorite: false,
          onTap: () {},
          onFavorite: () {},
          onAdd: () => added = true,
        ),
      ),
    );

    expect(find.text('غير متوفر'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(added, isFalse);
    await locale.close();
  });
}
