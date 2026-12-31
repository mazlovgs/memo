from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
def read(p): return (r/p).read_text()
m=read('lib/main.dart'); n=read('native/MainActivity.kt'); c=read('lib/workspace_v48.dart'); p=read('native/PdfToolsV44.kt'); l=read('lib/logo_studio_v599.dart'); a=read('lib/account_v58.dart'); w=read('.github/workflows/build-apk.yml')
assert 'softFocusV600' in n and 'softFocus:photo?' in m
assert '_screenModeV600' in m and 'focusStartedV600' in n and 'focusFinishedV600' in n
assert 'fitV600' in p and 'fitTextV600' in c and 'textColorV600' in c
assert 'PDFormXObject' in p and 'selectedSize*effectiveSizeFactor' in p
assert '_positions' in l and '_scales' in l and '_angles' in l and 'custom:_custom' in l and 'Future<String> svg()' in l and "format==\"SVG\"" in n
assert 'image/svg+xml' in m and len(re.findall(r'case \d+:return p\.\.',l))>=10
assert 'facebookSignInV600' in n and 'facebook.com' in a and 'TOSPIK_FACEBOOK_ENABLED' in w
assert 'FacebookAccountV600.kt.in' in w and 'LoginManager.getInstance()' in read('native/FacebookAccountV600.kt.in')
assert 'TOSPIK_FACEBOOK_APP_SECRET' not in w
cloud=m[m.index('Future<void> _openCloudProvider'):m.index('Widget _archiveThumb')]
assert 'if(!_commerce.cloudAccessV602)' in cloud and "_pickInputs('*/*',true)" in cloud and '_CloudAccessV64' in cloud and '"cloudV64" ->' in n
assert (r/'native/tospik_launcher_v60.png').is_file()
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
print('V6.0 source contracts PASS; not Flutter/Android runtime.')
