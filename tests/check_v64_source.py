from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
def read(p):return (r/p).read_text()
m=read('lib/main.dart'); c=read('native/CloudAccessV64.kt'); n=read('native/MainActivity.kt'); w=read('.github/workflows/build-apk.yml')
s=read('lib/logo_art_v602.dart'); ui=read('lib/cloud_access_v64.dart')
assert PACKAGE_VERSION in read('pubspec.yaml')
assert 'Bulut hesaplarına doğrudan erişim (desteklenen sağlayıcılar)' in read('lib/commerce_v51.dart')
assert 'Bütün araçlara sınırsız erişim' not in read('lib/commerce_v51.dart')
assert '31 belge aracı' not in read('lib/commerce_v51.dart')
assert 'progressV64' in m and 'OperationProgressV64.units' in n
assert 'code_challenge_method' in c and 'code_verifier' in c and 'Auth.startOAuth2PKCE' in c
assert 'drive.file' in c and 'AuthorizationRequest.builder' in c
assert 'AccountVaultV58' in c and 'tokens never cross' in c
assert 'cloudV64.onActivityResult' in n and 'cloudV64.onRedirect(intent.data)' in n
assert '"cloudV64" ->' in n and "invokeMethod<dynamic>('cloudV64'" in ui
assert 'files/download' in c and 'files/upload' in c and '/upload/drive/v3/files' in c
assert 'msauth' in w and 'com.dropbox.core.android.AuthActivity' in w
assert 'TOSPIK_DROPBOX_APP_KEY' in w and 'TOSPIK_MICROSOFT_CLIENT_ID' in w
assert 'DocxContentV64.read' in n and 'nativeText' in n and 'StaticLayout.Builder.obtain' in n
assert 'line.take(95)' not in n
assert 'naturalFileCompareV64' in m
motifs=re.search(r'_baseNames=\[(.*?)\]',s).group(1).count("'")//2
styles=re.search(r'styles=\[(.*?)\]',s).group(1).count("'")//2
assert motifs*styles==306
assert len(re.findall(r'case \d+:',s))>=34
print('V6.4 source checks PASS (not Android runtime).')
