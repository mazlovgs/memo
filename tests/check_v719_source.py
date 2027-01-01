from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
m=Path('lib/main.dart').read_text(); c=Path('lib/workspace_v48.dart').read_text(); w=Path('.github/workflows/build-apk.yml').read_text()
assert f'TospikPDF {DISPLAY_VERSION}' in m and f'version: {PACKAGE_VERSION}' in Path('pubspec.yaml').read_text()
assert 'Future<void> openItem(ProcessedItem item) => _viewItem(item)' in m
assert "case 'office': await _editOfficeV679(item)" in m and "case 'external': _openExternalItemV719(item)" in m
assert 'final stored=kind(path)' in m and 'fileOpenRouteV719(item)' in m
assert 'officeArchiveNameV719(paths[i]' in m and 'retryLoadV719' in Path('lib/office_editor_v679.dart').read_text()
assert 'officeEditorV692(item,()=>_openExternalItemV719(item)' in m and 'onExternal:()=>_openExternalItemV719(draft)' in m
assert "count:_count, initialPage:_page" in c and 'editedPages.contains(page)' in c and "'previewPage':page" in c
assert 'maxPages=3,this.maxBytes=8*1024*1024' in c and '_pending.length>=4' in c and 'target+1,target-1' in c
assert '.whenComplete((){_pending.remove(page);})' in c and '_cache.close();_zoom.dispose()' in c
assert 'check_v719_source.py' in w and Path('tests/flutter/v719_open_cache_test.dart').exists()
print('V719 source PASS (static only)')
