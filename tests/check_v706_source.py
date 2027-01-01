from pathlib import Path
import sys,tempfile
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from archive_docs_v706 import plan
from release_version import DISPLAY_VERSION,PACKAGE_VERSION
r=lambda p:Path(p).read_text()
assert DISPLAY_VERSION=='V7.0.6' and PACKAGE_VERSION=='1.4.90+93'
assert 'version: '+PACKAGE_VERSION in r('pubspec.yaml')
for token in ['cancelCountV706','countExecutorV706','shapeV706','countJob?.check()']:assert token in r('native/MainActivity.kt')
for token in ['_cancelFindV706','requestIdV706','Duration(seconds:15)','_shapeV706']:assert token in r('lib/count_studio_v705.dart')
assert 'redaction_page' in r('native/ProfessionalV65.kt') and 'fontNames.iterator()' in r('native/ProfessionalV65.kt')
assert 'V706CountShapeTest' in r('.github/workflows/build-apk.yml')
with tempfile.TemporaryDirectory() as d:
 p=Path(d);(p/'V6.0-OLD.md').write_text('history');(p/'V6.1-KEEP.md').write_text('history');(p/'README.md').write_text('V6.1-KEEP.md');(p/'V7.0.5-DEVIR.txt').write_text('current');(p/'pubspec.yaml').write_text('source')
 assert [x.name for x in plan(p)]==['V6.0-OLD.md']
print('V706 source and archive plan checks PASS (not Android execution)')
