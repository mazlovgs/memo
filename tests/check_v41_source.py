"""Static source-contract checks; these do not substitute for Flutter or Android tests."""
from pathlib import Path
import re
root = Path(__file__).resolve().parents[1]
dart = (root / "lib/main.dart").read_text()
kotlin = (root / "native/MainActivity.kt").read_text()
workflow = (root / ".github/workflows/build-apk.yml").read_text()

# The new platform calls must have handlers in the checked-in native source.
calls = ["archiveDocuments", "loadFileIndex", "saveFileIndex", "deleteArchivedDocuments",
         "pdfReaderInfo", "pdfReaderPage", "pdfReaderSearch", "getFileMeta", "pickFiles", "mergePdfs"]
for name in calls:
    assert f"'{name}'" in dart, name
    assert f'"{name}" ->' in kotlin, name
# Local archiving is shareable, but no broad access to other private files.
assert 'files-path name="tospik_documents" path="documents/"' in workflow
assert 'File(filesDir, "documents/"' in kotlin
assert "root.path + File.separator" in kotlin
merge = kotlin.split("private fun mergePdfUris(", 1)[1].split("private fun renderReaderPage(", 1)[0]
assert "PDFMergerUtility" in merge and "mergeDocuments(" in merge
assert "PdfRenderer" not in merge and "Bitmap" not in merge
assert "uris.forEachIndexed" in merge and "merger.addSource(source)" in merge
assert "await _pickToolSourcesV665(_mimeForTool(id),_supportsMultiV671(id))" in dart
assert "ReorderableListView.builder" in dart and "_syncToolInputs();" in dart
assert "archiveDocuments" in dart.split("Future<void> _registerOutputs(", 1)[1].split("Future<bool> _ensureCameraPermission", 1)[0]
assert "processedItems = [];" not in dart.split("Future<void> clearCache()", 1)[1].split("Future", 1)[0]
assert 'renderer.pageCount <= 12' not in kotlin
assert 'coerceAtMost(12)' not in kotlin
assert '12 sayfa' not in dart
assert 'OfficeDocuments.writePdfDocx(outFile,renderer.pageCount' in kotlin
assert 'DocxPageAsset' not in kotlin
assert 'bitmap.recycle()' in kotlin
java = (root / "native/OfficeDocuments.java").read_text()
assert 'for(int i=0;i<pageCount;i++)' in java
assert 'jpeg.write(zip)' in java
assert 'partial.renameTo(output)' in java
assert 'DocumentsContract.EXTRA_INITIAL_URI' in kotlin
assert '"primary:Download"' in kotlin and '"primary:"' in kotlin
assert "'startLocation': startLocation" in dart
for source in ['Google Drive', 'Dropbox', 'OneDrive', 'SharePoint', 'İşlem yaptığınız dosyalar', 'Dahili depolama', 'İndirmeler']:
    assert source in dart, source
for fixture in ["Tospik-test-A.pdf", "Tospik-test-B.pdf", "Tospik-test-25-sayfa.pdf"]:
    assert (root / "tests/fixtures" / fixture).read_bytes().startswith(b"%PDF-")
print("V4.1.1 source-contract checks passed (not an Android runtime test).")
