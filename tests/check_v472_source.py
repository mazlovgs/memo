from pathlib import Path
import re
r = Path(__file__).resolve().parents[1]
main = (r/'lib/main.dart').read_text()
strings = (r/'lib/ui_strings_v472.dart').read_text()
native = (r/'native/MainActivity.kt').read_text()
workflow = (r/'.github/workflows/build-apk.yml').read_text()
keys = re.findall(r'^\s*"([^"]+)": \[', strings, re.M)
assert len(keys) >= 350 and len(keys) == len(set(keys))
assert 'UiStringsV472.translate(data, Localizations.localeOf(context).languageCode)' in main
assert ('detectLive(' in native or 'PageOutlineV476.analyzeLiveOriented(' in native) and 'LiveScanRulesV472.stableV594(' in native
assert 'LiveScanRulesV472Test' in workflow
assert re.search(r'version: 1\.4\.\d+\+\d+', (r/'pubspec.yaml').read_text())
assert '_shortOutputName' in main
print("V4.7.2 source checks passed.")
