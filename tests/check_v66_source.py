from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
p=Path(__file__).resolve().parents[1]
def r(x): return (p/x).read_text()
m=r('lib/main.dart'); pro=r('lib/professional_v65.dart'); c=r('lib/professional_v66.dart')
n=r('native/MainActivity.kt'); cloud=r('native/CloudAccessV64.kt'); w=r('.github/workflows/build-apk.yml')
assert PACKAGE_VERSION in r('pubspec.yaml')
assert '_runProJobV66' in m and 'strictIndex:true' in m
assert '_PremiumCrownV66' in m and 'currentTab <= 3' in m
assert '_ProJobV66' in pro and 'convertV66' in m and '"convertV66"' in n
assert 'Diğer Çeviriler' in m and "kind=='image'" in c
assert 'drive.readonly' in cloud and 'full_read' in cloud and 'providerErrors' in cloud
assert 'cancelProgressV66' in m and 'cancelProgressV66' in n
assert 'ConversionRulesV66Test' in w and 'androidsvg-aar:1.4' in w
assert len(list((p/'assets/pro_v66').glob('*.jpg')))==12
print('V6.6 PASS: source wiring, asset set, progress/cancel and cloud scope contracts; not runtime.')
