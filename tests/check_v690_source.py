from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
def read(p):return Path(p).read_text()
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
assert f'TospikPDF {DISPLAY_VERSION}' in read('lib/main.dart')
o=read('native/OfficeConversionV688.kt');e=read('native/ExtraTools.kt')
assert 'ContentGuardV690.analyze' in o and 'analysis.counts' in o
assert 'views.add(sourceView' in o and 'OfficeConversionV688.sourceView' in e
assert 'OfficeVisualXlsxV690.append' in read('native/OfficeDocuments.java')
assert 'sourceView' in read('lib/office_editor_v679.dart')
assert 'V690RegressionTest' in read('.github/workflows/build-apk.yml')
assert '"production": false' in read('benchmarks/v690/actual-results.json')
print('V6.9.0 integration checks PASS')
