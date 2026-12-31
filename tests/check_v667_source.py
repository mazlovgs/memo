from release_version import PACKAGE_VERSION, DISPLAY_VERSION
"""Integration contracts for V6.6.7. Flutter/device execution is still required."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m,w,p,logo,n,l=[read(x) for x in ('lib/main.dart','lib/workspace_v48.dart','native/PdfToolsV44.kt','lib/logo_studio_v599.dart','native/MainActivity.kt','lib/ui_strings_v472.dart')]
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
assert "idCardGeometryV667(parsed, (state['imageAspectV669'] as num?)?.toDouble() ?? 3 / 4)" in m and 'idCardGeometryV667(photoCorners, photoAspect)' in m
assert 'imageAspectV667' in n and 'widget.retakeIdSide!=null?1:2' in m
assert 'widget.idMode&&_pages.length!=2' in m and '_retakeIdV667' in m
for k in ('wrapV667','alignV667','strikeV667'):
    assert k in w and k in p
assert 'pdfReaderSizeV50' in w and '_displayTextSizeV667' in w
assert 'wrapCanvasTextV667' in p
assert '_transformUndoV667' in logo and '_selectLayerAtV667' in logo
assert 'foregroundPainter:_art()' in logo and '_art().paint(canvas,const Size(2048,2048))' in logo
assert "key:ValueKey('pinned-preview/" in m and '_receiptHeaderV667' in read('lib/professional_v65.dart')
for label in ('Ön yüz','Arka yüz','Bu yüzü yeniden çek','Konumu geri al','Renk kodu (HEX)','Metin kutusu genişliği','Üstü çizili'):
    assert '"'+label+'"' in l
print('V6.6.7 integration contracts PASS (not Flutter/Android execution).')
