import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
import 'package:tospik_pdf_app/ui_strings_v472.dart';

void main(){
  test('scan retouch regions are independent and optional; new filters map to native identifiers',(){
    final regions=<Rect>[const Rect.fromLTRB(.1,.2,.3,.4)];
    final page=ScanPageDraft(id:'a',sourcePath:'a.jpg',eraseRegionsV674:regions,stampV674:'2026-12-30 09:00',filter:'whiteboard');
    regions.clear();
    expect(page.eraseRegionsV674,hasLength(1));
    expect(page.colorFilterEnum,ScanColorFilter.whiteboard);
    expect(page.stampV674,'2026-12-30 09:00');
    page.filter='screen';
    expect(page.colorFilterEnum,ScanColorFilter.screen);
    final original=ScanPageDraft(id:'b',sourcePath:'b.jpg');
    expect(original.eraseRegionsV674,isEmpty);
    expect(original.stampV674,isNull);
    expect(UiStringsV472.translate('Akıllı sil','en'),'Smart erase');
    expect(UiStringsV472.translate('QR ve barkod','de'),'QR und Barcode');
  });
}
