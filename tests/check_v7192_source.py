from pathlib import Path
m=Path('lib/main.dart').read_text(); n=Path('native/MainActivity.kt').read_text(); c=Path('native/OfficeConversionV688.kt').read_text(); e=Path('native/ExtraTools.kt').read_text()
assert "'mode':'smart688'" in m and '?: "smart688"' in n
assert 'OfficeDocuments.pptxPreserved(target,pages,tmp)' in e
assert 'verifyPresentation(target,pages)' in c and 'verifyRich(target,pages)' in c
assert 'ConversionRulesV46.pages(renderer.pageCount,range)' in c
assert "Text('${(progress*100).floor()}%'" in m and 'widget.onEdit!()' not in m and 'showCompleted=false;' in m
print('V7192 routing/progress checks PASS (static only)')
