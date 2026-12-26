from pathlib import Path
r=Path(__file__).resolve().parents[1]
d=(r/'lib/main.dart').read_text()
c=(r/'lib/workspace_v48.dart').read_text()
k=(r/'native/PdfToolsV44.kt').read_text()
n=(r/'native/MainActivity.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
import re
version=re.search(r'version: 1\.4\.(\d+)\+(\d+)', (r/'pubspec.yaml').read_text())
assert version and int(version[1])>=17 and int(version[2])>=20
for symbol in ('pdfCanvasOcrV49','ScanToneV49.enhance'): assert symbol in n
for symbol in ('_openMergeEditor','mergeOnly:true','_openDocumentWorkspace','_openCropFull','_positionPreview'): assert symbol in d
for symbol in ('_checkpoint','_restoreRedo','v49-angle-slider','pdfCanvasOcrV49','ocrReplace'): assert symbol in c
assert 'PdfCanvasRulesV49.pose' in k and '"ocrReplace"' in k
for f in ('V49RegressionTest','ScanToneV49.java','PdfCanvasRulesV49.java','v49_canvas_test.dart'): assert f in w
assert 'positionX' in (r/'native/PdfToolsV43.kt').read_text()
print('V4.9 source-contract checks PASS (not Flutter/Android runtime).')
