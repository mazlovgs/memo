from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
a=read('native/MainActivity.kt');d=read('lib/main.dart');g=read('native/GuardedSheetV692.java');o=read('native/OfficeOcrV679.kt')
assert 'BarcodeRulesV695.nv21' in a and 'codePendingEpochV695==epoch' in a
# V697 intentionally continues scanning after the first result; epoch guards protect reset.
assert 'codeFormatsV693.isEmpty()' not in a and 'codeSelectionV697.update' in a and 'epoch==CameraXBridge.scanEpochV598' in a and 'proxy.close()' in a
assert 'onScaleUpdate' in d and 'd.pointerCount<2' in d and 'onPlatformViewCreated:_previewCreatedV695' in d
assert 'regionalTrial:Boolean=false' in o and 'primary.isNotEmpty()&&!regionalTrial' in o
assert 'taskId' in a and 'job.id!=id' in read('native/OperationProgressV64.kt')
assert 'items,true)' in read('native/OfficeConversionV688.kt') and 'regional-' in g
assert 'creaseV695' in read('native/SmartRulesV669.java')
from release_version import PACKAGE_VERSION
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
print('V695 source integration checks PASS (not Android runtime validation)')
