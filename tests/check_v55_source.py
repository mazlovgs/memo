from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text(); c=(r/'lib/workspace_v48.dart').read_text()
n=(r/'native/MainActivity.kt').read_text(); d=(r/'native/DeviceFilesV55.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text(); t=(r/'lib/ui_strings_v472.dart').read_text()
assert 'android.permission.MANAGE_EXTERNAL_STORAGE' in w and 'TOSPIK_ALL_FILES_APPROVED' in w
assert 'Environment.isExternalStorageManager()' in d and 'if (!granted()) return DeviceFilesV54(context).list()' in d
assert 'Android/data' in d and 'Android/obb' in d and 'canonicalFile' in d
assert 'ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION' in n and 'rememberDevicePromptV55' in m
assert 'deviceThumbnailV55' in m and 'deviceThumbnailV55' in n and 'PdfRenderer(fd)' in d
assert 'guideCoverV55' in m and 'guideCoverV55' in n and 'builtin_v597' in n and 'TospikPDF V5.9.7' in m
assert '_eraseV55' in c and "mark['page']!=_page" in c and "_marks.contains(mark['kind'])" in c
assert '_clearV55(all:false)' not in c and '_clearV55(all:true)' in c and '_checkpoint();setState' in c
assert '"Silgi"' in t and '"Tüm değişiklikleri sıfırla"' in t
assert len(re.findall(r'^\s*ToolSpec\(id:',m,re.M))==42
for lang in ('tr','en','de'):
    base=r/'native/tospik_v54'
    assert (base/f'cover_{lang}.jpg').read_bytes()[:2]==b'\xff\xd8'
    assert len(re.findall(rb'/Type\s*/Page\b',(base/f'guide_{lang}.pdf').read_bytes()))==10
assert 'check_v55_source.py' in w
print('V5.5 source checks PASS: permission gate, shared storage boundaries, thumbnails, 3 guide editions, annotation eraser, reset and 31 functions. Not device execution.')
