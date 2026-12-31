from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
def read(p):return Path(p).read_text()
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
assert f'TospikPDF {DISPLAY_VERSION}' in read('lib/main.dart')
o=read('native/OfficeOcrV679.kt')
worker=read('native/OfficeOcrProcessV694.kt')
assert 'OfficeOcrProcessV694.run' in o and '18000L' in worker and 'bitmap.recycle()' in worker and 'OcrRegionsV694.select' in o
c=read('native/OfficeConversionV688.kt')
assert 'VisualLayoutV691.detect' in c and 'VisualLayoutV692.detect' in c and 'GuardedSheetV692.detect' in c
assert 'allowPartial' in c and 'native.isEmpty()&&raw.isBlank()' in read('native/ExtraTools.kt')
assert 'officeMediaPageV689' in read('tests/flutter/v685_comparison_test.dart')
assert 'late bool _autoScan = false;' in read('lib/main.dart')
assert '_sheetFitRatio' in read('lib/office_editor_v679.dart')
assert 'V692RegressionTest' in read('.github/workflows/build-apk.yml')
print('V692 integration source checks PASS')
