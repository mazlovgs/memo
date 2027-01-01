from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
d=r('lib/count_studio_v705.dart');n=r('native/MainActivity.kt');b=r('native/CountStudioV705.kt');c=r('native/ContourCountV711.kt');w=r('.github/workflows/build-apk.yml')
for token in ['_regionV711','_beforeRegionV711','_contourV711=false',"'regionV711':region",'Geometrik sayım (deneysel)']:assert token in d
for token in ['contourV711','regionV711','countJob?.check()']:assert token in n
assert 'ContourCountV711.count(bitmap,s,regionV711)' in b and 'ObjectCounterV705.count' in b
for token in ['Imgproc.findContours','Imgproc.Canny','Imgproc.adaptiveThreshold','Imgproc.convexHull','isInterrupted','7_000_000_000L','12000','500','finally']:assert token in c
assert 'native/ContourCountV711.kt' in w and 'python3 tests/check_v711_source.py' in w
assert 'version: '+PACKAGE_VERSION in r('pubspec.yaml') and f'TospikPDF {DISPLAY_VERSION}' in r('lib/main.dart')
print('V711 source wiring PASS (not Android execution)')
