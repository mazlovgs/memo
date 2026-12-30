import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  test('middle ellipsis keeps suffix and short names',(){
    expect(compactFileNameV57('small.pdf'),'small.pdf');
    final name=compactFileNameV57('Screenshot_2026-12-27-04-13-21.png');
    expect(name,contains('…'));expect(name,endsWith('.png'));expect(name.runes.length,lessThanOrEqualTo(18));
  });
  test('all vector templates are bounded in three languages',(){
    for(final language in ['tr','en','de']){
      for(final type in ['blank','ruled','grid','dots','notebook','meeting','checklist','music','labels','invoice','cv','weekly','daily','budget','expenses','shopping','attendance','schedule','project','contact','inventory','order','minutes','letter','certificate','contract','petition','calendar']){
        final variants=<String>{};
        for(int variant=0;variant<5;variant++){
        final rows=templateCommandsV57(type,0x12695e,language,variant:variant);
        expect(variants.add(rows.toString()),isTrue);
        expect(rows.length,lessThanOrEqualTo(1500));
        if(type!='blank'||variant>0)expect(rows,isNotEmpty);
        for(final row in rows){for(final k in ['x','y','x2','y2','w','h','size']){if(row.containsKey(k))expect(row[k],inInclusiveRange(0,1));}}
        }
      }
    }
  });
  test('100 independently named base documents have unique normalized content',(){
    final ids=templateIdsV673();
    expect(ids.length,100);
    expect(ids.toSet().length,100);
    for(final lang in ['tr','en','de']){
      final unique=<String>{};
      for(final id in ids){
        final commands=templateCommandsV57(id,0x12695e,lang);
        expect(unique.add(commands.toString()),isTrue,reason:'duplicate $id/$lang');
        for(final cmd in commands){
          expect(cmd['x'],inInclusiveRange(0,1));expect(cmd['y'],inInclusiveRange(0,1));
          if(cmd['w']!=null)expect((cmd['x'] as num)+(cmd['w'] as num),lessThanOrEqualTo(1.00001));
          if(cmd['h']!=null)expect((cmd['y'] as num)+(cmd['h'] as num),lessThanOrEqualTo(1.00001));
        }
      }
    }
  });
  testWidgets('studio changes template and sends page count to export',(tester)async{
    Map<String,dynamic>? output;
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],localizationsDelegates:GlobalMaterialLocalizations.delegates,home:Scaffold(body:TemplateStudioV57(busy:false,onClassic:(){},onCreate:(args)async{output=args;}))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çizgili'));await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline));await tester.pumpAndSettle();
    await tester.tap(find.text('Oluştur ve düzenle'));await tester.pumpAndSettle();
    expect(output,isNull);
    expect(find.text('Metin ekle'),findsOneWidget);
    await tester.tap(find.text('PDF olarak kaydet'));await tester.pumpAndSettle();
    expect(output?['count'],2);expect(output?['commands'],isNotEmpty);expect(tester.takeException(),isNull);
  });
}
