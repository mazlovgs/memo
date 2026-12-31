from release_version import PACKAGE_VERSION, DISPLAY_VERSION
"""Release source-contract checks. Does not replace Flutter/Android execution."""
from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart'); c=read('lib/cloud_access_v64.dart'); p=read('lib/professional_v65.dart'); l=read('lib/locale.dart') if (r/'lib/locale.dart').exists() else read('lib/ui_strings_v472.dart'); n=read('native/MainActivity.kt'); logo=read('lib/logo_studio_v599.dart')
assert PACKAGE_VERSION in read('pubspec.yaml')
assert len(set(re.findall(r"ToolSpec\(id: (['\"])(.*?)\1,",m)))==42
assert "favoriteDocsV665" not in m and 'itemCount:favorites.length' in m
assert "favorite-tools-heart-v667" in m and "favoriteDefaultsAppliedV667" in m
assert 'favorites.isEmpty?tools.take' not in m
assert '_pickToolSourcesV665' in m and "_devicePickV670('image/*',pdf||multiple,'gallery')" in m and "startLocation:source=='device'?'default':source" in m
assert '"android.provider.action.PICK_IMAGES"' in n
assert 'selectMime:mime' in m and 'compatibleV665' in c
assert 'pendingMutationV665=mutation' in c and "mutation['account']==accountId" in c and "mutation['site']==site" in c and "mutation['folder']==folder" in c
assert 'grantWrite()' not in c and 'pendingMutationV665=null' in c
assert "value: progress>0?progress:null," in m and "processing-percent-v64" in m and "'100%'" in m
assert 'strict:strictIndex||showProcessing' in m
assert 'Aynı aracı tekrar kullan' in m and 'Araçlara dön' in m
assert "await _captureScanSession(const [],profile:profile);" in m[m.index('Future<void> _professionalScanV65'):m.index('Future<ScanPageDraft?> _editScanPath')]
assert "Tarayıcıyı aç" not in m[m.index('Future<void> _professionalScanV65'):m.index('Future<ScanPageDraft?> _editScanPath')]
assert 'compressionOptionsV665' in p and "compressionPreset=='manual'" in p
assert 'editFormV665' in p and 'filledPath=edited' in p and "'operation':'edit'" in p
assert '_panelV665' in logo and 'logo-panel-v665-' in logo
assert 'numericCells' in read('native/ExtraTools.kt') and 'safeNumericCell' in read('native/OfficeDocuments.java')
for key in ['Dosya kaynağı','Aynı aracı tekrar kullan','Favori araçlar','Sıkıştırma düzeyi','Metin ve imza']:
    assert '"'+key+'"' in l,key
for asset in ['drive','dropbox','onedrive','sharepoint']:
    assert (r/f'assets/cloud_v598/{asset}.png').is_file()
print('V6.6.5 source contracts PASS: favorites, genuine source picker, contextual Drive action, progress, form draft, logo panels, numeric XLSX.')
