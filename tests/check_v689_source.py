from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
def read(p): return Path(p).read_text(encoding="utf-8")
n=read("native/MainActivity.kt")
o=read("native/OfficeConversionV688.kt")
d=read("lib/office_editor_v679.dart")
assert f'version: {PACKAGE_VERSION}' in read("pubspec.yaml")
assert 'visualSources' in n and 'OfficeConversionV688.fromImages(this,previews,format,visualSources)' in n
assert 'ContentGuardV690.analyze' in o and 'OfficeQualityV689.verifyRich' in o
assert 'officeMediaPageV689' in n and 'officeMediaPageV689' in d
assert 'InteractiveViewer.builder' in d and 'cellStyles' in d
assert 'DocumentLayoutV689.classify' in read("native/PdfLayoutV669.kt")
assert 'tmp.renameTo(target)' in read("native/OfficeEditorV679.java")
assert 'V689RegressionTest' in read(".github/workflows/build-apk.yml")
print("V6.8.9 integration source checks PASS")
