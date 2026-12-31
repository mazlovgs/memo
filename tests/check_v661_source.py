from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
p=Path(__file__).resolve().parents[1]
def r(x):return (p/x).read_text()
ui=r('lib/professional_v66.dart');native=r('native/ConversionsV66.kt')
assert 'PDF’ye dönüştür' in ui and 'PDF’den dönüştür' in ui
for ext in ['jpg','jpeg','png','webp','bmp','gif','heic','svg','txt','csv','md','html','rtf','epub']:
    assert "'out_"+ext+"'" in ui
    assert '"'+ext+'"' in native
assert "reverse?'application/pdf'" in ui
assert 'pdfImages(files,out' in native and 'pdfDocuments(files,out' in native
assert 'OperationProgressV64.units(++done,total)' in native
assert 'ReverseFormatsV661.document' in native and 'HeifWriter.Builder' in native
assert PACKAGE_VERSION in r('pubspec.yaml')
assert 'heifwriter:1.0.0' in r('.github/workflows/build-apk.yml')
assert 'application/epub+zip' in r('lib/main.dart')
print('V6.6.1 PASS: reverse format source contracts, not Android runtime.')
