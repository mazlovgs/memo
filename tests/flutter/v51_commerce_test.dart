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
    expect(service.premiumAppearance,isTrue);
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
    await tester.scrollUntilVisible(find.text('Test build – no charges'), 100);
    expect(find.text('Test build – no charges'),findsOneWidget);
    expect(find.text('Buy'),findsNothing);
    await tester.scrollUntilVisible(find.byType(Switch), 100);
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(service.preview,isTrue);
    expect(service.premiumAppearance,isTrue);
    expect(service.premium,isFalse);
    await tester.tap(find.text('See plans and prices'));
    await tester.pumpAndSettle();
    expect(find.byType(PremiumPlansV593),findsOneWidget);
    expect(find.byType(BottomSheet),findsOneWidget);
    final sheetScroll=find.descendant(of:find.byType(PremiumPlansV593),matching:find.byType(Scrollable));
    await tester.scrollUntilVisible(find.text('29,99 €'),100,scrollable:sheetScroll);
    expect(find.text('29,99 €'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('4,99 €'),100,scrollable:sheetScroll);
    expect(find.text('4,99 €'), findsOneWidget);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.radio_button_checked),findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(PremiumPlansV593),findsNothing);
    expect(find.text('See plans and prices'),findsOneWidget);
    expect(find.text('Buy'),findsNothing);
    expect(service.premium,isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
  });
}
