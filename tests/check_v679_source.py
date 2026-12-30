from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart');s=read('lib/studio_v57.dart');w=read('.github/workflows/build-apk.yml')
assert 'studio.consumeBackV679()' in m and 'key:_templateStudioKeyV679' in m
assert 'canPop:widget.initial==null' in s and 'cancelTextV679' in s and "commands.where((c)=>c['deleted']!=true)" in s
assert 'Matrix.getRotateInstance(-Math.toRadians(angle)' in read('native/TemplateStudioV57.kt')
assert w.count('cz.adaptech.tesseract4android:tesseract4android:4.9.0')==2
assert 'tessdata_fast/4.1.0' in w and 'for lang in eng deu tur' in w
assert 'OfficeOcrV679.words' in read('native/MainActivity.kt') and 'OfficeOcrV679.words' in read('native/ExtraTools.kt')
assert 'FormGridV679.compact' in read('native/PdfLayoutV669.kt')
assert 'officePreviewV679' in m or 'officePreviewV679' in read('lib/office_editor_v679.dart')
assert 'officeSaveV679' in read('native/MainActivity.kt') and '_registerOutputs([path],item.tool' in m
assert '--split-per-abi' not in w
print('V679 integration PASS')
