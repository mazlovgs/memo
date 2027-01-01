from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
m=r('lib/main.dart'); n=r('native/MainActivity.kt'); c=r('lib/count_studio_v705.dart'); b=r('native/CountStudioV705.kt'); j=r('native/ObjectCounterV705.java'); o=r('native/OfficeEditorV679.java'); d=r('lib/office_editor_v679.dart'); w=r('.github/workflows/build-apk.yml')
assert f'TospikPDF {DISPLAY_VERSION}' in m and f'version: {PACKAGE_VERSION}' in r('pubspec.yaml')
for method in ['prepareCountV705','countObjectsV705','exportCountV705']: assert method in n and method in c
assert "_profileV677=='Akıllı Sayım'" in m and "'Akıllı Sayım'" in r('lib/scanner_v693.dart')
assert 'ObjectCounterV705.count' in b and 'fd.sync()' in b and 'PdfDocument()' in b
assert 'MAX_CANDIDATES' in j and 'MAX_NS' in j and 'lowTexture' in j
assert 'editPptPictureV705' in o and 'pictureV705' in d and 'slideObjectsV705' in d and 'checkpointV700()' in d
for f in ['native/ObjectCounterV705.java','native/CountStudioV705.kt','lib/count_studio_v705.dart','tests/V705ObjectCounterTest.java','tests/V705PptPictureTest.java','tests/check_v705_source.py']:assert f in w
print('V705 count / PPT image editing source wiring PASS (not Android execution)')
