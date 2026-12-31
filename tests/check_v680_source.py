from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart');p=read('lib/professional_v65.dart');n=read('native/MainActivity.kt')
assert "('Akıllı Sil','Akıllı Sil','Smart erase','Intelligent löschen')" in m and 'initialEraseV680:profile==' in m
assert 'docx-editor-v680' in m and "if(!keyboard)Padding" in m
assert 'onPointerDown:' in p and 'transformationController:_zoomV680' in p and '_pinchV680=true' in p
assert '_checkpointV680()' in p and '_historyV680(true)' in p
assert 'nativeValues' in n and 'nativeValues' in p
assert 'black.color=m.color' in read('native/ProfessionalV65.kt')
assert "v['tile']==true" in m and 'WorkbenchRulesV680.tileCount' in read('native/PdfToolsV43.kt')
assert 'WorkbenchRulesV680.percentSize' in read('native/ExtraTools.kt')
for f in ['native/MainActivity.kt','native/ExtraTools.kt','native/PdfToolsV45.kt']:
    assert 'DocumentOcrV680.fromVision' in read(f)
assert 'OfficeOcrV679.words' in read('native/DocumentOcrV680.kt')
assert '--split-per-abi' not in read('.github/workflows/build-apk.yml')
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
print('V680 source integration PASS (not runtime)')
