from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
d=r('lib/count_studio_v705.dart');n=r('native/MainActivity.kt');b=r('native/CountStudioV705.kt');c=r('native/ContourCountV711.kt');g=r('native/CountQuadV712.kt');w=r('.github/workflows/build-apk.yml')
for token in ['_automaticV712=true','_handleV712','_beforeSampleQuadV712','_beforeRegionQuadV712','countValidQuadV712','countContainsV712','_setQuadV712','_clearSelectionV712','DragStartBehavior.down','Otomatik say','Gelişmiş ayarlar',"'regionQuadV712':regionQuad", "'sampleQuadV712':sampleQuad"]: assert token in d,token
for token in ['regionQuadV712','sampleQuadV712','automaticV712']: assert token in n and token in b
assert 'CountQuadV712.contains(regionQuad,x/w,y/h)' in c and 'CountQuadV712.dimensions' in c
assert 'r.matches.filter{CountQuadV712.contains' in b and 'ObjectCounterV705.count' in b
assert 'countValidQuadV712' in r('tests/flutter/v712_count_quad_test.dart')
assert 'tests/check_v712_source.py' in w and 'tests/V712CountQuadTest.kt' in w
assert 'version: '+PACKAGE_VERSION in r('pubspec.yaml') and f'TospikPDF {DISPLAY_VERSION}' in r('lib/main.dart')
assert Path('docs/archive/V7.1.2/ROADMAP.md').is_file()
print('V712 polygon/native routing/archive wiring PASS (not Android execution)')
