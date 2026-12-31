from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(p):return (r/p).read_text()
m=read('lib/main.dart');w=read('.github/workflows/build-apk.yml')
assert 'shifts[s]=(double)shift/h;' in read('native/BookDewarpV675.java')
assert '_syncDeviceV676(offer:true)' in m and 'deviceRecentV676' in m
assert 'requestDeviceAccessV55' in m and 'connectFolderV54' in m
assert 'TOSPIK_ALL_FILES_APPROVED' in w and 'TOSPIK_RELEASE_BUILD' in w
assert 'width:36,height:36,fit:BoxFit.contain' in read('lib/showcase_v592.dart')
for p in ('main','professional_v65','professional_v66','logo_studio_v599','studio_v57','workspace_v48'):
    assert 'ToolBannerV672(' not in read('lib/'+p+'.dart')
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
print('V676 source integration PASS')
