from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart')
n=read('native/MainActivity.kt')
assert f'TospikPDF {DISPLAY_VERSION}' in m and PACKAGE_VERSION in read('pubspec.yaml')
assert '(_profileV677==\'Metin OCR\'&&!automatic)' in m
assert '_erasePointersV684' in m and '_eraseUndoV684' in m and '_eraseRedoV684' in m
assert "('Görsel düzenle','Düzenle / sil'" not in m
assert '_ScannerCodeDetailsV693' in m and 'Clipboard.setData' in read('lib/scanner_v693.dart') # Full results page replaces the old sheet.
assert 'scanOcrExecutorV684.execute' in n and 'listOf(90f,270f,180f)' in n
assert 'modelsPreparedV684' not in n and 'exportExtractedTextV685' in read('lib/release_v670.dart')
assert 'detectForm684' in read('native/PdfLayoutV669.kt')
assert 'stage(completed,selected.size,1,5)' in read('native/ExtraTools.kt')
assert 'style-copy-v684' in read('lib/workspace_v48.dart')
print('V684 source wiring PASS')
