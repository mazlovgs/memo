from pathlib import Path
import struct
r=Path(__file__).resolve().parents[1]
def read(p):return (r/p).read_text()
m=read('lib/main.dart');n=read('native/MainActivity.kt');s=read('lib/showcase_v592.dart');l=read('lib/logo_studio_v599.dart');p=read('lib/workspace_v48.dart');a=read('lib/account_v58.dart');w=read('.github/workflows/build-apk.yml')
assert '1.4.38+41' in read('pubspec.yaml')
assert 'tospik_launcher_v61' in w and '<adaptive-icon' in w
assert 'windowSplashScreenAnimatedIcon","@android:color/transparent' in w
for filename,sz in [('tospik_launcher_v61.png',512),('tospik_foreground_v61.png',432)]:
    b=(r/'native'/filename).read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',b[16:24])==(sz,sz)
assert 'widget.child,\n      if(!skip)' in s and 'milliseconds:1250' in s
assert 'timeout(const Duration(seconds:25)' in m and 'expired=true' in m
assert 'screenModeV601' in m and 'screenModeV601' in n and 'maxSide:1400' in m
assert 'if (!autoReview && !detected.verified && seedArray.isEmpty())' in n
assert 'fallbackFont=true' in p and "result=='visualNative'" in p and 'güvenli silme değildir' in p
assert '_motifChoice' in l and 'motif==16' in l and 'motif!=17' in l and '_customColor' in l
assert 'Future<bool> facebookLogin' in a and "r['needConfirmation']==true" in a
assert 'TOSPIK_FACEBOOK_APP_SECRET' not in w
print('V6.1 source contracts PASS; actual build/device tests still required.')
