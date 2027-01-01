from pathlib import Path
r=Path(__file__).resolve().parents[1]
c=(r/'lib/workspace_v48.dart').read_text()
m=(r/'lib/main.dart').read_text()
n=(r/'native/MainActivity.kt').read_text()
p=(r/'native/PdfToolsV44.kt').read_text()
t=(r/'lib/ui_strings_v472.dart').read_text()
assert 'v53-draw-surface' in c and '_finishMark' in c and '_checkpoint();' in c
assert '"ink","highlight","box"' in p and 'setNonStrokingAlphaConstant(.28f)' in p
assert "'words':_wordMode" in c and 'line.elements.forEach' in n
assert "await _replaceOriginal({'text':pair[0]},pair[1])" in c
assert "'openedV53'" in m and "'downloadsV53'" in m and '_rememberOpened' in m
assert "_storageCard('İndirmeler'" in m and "startLocation: location" in m
assert "_ui('${visible.length} araç')" in m
assert 'GridView.builder' in m[m.index('class _OrganizePdfEditorState'):]
for label in ['Kalem','Vurgula','Dikdörtgen','Kelime bazında tara','Açıldı','İşlendi']:
    assert '"'+label+'"' in t
assert 'check_v53_source.py' in (r/'.github/workflows/build-apk.yml').read_text()
print('V5.3 source checks PASS: PDF marks, OCR words, history, translations and grid controls. Not runtime.')
