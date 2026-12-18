import 'package:bhandaarx/widgets/product_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final url in <String?>[null, '', '   ']) {
    testWidgets('Displays fallback for missing image: "$url"', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProductThumbnail(imageUrl: url)),
        ),
      );

      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  }

  testWidgets('Thumbnail respects its configured size', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProductThumbnail(imageUrl: null, size: 56)),
      ),
    );

    expect(tester.getSize(find.byType(ProductThumbnail)), const Size(56, 56));
  });
}
