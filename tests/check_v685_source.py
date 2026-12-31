from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart');n=read('native/MainActivity.kt');s=read('lib/release_v670.dart');w=read('.github/workflows/build-apk.yml')
assert PACKAGE_VERSION in read('pubspec.yaml')
assert 'exportExtractedTextV685' in n and 'exportExtractedTextV685' in s
assert 'com.google.mlkit:translate:' not in w and 'translateTextV675' not in n
assert 'DocumentEngineV685.choose' in read('native/PdfLayoutV669.kt')
assert 'OcrRegionsV694.merge' in read('native/OfficeOcrV679.kt') and 'overlaps!=1' in read('native/OcrRegionsV694.java')
assert '_comparisonInputsV685' in m and 'comparisonContentV685' in n and 'comparisonContentV685' in s
assert 'style-brush-v685' in read('lib/workspace_v48.dart')
print('V685 source wiring PASS')
