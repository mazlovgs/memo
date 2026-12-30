import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  testWidgets('template text editor returns without leaving the document or duplicating text',(tester)async{
    Map<String,dynamic>? output;
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),
      supportedLocales:const [Locale('tr')],localizationsDelegates:GlobalMaterialLocalizations.delegates,
      home:Scaffold(body:TemplateStudioV57(busy:false,onClassic:(){fail('Must remain in studio');},
        onCreate:(args)async{output=args;},initial:{
          'name':'test','commands':[{'type':'text','x':.15,'y':.35,'size':.03,'text':'Original','color':0x111111}],
          'paper':'A4','count':1,'background':0xffffff,
        }))));
    await tester.pumpAndSettle();
    // Hit the only vector label inside the document preview.
    final detector=find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter?.runtimeType.toString()=='_TemplatePainterV57');
    final rect=tester.getRect(detector);
    await tester.tapAt(Offset(rect.left+rect.width*.19,rect.top+rect.height*.34));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('template-text-back-v678')),findsOneWidget);
    final field=find.byType(TextField);
    final long=List.filled(22,'long text').join(' ');
    await tester.enterText(field,long);await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('template-text-back-v678')));await tester.pumpAndSettle();
    expect(find.text('Metin ekle'),findsOneWidget);
    expect(output,isNull);
    await tester.tap(find.text('PDF olarak kaydet'));await tester.pumpAndSettle();
    final commands=output!['commands'] as List;
    expect(commands.length,1);
    expect(commands.single['text'],long);
    expect(commands.single['wrapWidth'],isNotNull);
    expect(tester.takeException(),isNull);
  });
}
