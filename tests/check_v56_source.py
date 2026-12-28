from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text(); c=(r/'lib/workspace_v48.dart').read_text()
n=(r/'native/MainActivity.kt').read_text(); d=(r/'native/DeviceFilesV55.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text(); t=(r/'lib/ui_strings_v472.dart').read_text()
assert 'cachedDeviceV56' in m and 'recentDeviceV56' in m and 'recentExecutorV56' in n and 'previewExecutorV56' in n
assert 'startActivityForResult(Intent(android.provider.Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION' in n
assert 'if(!granted())' in d and 'device_metadata_v56' in d
home=m[m.index('Widget _buildHomeTab()'):m.index('Widget _buildScannerTab()')]
assert 'LinearProgressIndicator' not in home and 'connectFolderV54' not in home and 'template' not in home.lower()
assert 'erasePolylineV56' in c and 'eraseRectV56' in c and '_eraseCheckpointV56' in c
assert c.count('_clearV55(all:true)')==1 and '_clearV55(all:false)' not in c
assert all('"'+label+'"' in t for label in ('Şekiller','Daire','Çizgi'))
assert 'tospik_launcher_v56.png' in w and (r/'native/tospik_launcher_v56.png').read_bytes()[:8]==b'\x89PNG\r\n\x1a\n'
assert len(re.findall(r'^\s*ToolSpec\(id:',m,re.M))==43
assert 'v56_ink_test.dart' in w and int(re.search(r'version: 1\.4\.\d+\+(\d+)',(r/'pubspec.yaml').read_text()).group(1))>=28
print('V5.6 source checks PASS: direct permission, background discovery, slim home, clipped ink, reset, launcher, translations and 31 functions. Not device execution.')
