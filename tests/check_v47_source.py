"""V4.7 source contract checks; not a substitute for Android or Flutter execution."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
dart=(root/'lib/main.dart').read_text()
strings=(root/'lib/app_strings.dart').read_text()
native=(root/'native/MainActivity.kt').read_text()
workflow=(root/'.github/workflows/build-apk.yml').read_text()
pub=(root/'pubspec.yaml').read_text()
for method in ('appInfoV47','storageInfoV47','loadSettingsPrefs','saveSettingsPrefs','exportScannedPdf'):
    assert f"'{method}'" in dart and f'"{method}" ->' in native,method
for pref in ('theme','scanQuality','scanFormat','appLang'):
    assert f"'{pref}'" in dart and f'"{pref}"' in native,pref
assert "showCompleted ? IconButton" in dart and "_leaveCompleted();" in dart
assert "setState(_clearToolSession)" in dart and "'discard_title'" in dart
assert "class _ToolFilePickerV47" in dart and "await _pickToolSourcesV665(_mimeForTool(id),_supportsMultiV671(id))" in dart
assert "if(create||_toolInputs.isNotEmpty)" in dart
assert "GlobalMaterialLocalizations.delegates" in dart and "flutter_localizations:" in pub
assert "Sürüm 1.1.1" not in dart and "_LoginPage" not in dart
assert "PreferencesV47.maxSide(scanQuality)" in native
assert "PreferencesV47.jpegQuality(scanQuality)" in native
assert "if(png) Bitmap.CompressFormat.PNG" in native
assert "if (isImageScan) return 'JPG'" not in dart
targets=native.split("private fun tospikCacheTargets()",1)[1].split("private fun uriForCacheFile",1)[0]
assert 'filesDir' not in targets and 'tospikCacheTargets()' in targets
assert 'File(filesDir, "documents")' in native
tool_ids=re.findall(r"""ToolSpec\(id:\s*(['"])(.*?)\1,""",dart)
for _,tool in tool_ids:
    if tool=='id':continue
    assert (f"'{tool}'" in strings or f'"{tool}"' in strings),tool
assert re.search(r"version: 1\.4\.\d+\+\d+", pub)
assert "PreferencesV47Test" in workflow
assert "flutter test" in workflow
print("V4.7 source-contract checks PASS (not Android runtime).")
