import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/commerce_v51.dart';

void main() {
  test('V720 test versus release build flags never grant preview entitlement', () {
    final service=CommerceV51();
    service.setPreview(true);
    expect(service.preview,!releaseBuildV720);
    expect(service.premium,isFalse);
    expect(service.canPurchase,isFalse);
    expect(service.adsAllowed,isFalse);
    expect(billingEnabledV720,isFalse);
    expect(liveAdsV720,isFalse);
    expect(adRequestsEnabledV720,!releaseBuildV720);
    if(!releaseBuildV720)expect(bannerIdV720,testBannerIdV51);
    service.dispose();
  });
}
