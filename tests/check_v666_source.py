from release_version import PACKAGE_VERSION, DISPLAY_VERSION
"""Static integration contracts. Runtime tests remain required."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart'); c=read('lib/professional_v66.dart'); w=read('lib/workspace_v48.dart'); n=read('native/MainActivity.kt'); p=read('native/PdfToolsV44.kt')
assert PACKAGE_VERSION in read('pubspec.yaml')
assert m.index("label:const _UiText('Dosyayı aç')") < m.index("label:_UiText(_tr('go_files')")
assert m.index("label:const _UiText('Dosyayı aç')") < m.index("label:const _UiText('Aynı aracı tekrar kullan')")
assert 'pdfMaxSide(scanQuality)' in n and 'pdfJpegQuality(scanQuality)' in n
assert 'pairedPage' in n and 'PDRectangle.A4' in n and 'idLayout' in m
assert '_idScanV666' in m and 'late bool _autoScan = false;' in m
assert '_originalV666' in m and '_toneV666' in m
for ext in ('jpg','jpeg','png','webp','bmp','gif','heic','svg','txt','md','csv','html','rtf','epub'):
    assert f"'{ext}':" in c and f"'out_{ext}':" in c
assert 'allowed.contains(extension)' in c and '_FormatPairV666' in c
for key in ('boldV666','italicV666','underlineV666','fontFamilyV666'):
    assert key in w and key in p
assert 'panEnabled:_zoomMode' in w and 'getMaxScaleOnAxis' in w
assert 'receiptExtra' in read('lib/professional_v65.dart') and 'Rechnungsnummer' in read('native/ProfessionalV65.kt')
print('V6.6.6 source contracts PASS (not Android runtime).')
