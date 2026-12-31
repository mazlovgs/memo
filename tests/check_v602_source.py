from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import struct
r=Path(__file__).resolve().parents[1]
def read(p):return (r/p).read_text()
m=read('lib/main.dart');w=read('.github/workflows/build-apk.yml');c=read('lib/commerce_v51.dart')
l=read('lib/logo_studio_v599.dart');art=read('lib/logo_art_v602.dart');n=read('native/PageOutlineV476.java')
assert PACKAGE_VERSION in read('pubspec.yaml')
assert '@drawable/tospik_launcher_v63' in w and '<adaptive-icon' not in w
png=(r/'native/tospik_launcher_v63.png').read_bytes()
assert struct.unpack('>II',png[16:24])==(512,512) and png[25]==6
assert "bool.fromEnvironment('TOSPIK_CLOUD_TEST', defaultValue:false)" in c
assert 'premium || (cloudTestBuildV602 && preview)' in c
assert "vars.TOSPIK_RELEASE_BUILD != 'true'" in w
cloud=m.split('Future<void> _openCloudProvider',1)[1].split('Widget _archiveThumb',1)[0]
assert cloud.count('_commerce.cloudAccessV602')>=3
assert 'Premium test erişimi' in read('lib/cloud_access_v64.dart') and 'Gerçek abonelik veya ödeme değildir.' in read('lib/cloud_access_v64.dart')
assert "part 'logo_art_v602.dart'" in m and 'Profesyonel koleksiyon' in l
assert l.count('_LogoPresetsV602.layers(preset)')==2 and l.count('_presetColor(facet,base)')==2
assert all(x in art for x in ('Kraliyet','Mücevher','Tilki','Baykuş','Aslan','Yörünge'))
assert 'DocumentPriorityV602.prioritize' in n and 'LivePageGateV593.accepts' in read('native/DocumentPriorityV602.java')
assert 'objectModeV602' in m and 'objectModeV602' in read('native/MainActivity.kt')
assert 'captured != null && !captured.objectModeV602' in m
print('V6.2 source contracts PASS; real APK/device tests are separate.')
