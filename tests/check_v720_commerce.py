from pathlib import Path
import sys,struct,tempfile,zipfile,unittest
r=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(r/'scripts'))
from validate_commerce_v720 import validate
from audit_play_bundle_v720 import alignments,audit

class ReleaseChecks(unittest.TestCase):
    def test_test_build_never_live(self):
        self.assertEqual(validate({}),('test',False))
        self.assertEqual(validate({'TOSPIK_ADMOB_LIVE':'true','TOSPIK_BILLING_ENABLED':'true'}),('test',False))
    def test_release_defaults_off(self):
        self.assertEqual(validate({'TOSPIK_RELEASE_BUILD':'true'}),('disabled',False))
    def test_live_validation(self):
        cfg={'TOSPIK_RELEASE_BUILD':'true','TOSPIK_ADMOB_LIVE':'true','TOSPIK_ADMOB_APP_ID':'ca-app-pub-1234567890123456~1234567890','TOSPIK_ADMOB_BANNER_ID':'ca-app-pub-1234567890123456/0987654321'}
        self.assertEqual(validate(cfg),('live',False))
        for wrong in ('','ca-app-pub-9999999999999999/0987654321','ca-app-pub-3940256099942544/6300978111'):
            with self.assertRaises(ValueError):validate(dict(cfg,TOSPIK_ADMOB_BANNER_ID=wrong))
        with self.assertRaises(ValueError):validate(dict(cfg,TOSPIK_ADMOB_APP_ID='ca-app-pub-3940256099942544~3347511713',TOSPIK_ADMOB_BANNER_ID='ca-app-pub-3940256099942544/6300978111'))
    def test_billing_validation(self):
        cfg={'TOSPIK_RELEASE_BUILD':'true','TOSPIK_BILLING_ENABLED':'true'}
        for url in ('','http://example.org','https://user:pass@example.org','https://example.org?a=b'):
            with self.assertRaises(ValueError):validate(dict(cfg,TOSPIK_ACCOUNT_API=url))
        self.assertEqual(validate(dict(cfg,TOSPIK_ACCOUNT_API='https://example.org')),('disabled',True))
    def test_invalid_mode(self):
        with self.assertRaises(ValueError):validate({'TOSPIK_RELEASE_BUILD':'TRUE'})
    def test_elf(self):
        def elf(a):
            h=bytearray(120);h[:6]=b'\x7fELF\x02\x01';struct.pack_into('<Q',h,32,64);struct.pack_into('<HH',h,54,56,1);struct.pack_into('<IIQQQQQQ',h,64,1,5,0,0,0,0,0,a);return h
        self.assertEqual(alignments(elf(16384)),[16384])
        with self.assertRaises(ValueError):alignments(b'bad')
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'app.aab'
            with zipfile.ZipFile(p,'w') as z:z.writestr('base/lib/arm64-v8a/libgood.so',elf(16384))
            self.assertEqual(audit(p),(1,[]))
            with zipfile.ZipFile(p,'a') as z:z.writestr('base/lib/x86_64/libbad.so',elf(4096))
            n,errors=audit(p);self.assertEqual(n,2);self.assertEqual(len(errors),1)
    def test_wiring(self):
        c=(r/'lib/commerce_v51.dart').read_text();m=(r/'lib/main.dart').read_text();w=(r/'.github/workflows/build-apk.yml').read_text()
        for flag in ('TOSPIK_RELEASE_BUILD','TOSPIK_ADMOB_LIVE','TOSPIK_ADMOB_BANNER_ID','TOSPIK_BILLING_ENABLED'):
            self.assertIn(flag,c);self.assertEqual(w.count('--dart-define="'+flag+'='),2)
        self.assertIn('billingEnabledV720&&_accountV58.serverConfigured',m)
        self.assertIn('adUnitId: bannerIdV720',c);self.assertIn('!releaseBuildV720 && value',c)
        self.assertIn('epoch==_entitlementEpoch',c);self.assertIn('owner==purchaseOwner?.call()',c)
        self.assertIn('canRequestAds()',c);self.assertIn('&& !premium && !_preview',c)
        self.assertIn('if (item.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(item).timeout',c)
        self.assertIn('compileSdk = maxOf(flutter.compileSdkVersion, 36)',w)
        self.assertIn('audit_play_bundle_v720.py',w)
        self.assertIn('in_app_purchase_android: 0.5.0',(r/'pubspec.yaml').read_text())

if __name__=='__main__':unittest.main(verbosity=2)
