from pathlib import Path
r=Path(__file__).resolve().parents[1]
n=(r/'native/MainActivity.kt').read_text();m=(r/'lib/main.dart').read_text()
c=(r/'lib/commerce_v51.dart').read_text();s=(r/'lib/showcase_v592.dart').read_text()
assert 'LiveScanRulesV472.stableV594' in n and 'shutterAfterLockV594' in n
assert 'if (automatic) 650L else 1800L' in n
assert 'autoReview = automatic' in n and 'detected.verified && CaptureGeometry.valid(photo)' in n
assert '_movedRetries=0;' in m and 'Belge yeniden aranıyor...' in m
assert 'showModalBottomSheet<void>' in c and 'Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>PremiumPlansV593' not in c
assert 'selected==item.$1' in c and 'Purchases and trials are not active yet.' in c
assert 'c.canPurchase&&chosen!=null' in c and 'c.setPreview(!c.preview)' in c
assert 'height:240' in c and 'metric.extractPath' in s
assert 'builtin_v594' in n
assert 'LiveScanV594Test' in (r/'.github/workflows/build-apk.yml').read_text()
print('V5.9.4 source checks PASS (not Android runtime).')
