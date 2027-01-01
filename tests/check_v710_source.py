from pathlib import Path
from release_version import DISPLAY_VERSION,PACKAGE_VERSION
s=Path('lib/count_studio_v705.dart').read_text()
assert 'onScaleUpdate:_busy?null:' in s and 'd.pointerCount>1' in s
assert 'clamp(1.0,6.0)' in s and '_centerV710' in s
assert '_imagePointV710' in s and '_scenePointV710' in s and 'Positioned.fromRect' in s
assert '_sample=_beforeGestureV710' in s
assert "'selection':[sample.left,sample.top,sample.right,sample.bottom]" in s
assert "'marks':snapshot.map((p)=>[p.dx,p.dy])" in s
assert f'version: {PACKAGE_VERSION}' in Path('pubspec.yaml').read_text()
assert f'TospikPDF {DISPLAY_VERSION}' in Path('lib/main.dart').read_text()
print('V710 source wiring PASS; not a Flutter gesture test')
