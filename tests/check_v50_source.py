from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
s=(r/'lib/app_strings.dart').read_text()
tools=s.split('static const Map<String,List<String>> tools={',1)[1].split('  };',1)[0]
ids=re.findall(r"^\s*['\"](.+?)['\"]:\[",tools,re.M)
assert len(ids)==len(set(ids))==31,ids
m=(r/'lib/main.dart').read_text()
c=(r/'lib/workspace_v48.dart').read_text()
n=(r/'native/MainActivity.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
v=re.search(r'version: 1\.4\.(\d+)\+(\d+)',(r/'pubspec.yaml').read_text())
assert v and int(v.group(1))>=18 and int(v.group(2))>=21
assert 'v50-rotate-handle' in c and 'v50-resize-handle' in c and '_replaceOriginal' in c
assert 'editPdfV44Preview' in c and 'detail:true' in c
assert 'PdfEditorV50Rules.tiles' in n and 'PdfEditorV50Rules.copyVerified' in n
assert 'pdfReaderSizeV50' in n and 'pdfReaderSizeV50' in m
assert 'Canlı önizleme (yaklaşık)' in m and 'Icons.add_location_alt' not in m[m.index('Widget _positionPreview'):m.index('Widget _positions',m.index('Widget _positionPreview'))]
assert 'V50RegressionTest' in w and 'v50_canvas_test.dart' in w
print('V5.0 source checks PASS: 31 stable tool IDs; gesture handles, exact edit path, OCR detail, archive integrity, live preview. Not device execution.')
