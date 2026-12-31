import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
 test('ordinary URLs, text and verified retail use distinct actions',(){
  expect(codePrimaryActionV698(ScannerCodeV693('https://example.com','QR_CODE')),'url');
  expect(codePrimaryActionV698(ScannerCodeV693('www.example.com','QR_CODE')),'url');
  expect(codePrimaryActionV698(ScannerCodeV693('MobileApp','QR_CODE')),'');
  expect(codePrimaryActionV698(ScannerCodeV693('4006381333931','QR_CODE')),'');
  expect(codePrimaryActionV698(ScannerCodeV693('4006381333931','EAN_13')),'product');
  expect(retailCodeV698('4006381333932','EAN_13'),isFalse);
 });
 test('private codes never expose a preview or a raw web action',(){
  final tg=ScannerCodeV693('tg://login?token=synthetic','QR_CODE');
  expect(tg.sensitive,isTrue);
  expect(codePrimaryActionV698(tg),'provider');
  expect(codePreviewAllowedV698(tg),isFalse);
  expect(webCodeTargetV698('https://example.com/?token=synthetic'),'');
  expect(codePreviewAllowedV698(ScannerCodeV693('https://example.com','QR_CODE')),isTrue);
  expect(codePreviewAllowedV698(ScannerCodeV693('https://example.com/?q=test','QR_CODE')),isFalse);
 });
}
