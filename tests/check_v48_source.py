from pathlib import Path
r=Path(__file__).resolve().parents[1]
d=(r/'lib/main.dart').read_text()
c=(r/'lib/workspace_v48.dart').read_text()
k=(r/'native/PdfToolsV44.kt').read_text()
n=(r/'native/MainActivity.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
assert "part 'workspace_v48.dart';" in d
assert 'return PdfCanvasV48(' in d and 'IndexedStack(index:_workspaceTab' in d
assert "widget.values['canvas']" in c and "onPanUpdate" in c
assert 'editPdfV44Preview' in c and ('PdfCanvasRulesV48.place' in k or 'PdfCanvasRulesV49.pose' in k)
assert 'visualStream(doc,page)' in k and 'if(args.containsKey("canvas"))canvas' in k
assert 'DocumentEnhancement.inkRow' in n and 'ink = true' in n
assert 'PdfCanvasRulesV48Test' in w and 'v48_canvas_test.dart' in w
import re
version=re.search(r'version: 1\.4\.(\d+)\+(\d+)', (r/'pubspec.yaml').read_text())
assert version and int(version[1])>=16 and int(version[2])>=19
print('V4.8 source-contract checks PASS (not Flutter/Android runtime).')
