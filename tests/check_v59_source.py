from pathlib import Path
import sys
import tempfile
import json
import subprocess
import os
import re

root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'scripts'))
from firebase_config_v59 import load_config

config_path=Path(os.environ['TOSPIK_FIREBASE_CONFIG_PATH'])
config=load_config(config_path)
assert config['TOSPIK_FIREBASE_PROJECT']=='tospikpdf'
assert config['TOSPIK_GOOGLE_WEB_CLIENT_ID'].endswith('.apps.googleusercontent.com')

with tempfile.TemporaryDirectory() as d:
    p=Path(d)/'invalid.json'
    data=json.loads(config_path.read_text())
    data['client'][0]['client_info']['android_client_info']['package_name']='com.other.app'
    p.write_text(json.dumps(data))
    try:
        load_config(p)
    except ValueError:
        pass
    else:
        raise AssertionError('wrong package accepted')

a=(root/'lib/account_v58.dart').read_text()
n=(root/'native/GoogleAccountV59.kt').read_text()
m=(root/'native/MainActivity.kt').read_text()
w=(root/'.github/workflows/build-apk.yml').read_text()
assert 'signInWithIdp' in a and '"providerId":"google.com"' in a and 'await _accept(r)' in a
assert 'if(idToken==null)return false' in a
assert 'googleConfigured?google:!a.serverConfigured' in a
assert 'getCredentialAsync' in n and 'GetSignInWithGoogleOption' in n
assert 'GetCredentialCancellationException' in n and 'result.success(null)' in n
assert 'clearCredentialStateAsync' in n and 'googleClearV59' in a and 'googleClearV59' in m
assert 'googleSignInV59' in m and 'credentials-play-services-auth:1.5.0' in w
assert 'TOSPIK_GOOGLE_WEB_CLIENT_ID' in w and 'apk-signing.txt' in w
assert int(re.search(r'version: 1\.4\.\d+\+(\d+)',(root/'pubspec.yaml').read_text()).group(1))>=30
print('V5.9 PASS: Firebase configuration validation and wrong package rejection; native Google sign-in and cancellation contracts; APK certificate reporting. Not Android runtime.')
