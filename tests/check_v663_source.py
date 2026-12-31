from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
p=Path(__file__).resolve().parents[1]
def r(x):return (p/x).read_text()
m=r('lib/main.dart');u=r('lib/cloud_access_v64.dart');k=r('native/CloudAccessV64.kt');n=r('native/MainActivity.kt');l=r('lib/legal_v663.dart')
assert PACKAGE_VERSION in r('pubspec.yaml')
assert 'switchAccount()' in u and "accountId=chosen" in u and "connect(add:true)" in u
assert 'index==folders.length-1' in u
assert 'GetSignInWithGoogleOption' in k and 'AccountPicker.newChooseAccountIntent' in k
assert 'requestingWriteDrive' in k and 'Scope(googleWriteScope)' in k and 'full_write' in k
assert "'fullWrite':write" in u and 'call.argument<Boolean>("fullWrite")==true' in n
assert 'pendingMutationV665' in u and 'executeMutationV665' in u and 'Mevcut okuma bağlantısı korundu' in k
assert '_showQuotaV663(context,name' in m and '_showQuotaV663(context,widget.provider' in u and 'used/total' in u and 'known=used>=0&&total>0' in u
assert 'TextFormField(controller:c' in u and 'suffixText:extension' in u and 'sourceName:name' in u
assert 'SceneV597(asset:toolVisualV597(available[i].id)' in m
assert '_LegalPageV663' in m and 'Yayın öncesi taslak' in l and 'Google Play' in l and 'mazlovgs@gmail.com' in l
assert 'native/ReverseFormatsV661.java' in r('.github/workflows/build-apk.yml')
assert 'tests/check_v663_source.py' in r('.github/workflows/build-apk.yml')
print('V6.6.3 PASS: shared account, scope, quota, action and legal source contracts; not runtime.')

assert 'final String kind,title,version,buildNumber;' in l and 'required this.buildNumber' in l
assert 'buildNumber:_installedBuild' in m and 'Widget build(BuildContext context)' in l
assert 'version,build;' not in l and 'required this.build,' not in l
print('V6.6.3 build identifier collision regression: PASS')
