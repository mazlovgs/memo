import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/commerce_v51.dart';

void main() {
  test('unconfigured billing and ad preview do not grant paid access', () async {
    final service=CommerceV51();
    expect(service.adsAllowed,isFalse);
    expect(service.canPurchase,isFalse);
    service.setPreview(true);
    expect(service.preview,isTrue);
    expect(service.premium,isFalse);
    await service.start();
    await service.restore();
    await service.checkStore();
    expect(service.products,isEmpty);
    expect(service.canPurchase,isFalse);
    service.dispose();
  });
  testWidgets('premium test page has no enabled payment and preview has no entitlement',(tester) async {
    final service=CommerceV51();
    await tester.pumpWidget(MaterialApp(home:PremiumPageV51(commerce:service)));
    expect(find.text('Test build – no charges'),findsOneWidget);
    expect(find.text('Buy'),findsNothing);
    await tester.scrollUntilVisible(find.byType(Switch), 100);
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(service.preview,isTrue);
    expect(service.premium,isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
  });
}
