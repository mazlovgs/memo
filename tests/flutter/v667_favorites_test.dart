import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  test('default tools seed once without erasing custom favorites',(){
    expect(migratedFavoriteToolsV667([],initialized:false),defaultFavoriteToolsV667.toSet());
    final merged=migratedFavoriteToolsV667(['OCR PDF','PDF Birleştir'],initialized:false);
    expect(merged,{'OCR PDF',...defaultFavoriteToolsV667});
    merged.remove('PDF Birleştir');
    expect(migratedFavoriteToolsV667(merged,initialized:true),merged);
    expect(migratedFavoriteToolsV667([],initialized:true),isEmpty);
  });
}
