from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
def r(f):return (root/f).read_text()
m=r("lib/main.dart");k=r("native/CloudAccessV64.kt");c=r("lib/cloud_access_v64.dart");l=r("lib/ui_strings_v472.dart");a=r("lib/app_strings.dart")
assert f"version: {PACKAGE_VERSION}" in r("pubspec.yaml")
ids=[v for _,v in re.findall(r"ToolSpec\(id: (['\"])(.*?)\1,",m)]
assert len(ids)==len(set(ids))==42
for i in ids:assert re.search(r"['\"]"+re.escape(i)+r"['\"]\s*:",a),i
for key in ["PDF seç","Profesyonel arka planlar","Diğer Çeviriler","Kitap Tara","DRIVE_WRITE_SCOPE_REQUIRED","DRIVE_ITEM_PERMISSION_DENIED","Sağlayıcı izni eksik veya erişim sınırlandırılmış."]:
 assert '"'+key+'"' in l,key
assert "if(requestingWriteDrive)listOf(Scope(googleWriteScope))" in k
assert "if(requestingWriteDrive&&!scopes.contains(googleWriteScope))" in k
assert "isAppAuthorized" in k and "canRename" in k and "canTrash" in k and "canCopy" in k
assert "DRIVE_ITEM_PERMISSION_DENIED" in k and "DRIVE_WRITE_SCOPE_REQUIRED" in k
assert "profile['fullWrite']!=true&&e['appAuthorized']!=true" in c
assert "Farklı Google hesabı seçildi. Mevcut bağlantı korundu." in k
assert "_searchDocumentsV664" in m and "_toolSearchFocusV664" in m
assert "if(!_commerce.premiumAppearance) CompactShowcaseV593" in m
assert "native/ReverseFormatsV661.java" in r(".github/workflows/build-apk.yml")
print("V6.6.4 PASS: 43 tool IDs, localization, Drive scope/capability safety, header and premium source contracts.")
