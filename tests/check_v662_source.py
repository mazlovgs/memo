from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import hashlib
p=Path(__file__).resolve().parents[1]
def r(x):return (p/x).read_text()
m=r('lib/main.dart');u=r('lib/cloud_access_v64.dart');k=r('native/CloudAccessV64.kt');n=r('native/MainActivity.kt');a=r('lib/account_v58.dart');w=r('.github/workflows/build-apk.yml')
assert PACKAGE_VERSION in r('pubspec.yaml')
assert 'AccountPicker.newChooseAccountIntent' in k and 'setAccount(Account(email,"com.google"))' in k and 'fullRead:Boolean=true' in k
assert 'Scope(googleReadScope)' in k and "'fullRead':true" in u
assert 'withAccount(provider,accountId)' in n and 'AccountVaultV58(activity,"cloud_v662_' in k
assert '"accounts"->' not in n or 'cloudV64.accounts(provider)' in n
assert 'saveIdentity(p,t,info)' in k and 'providerId' in k
assert 'if(_commerce.cloudAccessV602)for(final a' in m and "a['connected']==true" in m
assert "Hesap ekle" in m and "assets/cloud_v598/$asset.png" in m
assert '_GoldCrownV662' in a and 'dark:true' in a and 'if(premium)' in a
assert "call('thumbnail',{'id':e['id']" in u and "call('thumbnail',{...e})" not in u
assert 'get_thumbnail_v2' in k and 'thumbnails/0/small/content' in k and 'pdfFirst' in k
assert 'widget.onView(path,name)' in u and "if(action=='archive')" in u and 'Tospik arşivine indirilsin mi?' not in u
assert 'nextPageToken' in k and '@odata.nextLink' in k and 'list_folder/continue' in k and 'nextCursor' in u
assert 'withAccount' in k and 'createFolder' in k and 'mutate' in k and 'favorite' in k
assert 'bottomNavigationBar:widget.selectMime!=null?(widget.selectMultipleV668' in u and 'breadcrumb(' in u
assert 'includeConversions:true' in m and 'initial:fromFiles.map' in m
assert 'tests/check_v662_source.py' in w
print('V6.6.2 PASS: account/permission, preview, paging, mutation, connected-card and direct-tool source contracts; not runtime.')
