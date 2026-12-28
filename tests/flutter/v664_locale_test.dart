import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/ui_strings_v472.dart';
void main(){
 test('TR EN DE release labels and scope failures',(){
  expect(UiStringsV472.translate('PDF seç','en'),'Select PDF');
  expect(UiStringsV472.translate('PDF seç','de'),'PDF auswählen');
  expect(UiStringsV472.translate('PDF seç','tr'),'PDF seç');
  expect(UiStringsV472.translate('Profesyonel koleksiyon · 306','de'),'Professionelle Kollektion · 306');
  expect(UiStringsV472.translate('Kraliyet · Rozet','en'),'Royal · Badge');
  expect(UiStringsV472.translate('DRIVE_WRITE_SCOPE_REQUIRED','tr'),contains('Drive'));
  expect(UiStringsV472.translate('DRIVE_ITEM_PERMISSION_DENIED','de'),contains('Eigentümer'));
  expect(UiStringsV472.translate('Tospik Belge','en'),'Tospik Document');
 });
}
