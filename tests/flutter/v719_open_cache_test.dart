import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tospik_pdf_app/main.dart';

ProcessedItem item(String path,String name,[String mime='application/octet-stream'])=>ProcessedItem(path:path,name:name,tool:'test',mimeType:mime,createdAt:DateTime(2026));
void main(){
  test('stored type and MIME route Office files internally even with display aliases',(){
    for(final ext in ['docx','xlsx','pptx']){
      expect(fileOpenRouteV719(item('/archive/file.$ext','Renamed')), 'office');
      expect(fileOpenRouteV719(item('/archive/file.${ext.toUpperCase()}','Title.pdf')), 'office');
    }
    expect(fileOpenRouteV719(item('/archive/cache','Title','application/vnd.openxmlformats-officedocument.wordprocessingml.document')),'office');
    expect(fileOpenRouteV719(item('/archive/file.pdf','Title.docx')),'pdf');
    expect(fileOpenRouteV719(item('/archive/file.txt','Title')),'text');
    expect(fileOpenRouteV719(item('/archive/file.jpg','Title')),'image');
    expect(fileOpenRouteV719(item('/archive/file.bin','Title')),'external');
    expect(officeArchiveNameV719('/out/a.DOCX','Report'),'Report.docx');
    expect(officeArchiveNameV719('/out/a.xlsx','Report.pdf'),'Report.xlsx');
    expect(officeArchiveNameV719('/out/a.pptx','Report.PPTX'),'Report.PPTX');
    expect(officeArchiveNameV719('/out/a.pdf','Report.pdf'),'Report.pdf');
  });
  test('cache deduplicates pending requests, evicts, retries errors and closes',()async{
    final calls=<int>[];
    final pending=Completer<Uint8List?>();
    var failed=false;
    final cache=PdfPreviewCacheV719((page)async{
      calls.add(page);
      if(page==0)return pending.future;
      if(page==4&&!failed){failed=true;throw StateError('retry');}
      return Uint8List.fromList([page,1,2]);
    },maxPages:2,maxBytes:6);
    final first=cache.get(0),second=cache.get(0);
    expect(identical(first,second),isTrue);
    pending.complete(Uint8List.fromList([0,1,2]));
    expect(await first,isNotNull);
    expect(await second,isNotNull);
    expect(calls,[0]);
    await cache.get(1);expect(cache.peek(0),isNotNull);
    await cache.get(2);expect(cache.peek(1),isNull);expect(cache.peek(0),isNotNull);
    expect(await cache.get(4),isNull);expect(await cache.get(4),isNotNull);
    expect(calls.where((i)=>i==4).length,2);
    cache.close();expect(cache.peek(4),isNull);expect(await cache.get(0),isNull);
  });
  test('closed snapshot discards in-flight results',()async{
    final pending=Completer<Uint8List?>();
    final cache=PdfPreviewCacheV719((_)=>pending.future);
    final result=cache.get(0);cache.close();pending.complete(Uint8List(2));
    expect(await result,isNull);expect(cache.peek(0),isNull);
  });
  testWidgets('a failed DOCX editor load can be retried without external launch',(tester)async{
    const channel=MethodChannel('tospik/saf_picker');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var reads=0,external=0;
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='officePreviewV679'){
        expect((call.arguments as Map)['sourcePath'],'/archive/file.docx');
        if(++reads==1)throw PlatformException(code:'TEST_PREVIEW',message:'Temporary preview failure');
        return [{'part':'word/document.xml','items':[{'id':'T1','text':'Editable document text'}]}];
      }
      if(call.method=='officeDraftV700')return null;
      if(call.method=='officeMediaPageV689')return <String,Uint8List>{};
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await tester.pumpWidget(MaterialApp(home:officeEditorV692(item('/archive/file.docx','Renamed'),(){external++;})));
    await tester.pumpAndSettle();
    expect(find.text('Tekrar dene'),findsOneWidget);
    expect(external,0);
    await tester.tap(find.text('Tekrar dene'));await tester.pumpAndSettle();
    expect(find.text('Editable document text'),findsOneWidget);
    expect(reads,2);expect(external,0);
    expect(tester.takeException(),isNull);
  });

}
