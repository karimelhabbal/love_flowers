import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/widgets/app_image.dart';

void main() {
  Future<CachedNetworkImage> pumpImage(
    WidgetTester tester, {
    required double width,
    required double height,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(devicePixelRatio: 2),
        child: Center(
          child: SizedBox(
            width: 120,
            height: 80,
            child: AppImage(
              url: 'https://example.com/flower.jpg',
              width: width,
              height: height,
            ),
          ),
        ),
      ),
    );
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(tester.takeException(), isNull);
    return image;
  }

  testWidgets('infinite dimensions resolve to the real box constraints',
      (tester) async {
    final image = await pumpImage(
      tester,
      width: double.infinity,
      height: double.infinity,
    );
    expect(image.memCacheWidth, 240);
    expect(image.memCacheHeight, 160);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('NaN dimensions never reach round()', (tester) async {
    final image = await pumpImage(
      tester,
      width: double.nan,
      height: double.nan,
    );
    expect(image.memCacheWidth, 240);
    expect(image.memCacheHeight, 160);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('finite thumbnails keep the 2x decode cap', (tester) async {
    final image = await pumpImage(tester, width: 54, height: 60);
    expect(image.memCacheWidth, 108);
    expect(image.memCacheHeight, 120);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
