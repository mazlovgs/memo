from pathlib import Path
r=Path(__file__).resolve().parents[1]
s=(r/'lib/commerce_v51.dart').read_text()
m=(r/'lib/main.dart').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
p=(r/'pubspec.yaml').read_text()
import re
v = re.search(r'version: 1\.4\.(\d+)\+(\d+)', p)
assert v and int(v.group(1)) >= 19 and int(v.group(2)) >= 22
assert 'google_mobile_ads: 7.0.0' in p and 'in_app_purchase: 3.2.3' in p
assert 'ca-app-pub-3940256099942544/6300978111' in s
assert 'ca-app-pub-3940256099942544~3347511713' in w
assert 'canRequestAds()' in s and 'showPrivacyOptionsForm' in s
assert 'verifyPurchase != null' in s and 'verifyPurchase == null' in s
assert 'enabled: widget.enableCommerce' in m and 'enableCommerce: true' in m
assert m.count('HomeTestBannerV51(')==1
assert 'HomeTestBannerV51(' in m[m.index('Widget _buildHomeTab'):m.index('Widget _buildScannerTab')]
assert 'v51_commerce_test.dart' in w and 'check_v51_source.py' in w
assert 'android.permission.INTERNET' in w
print('V5.1 source checks PASS: test ad IDs, consent gate, no live payments, home only, workflow.')
