"""Static source-contract checks, not Android execution."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
dart = (root / "lib/main.dart").read_text()
native = (root / "native/MainActivity.kt").read_text()
engine = (root / "native/PdfToolsV42.kt").read_text()
workflow = (root / ".github/workflows/build-apk.yml").read_text()
for method in ("splitPdf", "organizePdf", "compressPdf"):
    assert f"'{method}'" in dart
    assert f'"{method}" ->' in native
for method in ("split", "organize", "compress"):
    assert f"PdfToolsV42(this).{method}(" in native
for mode in ("ranges", "fixed", "all", "extract", "remove", "size"):
    assert f"'{mode}'" in dart
assert "PDFCloneUtility" in engine and "PdfRenderer" not in engine
assert "PdfPagePlan.fittingEnd" in engine and "best.length() in 1L..capBytes" in engine
assert "resources.put(n, it)" in engine
assert "target.length() >= originalBytes" in engine
assert "doc.signatureDictionaries.isEmpty()" in engine
assert "require(!doc.isEncrypted)" in engine
assert "class _OrganizePdfEditor" in dart and "class _SplitPagePicker" in dart
assert "class _PdfEditEntry" in dart
assert "native/PdfToolsV42.kt" in workflow and "native/PdfPagePlan.java" in workflow
assert "PdfPagePlanTest" in workflow
print("V4.2 source-contract checks passed (not Android runtime).")
