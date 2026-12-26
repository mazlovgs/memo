from pathlib import Path
root=Path(__file__).resolve().parents[1]
dart=(root/'lib/main.dart').read_text()
native=(root/'native/MainActivity.kt').read_text()
engine=(root/'native/PdfToolsV43.kt').read_text()
wf=(root/'.github/workflows/build-apk.yml').read_text()
for method in ['decoratePdf','pdfDecorPreview']:
    assert f"'{method}'" in dart and f'"{method}"' in native
for old in ['addPageNumbersToPdf','addWatermarkToPdf','rotatePdfPages']:
    assert old not in native
assert 'PDPageContentStream' in engine and 'PdfRenderer' not in engine
assert 'LosslessFactory.createFromImage' in engine
assert 'page.rotation=' in engine and 'page.cropBox=PDRectangle' in engine
assert 'PDFDisplayGeometry' not in engine and 'PdfDisplayGeometry.matrix' in engine
assert 'previewIndex!=null && index!=previewIndex' in engine
assert 'temporary?.let { File(it).delete() }' in native
assert 'doc.signatureDictionaries.isEmpty()' in engine
assert 'PdfDisplayGeometryTest' in wf and 'native/PdfToolsV43.kt' in wf
assert 'class _PdfV43Options' in dart and 'Önizlemeyi oluştur' in dart
print('V4.3 source-contract checks PASS (not Android runtime).')
