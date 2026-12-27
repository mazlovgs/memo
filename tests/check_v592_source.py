from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
a=(r/'lib/account_v58.dart').read_text()
m=(r/'lib/main.dart').read_text()
n=(r/'native/MainActivity.kt').read_text()
s=(r/'lib/showcase_v592.dart').read_text()
c=(r/'lib/commerce_v51.dart').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
name=a.split('Future<void> changeName(',1)[1].split('Future<void> delete()',1)[0]
assert 'name=r[' in name and '_changed()' in name and 'await persist()' in name
assert 'await _accept' not in name
assert 'X-Firebase-Locale' in a and 'didChangeAppLifecycleState' in a
assert 'INVALID_LOGIN_CREDENTIALS' in a and 'verificationRecentlySent' in a
assert 'shutterAfterLock' in n and '_movedRetries >= 4' in m
assert 'LaunchRevealV592' in m and 'CompactShowcaseV593' in m and 'DocumentSceneV592' in c
assert 'disableAnimationsOf' in s and 'TweenAnimationBuilder<double>' in s
assert 'builtin_v594' in n and 'assets/tospik_brand_v592.png' in (r/'pubspec.yaml').read_text()
assert 'tests/check_v592_source.py' in w
assert int(re.search(r'version: 1\.4\.\d+\+(\d+)',(r/'pubspec.yaml').read_text()).group(1))>=32
for lang in ('tr','en','de'):
    for kind in ('guide','quick'):
        assert (r/f'native/tospik_v54/{kind}_{lang}.pdf').read_bytes().startswith(b'%PDF')
print('V5.9.2 source contracts PASS: immediate name update, localized mail, bounded shutter retries, original animated tour and versioned guides. Not Android runtime.')
