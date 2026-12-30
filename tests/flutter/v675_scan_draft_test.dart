import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  test('scan studio stores signature placement and optional enhancements independently',(){
    final first=ScanPageDraft(id:'1',sourcePath:'/mock/page.jpg');
    final second=ScanPageDraft(id:'2',sourcePath:'/mock/second.jpg');
    expect(first.signaturePath,isNull);
    expect(first.inkOnlyV675,isFalse);
    expect(first.sharpenV675,isFalse);
    first.signaturePath='/mock/sig.png';first.signatureXV675=.2;
    first.signatureYV675=.4;first.signatureWidthV675=.5;
    first.inkOnlyV675=true;first.sharpenV675=true;
    expect(first.toEditModel().signaturePath,'/mock/sig.png');
    expect(first.signatureXV675,.2);expect(first.signatureYV675,.4);
    expect(second.signaturePath,isNull);expect(second.sharpenV675,isFalse);
    expect(second.inkOnlyV675,isFalse);
  });
}
