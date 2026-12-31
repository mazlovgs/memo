from pathlib import Path
from release_version import PACKAGE_VERSION, DISPLAY_VERSION
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
a=read('native/MainActivity.kt');e=read('native/ExtraTools.kt');d=read('lib/main.dart')
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml') and f'TospikPDF {DISPLAY_VERSION}' in d
assert 'codeSelectionV697.update' in a and 'epoch==CameraXBridge.scanEpochV598' in a and 'codeFormatsV693.isEmpty()' not in a
assert '_codeResettingV697' in d and 'requestV697!=_codeRequestV697' in d
assert 'PdfLayoutV669.openFormV697' in e and 'OfficeConversionV688.excelPageV691' in e
assert 'OpenFormLayoutV697.detect' in read('native/PdfLayoutV669.kt')
assert 'physicalFormV697' in read('native/OfficeDocuments.java') and 'physicalFormV697' in read('lib/office_editor_v679.dart')
assert 'comparisonTopV697:true' in read('lib/release_v670.dart')
print('V697 source integration PASS (not Android runtime validation)')
