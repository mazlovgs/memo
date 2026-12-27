from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text(); c=(r/'lib/workspace_v48.dart').read_text()
n=(r/'native/MainActivity.kt').read_text(); d=(r/'native/DeviceFilesV54.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
assert 'listDeviceV54' in m and 'listDeviceV54' in n
assert 'ACTION_OPEN_DOCUMENT_TREE' in n and 'takePersistableUriPermission' in n
assert 'persistedUriPermissions' in d and 'MediaStore.Files' in d
assert 'MANAGE_EXTERNAL_STORAGE' not in d  # V5.4 fallback remains restricted; V5.5 adds an explicit grant
assert 'builtinPdfV54' in m and 'builtinPdfV54' in n and 'shutil.copytree(native_dir / "tospik_v54"' in w
assert 'v54-mark-' in c and "'stroke':_drawStroke" in c and 'LongPressDraggable<int>' in m
assert "GlobalMaterialLocalizations.delegates" in (r/'tests/flutter/v53_canvas_test.dart').read_text()
for lang in ('tr','en','de'):
    for kind in ('guide','notes','checklist'):
        f=r/'native/tospik_v54'/f'{kind}_{lang}.pdf'
        raw=f.read_bytes()
        assert raw.startswith(b'%PDF')
        assert len(re.findall(rb'/Type\s*/Page\b',raw))==(10 if kind=='guide' else 1)
assert 'check_v54_source.py' in w
print('V5.4 source checks PASS: discovery, persistent folder grants, bundled PDF counts, drawing controls, grid drag and locale regression.')
