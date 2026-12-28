from pathlib import Path
root=Path(__file__).resolve().parents[1]
dart=(root/'lib/main.dart').read_text()
native=(root/'native/MainActivity.kt').read_text()
engine=(root/'native/PdfToolsV44.kt').read_text()
wf=(root/'.github/workflows/build-apk.yml').read_text()
for method in ['editPdfV44','editPdfV44Preview']:
    assert f"'{method}'" in dart and f'"{method}"' in native
assert 'signPdfWithImage' not in native
assert 'PdfRenderer' not in engine and 'PDPageContentStream' in engine
assert 'PDFStreamParser' in engine and 'ContentStreamWriter' in engine
assert 'f is PDType1Font&&!f.isEmbedded' in engine and 'count==1' in engine
assert 'PdfEditRules.fitV600' in engine and 'adjustment(original,replacement)' in (root/'native/PdfEditRules.java').read_text()
assert 'policy.setEncryptionKeyLength(256)' in engine
assert 'isOwnerPermission' in engine and 'InvalidPasswordException' in engine
assert 'doc.signatureDictionaries.isEmpty()' in engine and 'verifyContents(verified)' in engine
assert 'class _PdfV44Options' in dart and "args.remove('password')" in dart
assert 'native/PdfToolsV44.kt' in wf and 'PdfEditRulesTest' in wf
print('V4.4 source-contract checks PASS (not Android runtime).')
