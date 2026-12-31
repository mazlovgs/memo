from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(p):return (r/p).read_text()
m=read('lib/main.dart');n=read('native/MainActivity.kt');e=read('lib/office_editor_v679.dart');g=read('native/PdfLayoutV669.kt');w=read('.github/workflows/build-apk.yml')
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml') and f'TospikPDF {DISPLAY_VERSION}' in m
assert 'exportScannedOfficeV688' in m and 'exportScannedOfficeV688' in n
assert m.index("'exportScannedOfficeV688'")<m.index("'exportScannedPdf'",m.index('Future<bool> _saveScanDraftWithDialog'))
assert 'draftModeV688:true' in m and 'await _registerOutputs([saved]' in m and 'widget.draftModeV688' in e
assert 'smart688' in m and 'OfficeConversionV688.pdfToRich' in n
assert 'EngineManagerV688.choose' in g and 'compact(detail)' in g
assert 'RichDocxV688.preview' in read('native/OfficeEditorV679.java') and 'RichDocxV688.modelXml' in read('native/OfficeEditorV679.java')
assert 'V688RegressionTest' in w and 'check_v688_source.py' in w
print('V688 source routing PASS')
