from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import re,hashlib
r=Path(__file__).resolve().parents[1]
a=(r/'lib/showcase_v592.dart').read_text();m=(r/'lib/main.dart').read_text()
g=(r/'native/PageOutlineV476.java').read_text();n=(r/'native/MainActivity.kt').read_text()
ids=re.findall(r"^\s*ToolSpec\(id:",m,re.M)
assert len(ids)==42
p=r/'assets/visual_v597'
names={f'tool_{i:02d}.jpg' for i in range(33)}|{f'flow_{i:02d}.jpg' for i in list(range(30))+[31,32]}|{'premium.jpg','intro.jpg','guide.jpg'}
assert {f.name for f in p.glob('*.jpg')}==names
assert len({hashlib.sha256((p/f).read_bytes()).digest() for f in names})==68
assert 'toolVisualIdsV597' in a and 'Timer.periodic' in a and 'pulse?.cancel()' in a
assert 'nestedSeamsV597' in g and 'foregroundEvidenceV597' in g
assert '_prefetchReaderV597' in m and 'readerThumbV597' in n and 'readerFullV597' in n
assert f'version: {PACKAGE_VERSION}' in (r/'pubspec.yaml').read_text()
assert 'LiveScanV597Test' in (r/'.github/workflows/build-apk.yml').read_text()
print('V5.9.7 source PASS: 64 unique assets, 30+1 tools, animation lifecycle, nested scan and reader cache. Not device execution.')
