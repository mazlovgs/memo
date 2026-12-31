from pathlib import Path
from release_version import PACKAGE_VERSION, DISPLAY_VERSION
def read(p):return Path(p).read_text()
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
assert f'TospikPDF {DISPLAY_VERSION}' in read('lib/main.dart')
w=read('native/OfficeOcrProcessV694.kt')
assert 'killProcess' in w and 'packageName+":office_ocr"' in w and 'unbindService' in w and 'dir.deleteRecursively()' in w
assert 'OfficeOcrServiceV694' in read('.github/workflows/build-apk.yml')
n=read('native/MainActivity.kt')
assert 'neutralPages' in n and 'visualSources=previews' in n and 'CodeHistoryV694.persistable' in n
assert 'endRow' in read('lib/office_editor_v679.dart') and 'endCol' in read('lib/office_editor_v679.dart')
assert 'OperationProgressV64.run(job,action)' in n and 'pending.peekFirst()' in read('native/OperationProgressV64.kt')
assert 'V694RegressionTest' in read('.github/workflows/build-apk.yml')
print('V694 source checks PASS')
