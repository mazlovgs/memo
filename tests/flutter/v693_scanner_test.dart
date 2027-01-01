import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  test('category profiles and capture defaults preserve distinct modes',(){
    final ids=scannerCategoriesV693.expand((c)=>c.$5).toList();
    expect(ids.length,20);
    expect(scannerBatchDefaultV693('Akıllı Sayım'),false);
    expect(scannerFilterV693('Akıllı Sayım'),'original');
    expect(scannerCategoryV693('PowerPoint'),scannerCategoryV693('Word'));
    expect(scannerBatchDefaultV693('PowerPoint'),true);
    expect(ids.toSet().length,ids.length);
    expect(scannerCategoryV693('Kimlik Tara'),scannerCategoryV693('Pasaport'));
    expect(scannerCategoryV693('Banka Kartı'),scannerCategoryV693('Ehliyet'));
    expect(scannerBatchDefaultV693('Pasaport'),false);
    expect(scannerBatchDefaultV693('Word'),true);
    expect(scannerGuideRatioV693('Genel Kart'),closeTo(85.6/54,.001));
    expect(scannerFilterV693('Beyaz Tahta'),'whiteboard');
    expect(scannerFilterV693('Fotoğraf İyileştirme'),'photo');
  });
  test('QR authentication and passwords not in searchable history',(){
    for(final s in ['tg://login?token=example','https://wa.me/settings/linked_devices#synthetic','https://wa.me/settings/linked%5Fdevices','https://example.test/#hidden','https://example.test/?%74oken=synthetic','https://example.com/?token=example','WIFI:T:WPA;S:X;P:Y;;','intent://abc','javascript:alert(1)']){
      expect(codeSensitiveV693(s),true);
      expect(codeKindV693(s,'QR_CODE'),'sensitive');
    }
    expect(codeKindV693('4006381333931','EAN_13'),'product');
    expect(codeKindV693('4006381333931','QR_CODE'),'text');
    expect(codeKindV693('https://example.com','QR_CODE'),'url');
  });
  test('persistent history only admits bounded low-risk content',(){
    expect(codePersistableV694('https://example.com','QR_CODE'),true);
    expect(codePersistableV694('4006381333931','EAN_13'),true);
    for(final value in ['https://example.com/private','https://example.com/?token=x','https://user:pass@example.com','tg://login?token=x','WIFI:S:X;P:Y;','4006381333931']){
      expect(codePersistableV694(value,'QR_CODE'),false);
    }
  });
  test('duplicate preserves source and operations but has independent editable collections',(){
    final source=ScanPageDraft(id:'a',sourcePath:'/tmp/source.jpg',filter:'photo',rotateDeg:90,eraseRegionsV674:[const Rect.fromLTWH(.1,.2,.3,.4)]);
    final copy=duplicateScanPageV693(source,'b');
    expect(copy.sourcePath,source.sourcePath);
    expect(copy.id,'b');expect(copy.rotateDeg,90);expect(copy.filter,'photo');
    copy.eraseRegionsV674.clear();copy.corners.clear();
    expect(source.eraseRegionsV674.length,1);expect(source.corners.length,4);
  });
}
