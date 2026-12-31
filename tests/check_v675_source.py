from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart');n=read('native/MainActivity.kt');s=read('lib/release_v670.dart');w=read('.github/workflows/build-apk.yml')
assert m.count("'signatureXV675':draft.signatureXV675")==2
assert n.count('ScanStudioV675.signature(processed,')==2
assert m.count("'inkOnlyV675':draft.inkOnlyV675")==2 and n.count('ScanStudioV675.sharpen(processed)')==2
assert 'BookDewarpV675.estimate' in read('native/ScanStudioV675.kt')
assert "'dewarpV675':dewarp" in s and 'ScanStudioV675.dewarp(half)' in read('native/ProfessionalV65.kt')
assert 'portrait35x45' in m and 'portrait35x45' in n and 'for(row in 0..1)for(col in 0..2)' in n
assert '125f' in n and '88f' in n and '85.6f' in n and '53.98f' in n
assert 'extractedTextPageV685' in s and 'exportExtractedTextV685' in n and 'translateTextV675' not in n
assert 'com.google.mlkit:translate:' not in w
assert 'flutter build appbundle --release' in w and 'jarsigner -verify' in w and 'Bundle signing certificate mismatch' in w
assert 'TOSPIK_RELEASE_BUILD' in w and 'workflow_dispatch' in w
assert PACKAGE_VERSION in read('pubspec.yaml')
print('V6.7.5 integration checks PASS (not Android execution)')
