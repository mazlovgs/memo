from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
p=Path(__file__).resolve().parents[1]
def read(n):return (p/n).read_text()
m=read('lib/main.dart');r=read('lib/release_v670.dart')
assert "part 'release_v670.dart';" in m
assert "_devicePickV670(mime,multiple,source)" in m
assert "deviceThumbnailV55" in r and "getFileMeta" in r and "Icons.radio_button_unchecked" in r
assert "source=='all_archive'" not in m
assert "const Text('Smart Workflow')" not in m
assert "bookGutterV670" in read('native/MainActivity.kt') and "'ratio':split" in r
assert PACKAGE_VERSION in read('pubspec.yaml')
print('V6.7.0 integration contracts PASS')
