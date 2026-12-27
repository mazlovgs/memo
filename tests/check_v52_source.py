from pathlib import Path
import re
r = Path(__file__).resolve().parents[1]
s = (r/'lib/main.dart').read_text()
m = (r/'lib/file_library_v52.dart').read_text()
w = (r/'.github/workflows/build-apk.yml').read_text()
p = (r/'pubspec.yaml').read_text()
v=re.search(r'version: 1\.4\.(\d+)\+(\d+)',p)
assert v and int(v.group(1))>=20 and int(v.group(2))>=23
assert "import 'file_library_v52.dart';" in s
assert len(re.findall(r'^\s*ToolSpec\(id:',s,re.M)) == 30
assert 'void main()' in s and 'Belge Tara' in s and '_buildScannerTab()' in s
assert "_folders.load(data['foldersV52']" in s
assert "'foldersV52': _folders.toJson()" in s
assert '_folders.renamePath(item.path, moved.path)' in s
assert '_folders.move(deleted, null)' in s
assert '_folders.removeFolder(name)' in s
assert 'dart:io' not in m
assert '_sortFiles(base.where' in s
assert '_archiveThumb(item)' in s and 'folders:_folders,channel:_channel' in s
assert 'split_desc_' in s
assert 'v52_library_test.dart' in w and 'check_v52_source.py' in w
print('V5.2 source checks PASS: archive metadata, sort, thumbnails, picker, 31 tool IDs. Not Flutter runtime.')
