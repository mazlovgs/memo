from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
w=read('.github/workflows/build-apk.yml');p=read('native/PdfLayoutV669.kt');s=read('scripts/build_engines_v681.sh')
assert 'onnxruntime-android:1.23.2' in w and 'Build and verify additional offline engines V681' in w
assert 'native/LearnedGridV681.java tests/V681RegressionTest.java' in w
assert 'check_v681_model.py' in s and 'V681RegressionTest' in s and 'sha256sum --check' in s
assert 'TIFFReadRGBAImageOriented' in read('native/tiff_v681/tiff_core.cpp')
assert 'TiffEngineV681.writePage(dst,i>0' in read('native/ConversionsV66.kt') and 'out_tiff' in read('lib/professional_v66.dart')
assert 'TiffEngineV681.count(it)' in read('native/ConversionsV66.kt') and 'TiffEngineV681.decode(file,index,2400)' in read('native/ConversionsV66.kt')
assert 'session.run(inputs)' in read('native/TableModelV681.kt') and 'env.createSession(file.absolutePath' in read('native/TableModelV681.kt')
assert 'if(exact!=null&&DocumentEngineV685.preserves(exact,words)&&(engine!="auto"||EngineManagerV688.acceptClosed(exact,words)))return exact' in p and '"classic"->old()?.takeIf' in p
assert 'tableEngine' in read('lib/main.dart') and 'tableEngine' in read('native/ExtraTools.kt')
# V7.1.9.3 intentionally replaces the legacy PDF-to-PPT table option
# with fidelity-first slides. Keep the table engine checks for other routes.
m=read('lib/main.dart'); e=read('native/ExtraTools.kt')
assert "if(tool=='PDF -> PowerPoint') 'editable':false" in m
assert 'editableTables' not in m and 'editableTables' not in e
ppt=e.split('private fun pdfToPpt(',1)[1].split('private fun pdfToExcel(',1)[0]
assert 'OfficeDocuments.pptxPreserved(target,pages,tmp)' in ppt
assert 'OfficeQualityV689.verifyPresentation(target,pages)' in ppt
assert 'Bitmap.CompressFormat.PNG' in ppt and 'OcrRetryV678' not in ppt
assert 'pptTableV681' in read('native/OfficeDocuments.java')
assert 'TableModelV681.grid(this,bitmap,pixels' in read('native/MainActivity.kt')
assert '--split-per-abi' not in w
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
print('V681 source wiring PASS (not Android runtime)')
