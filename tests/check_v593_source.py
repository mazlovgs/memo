from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text();a=(r/'lib/account_v58.dart').read_text()
c=(r/'lib/commerce_v51.dart').read_text();s=(r/'lib/showcase_v592.dart').read_text()
n=(r/'native/MainActivity.kt').read_text();j=(r/'native/PageOutlineV476.java').read_text()
assert 'bool get premiumAppearance => premium || preview;' in c
assert '&& !premium && !_preview' in c
assert m.count('!_commerce.premiumAppearance')>=2 and 'if(!_commerce.premiumAppearance) CompactShowcaseV593' in m
assert 'premium-crown-v593' in a and 'premium:c.premiumAppearance' in a
assert 'PremiumPlansV593' in c and '14,99 €' in c and '1,49 €' in c
assert 'if(!live)' in c and 'Purchases and trials are not active yet.' in c
assert 'privacyOptions' not in c.split('class PremiumPageV51',1)[1]
assert '_signOutV593' in m and '_advancedSettingsV593' in m and 'reader-rail-' in m
assert '_GoldRibbonV593' in s and 'disableAnimationsOf' in s
assert 'OpenCvScanV603.analyzeOriented' in n and 'LivePageGateV593.accepts' in j
assert 'else emptyArray<DoubleArray>()' in n and 'OpenCvScanV603.analyzeOriented(image.luma,image.blue,image.red' in n
assert f'version: {PACKAGE_VERSION}' in (r/'pubspec.yaml').read_text()
print('V5.9.3 source checks PASS: visual preview only, price separation, settings, reader rail and conservative live gate. Not device execution.')
