from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
n=(r/'native/MainActivity.kt').read_text();m=(r/'lib/main.dart').read_text()
a=(r/'lib/showcase_v592.dart').read_text();g=(r/'native/PageOutlineV476.java').read_text()
assert 'waitFocusV600()' in n and 'val deadline=SystemClock.elapsedRealtime()+480L' in n
assert 'trackLiveOriented' in n and '% 3 != 0' in n and 'LivePageGateV593.accepts(y,cb,cr,w,h,fitted)' in g
assert "else if(_homeHistory!='downloads'&&recent.isNotEmpty)" in m
assert 'borderless:true' in m and 'if(!toolsMenu&&(kind==' in m
assert "key:ValueKey('$kind-$lang-v597')" in m and 'builtin_v597' in n
assert '_scroll?.removeListener(_onScroll)' in a and '_motion.forward(from:0)' in a and '_reversed=true' in a
assert f'version: {PACKAGE_VERSION}' in (r/'pubspec.yaml').read_text()
assert 'LiveScanV595Test' in (r/'.github/workflows/build-apk.yml').read_text()
print('V5.9.5 source contract PASS: verified tracking, one downloads row, separate guide reader, replay motion. Not device execution.')
