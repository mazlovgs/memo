from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
from release_version import PACKAGE_VERSION, DISPLAY_VERSION
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
assert f'TospikPDF {DISPLAY_VERSION}' in read('lib/main.dart')
assert 'codeConfirmationV696.accept(readLiveCodesV677(proxy))' in read('native/MainActivity.kt')
assert 'codePersistableV694(c.value,c.format)' in read('lib/main.dart')
assert 'if(!code.sensitive)SelectableText(code.value)' in read('lib/scanner_v693.dart')
assert 'splitBookV65' in read('lib/release_v670.dart') and "'path':orientedPath" in read('lib/release_v670.dart')
assert 'editDrawingsV696(drawing' in read('native/OfficeEditorV679.java')
assert 'refinePaleControlsV696(chosen' in read('native/PdfLayoutV669.kt')
assert 'paleControlsV696(pixels,w,h,words)' in read('native/TableGridV674.java')
print('V696 source routing checks PASS (not Android runtime validation)')
