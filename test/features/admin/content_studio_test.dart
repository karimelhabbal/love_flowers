import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/admin/presentation/widgets/content_studio/storefront_preview.dart';
import 'package:love_flowers/admin/presentation/widgets/content_studio/studio_inline.dart';
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:love_flowers/features/catalog/domain/entities/store_content.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('copyWith changes one language without losing the other', () {
    const block = StoreContentEntity(
      key: 'home_hero',
      titleAr: 'عنوان',
      titleEn: 'Title',
      bodyAr: 'نص',
      bodyEn: 'Body',
    );
    final edited = block.copyWith(bodyAr: 'نص جديد');
    expect(edited.bodyAr, 'نص جديد');
    expect(edited.bodyEn, 'Body');
    expect(edited.titleAr, 'عنوان');
    expect(edited.key, 'home_hero');
  });

  testWidgets('inline text edits in place and saves on done', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var saved = '';
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: LocaleCubit(prefs),
          child: Scaffold(
            body: StudioInlineText(
              value: 'العنوان الحالي',
              onTap: () {},
              onSave: (value) => saved = value,
            ),
          ),
        ),
      ),
    );

    expect(find.text('العنوان الحالي'), findsOneWidget);
    await tester.tap(find.text('العنوان الحالي'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'العنوان الجديد');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(saved, 'العنوان الجديد');
    expect(find.text('العنوان الجديد'), findsOneWidget);
  });

  testWidgets('storefront preview lays out on phone and desktop widths',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    addTearDown(tester.view.resetPhysicalSize);
    final blocks = {
      'home_hero': const StoreContentEntity(
        key: 'home_hero',
        titleAr: 'مجموعة الربيع',
        bodyAr: 'وصف الباقة',
        ctaLabelAr: 'تسوّق المجموعة',
      ),
      'home_bespoke': const StoreContentEntity(
        key: 'home_bespoke',
        titleAr: 'ورشة التنسيق',
      ),
      'custom_text_1': const StoreContentEntity(
        key: 'custom_text_1',
        titleAr: 'إعلان',
        bodyAr: 'نص تجريبي',
      ),
    };

    for (final width in <double>[390, 1600]) {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: LocaleCubit(prefs),
            child: Scaffold(
              body: StorefrontPreview(
                blocks: blocks,
                isArabic: true,
                selectedKey: null,
                onSelect: (_) {},
                onText: (_, _, _) {},
                onImage: (_, _) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
