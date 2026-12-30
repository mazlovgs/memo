from pathlib import Path
root=Path(__file__).resolve().parents[1]
dart=(root/'lib/main.dart').read_text()
native=(root/'native/MainActivity.kt').read_text()
engine=(root/'native/PdfToolsV45.kt').read_text()
wf=(root/'.github/workflows/build-apk.yml').read_text()
assert "'documentV45'" in dart and '"documentV45" ->' in native
assert "'ocrPdfExtract'" in dart and '"ocrPdfExtract" ->' in native # scan screen compatibility
for script in ('chinese','devanagari','japanese','korean'):
    assert f'text-recognition-{script}:16.0.1' in wf
    assert f'vision.text.{script}.' in engine
assert 'PDFTextStripper' in engine and 'RenderingMode.NEITHER' in engine
assert 'if(pdf)src.save(target)' in engine
assert 'src.signatureDictionaries.isEmpty()' in engine
archive=Path('native/PdfArchiveV682.java').read_text()
assert 'PDOutputIntent' in archive and 'PDMetadata' in archive and 'PdfArchiveV682.initialize' in engine and 'pdfa_aday' in engine
assert 'TextDocumentV45.wrap' in engine and 'TextDocumentV45.docx' in engine
assert 'downloadedOcrLangs' not in dart and 'class _DocumentV45Options' in dart
assert 'TextDocumentV45Test' in wf
assert 'renderer.pageCount <= 200' not in native
print('V4.5 source-contract checks PASS (not Android runtime).')
