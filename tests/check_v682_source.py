from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
def read(p): return Path(p).read_text()
m=read('lib/main.dart')
canvas=read('lib/workspace_v48.dart')
android=read('native/MainActivity.kt')
workflow=read('.github/workflows/build-apk.yml')
assert PACKAGE_VERSION in read('pubspec.yaml')
for method in ['pickCertificateV682','signCertificateV682','verifySignatureV682']:
    assert method in m and method in android
assert 'certificateSignV682' in canvas and 'CertificateSignV682.sign' in android
picker=android.split('"pickCertificateV682" ->',1)[1].split('"signCertificateV682" ->',1)[0]
assert 'Intent.ACTION_OPEN_DOCUMENT' in picker and 'takePersistableUriPermission' not in picker and 'readMetaAndCache' not in picker
assert 'PdfiumSearchV682.additionalMatches' in android and 'Build.VERSION.SDK_INT>=35' in android and 'allowExtraSearch' in android
assert 'searchText(query)' in read('native/PdfiumSearchV682.java')
assert 'PdfArchiveV682.initialize' in read('native/PdfToolsV45.kt')
assert 'tospik_srgb_v2.icc' in workflow and 'tospik_srgb_v2.icc' in read('native/PdfToolsV45.kt')
assert 'scripts/test_engines_v682.sh' in workflow and 'vera-maven.jar' in read('scripts/test_engines_v682.sh')
assert 'org.apache.poi:poi' not in workflow and not Path('native/PoiLegacyV682.java').exists()
assert 'org.bouncycastle:bcprov-jdk15to18:1.83' in workflow
assert not any(x in workflow for x in ['--split-per-abi','-dontwarn org.bouncycastle.**'])
print('V682 integration and preservation checks PASS (not device execution)')
