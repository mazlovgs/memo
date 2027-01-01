from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
m=r('lib/main.dart');w=r('.github/workflows/build-apk.yml');n=r('native/PdfToolsV42.kt');e=r('native/PdfScanEvidenceV703.kt');j=r('native/ScanCompressionV703.java')
assert DISPLAY_VERSION in m and PACKAGE_VERSION in r('pubspec.yaml')
assert 'PdfScanEvidenceV703.collect(doc)' in n and 'ScanCompressionV703.scanLike' in n
assert 'ScanCompressionV703.Quality()' in n and 'BitmapFactory.decodeByteArray' in n
assert 'if(guardedScan)1' in n and 'replacement.width!=image.width' in n and 'scan_quality_or_size' in n
assert 'if(level=="lossless")null' in n and 'rejectionReasons' in n and 'scanReencoded' in m
assert 'PDFStreamParser' in e and 'eligible.removeAll(rejected)' in e and 'safeGraphicsState' in e
assert 'edgeRetention()>=.92' in j and 'colorMae()<=9.0' in j
assert "profile=='PowerPoint'?'PPTX'" in m and "'PowerPoint','Metin OCR'" in r('lib/scanner_v693.dart')
assert 'OfficeDocuments.pptxRichV703' in r('native/OfficeConversionV688.kt')
assert 'format in setOf("DOCX","XLSX","PPTX")' in r('native/MainActivity.kt')
assert 'pptRichV703' in r('native/OfficeDocuments.java') and 'pptPreviewV703' in r('native/OfficeEditorV679.java')
assert 'stylePptV703' in r('native/OfficeEditorV679.java') and 'ppt/media/slide' in r('native/OfficeMediaV689.kt')
for f in ['V703ScanCompressionTest','V703PptxTest','tests/check_v703_source.py','native/PdfScanEvidenceV703.kt']:assert f in w
print('V703 scan compression and camera PPTX source integration PASS (not Android execution)')
