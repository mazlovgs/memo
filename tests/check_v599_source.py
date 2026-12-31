from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import re,zipfile
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text();s=(r/'lib/showcase_v592.dart').read_text();c=(r/'lib/workspace_v48.dart').read_text();p=(r/'native/PdfToolsV44.kt').read_text();n=(r/'native/MainActivity.kt').read_text();l=(r/'lib/logo_studio_v599.dart').read_text()
assert len(re.findall(r'^\s*ToolSpec\(id:',m,re.M))==42
assert "case 'Metin Düzenle': return 'edit'" in m and 'LogoStudioV599(pickImage:' in m
assert 'await _registerOutputs([path],id)' in m and '"saveLogoV599" ->' in n
assert 'picture.toImage(2048,2048)' in l and "['PNG','JPG','PDF','SVG']" in l
assert '1250' in s and 'onEnd:' in s and 'final skip=_done||!widget.enabled' in s
assert 'if(premium)return Padding' in s and 'clipBehavior:Clip.none' in s
assert 'moveTextMatrixV599' in p and 'glyphsV599' in p and 'fallbackFontV599' in c
assert 'removals.sortedDescending()' in p and 'turnsV599' in p and 'onPanEnd:!movable' in c
assert 'CAPTURE_MODE_MAXIMIZE_QUALITY' in n and 'meteredEpochV599' in n
assert 'interiorCoherenceV599' in (r/'native/LivePageGateV593.java').read_text()
assert f'version: {PACKAGE_VERSION}' in (r/'pubspec.yaml').read_text()
assert all((r/'assets/visual_v597'/f'{prefix}_{i}.jpg').is_file() for prefix in ('flow','tool') for i in (31,32))
print('V5.9.9 source PASS (not Android runtime)')
