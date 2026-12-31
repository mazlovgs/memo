from pathlib import Path
import struct
r=Path(__file__).resolve().parents[1]
def read(p):return (r/p).read_text()
m=read('lib/main.dart');w=read('.github/workflows/build-apk.yml');s=read('lib/logo_studio_v599.dart');a=read('lib/logo_art_v602.dart');n=read('native/OpenCvScanV603.java')
assert 'late bool _autoScan = false;' in m
assert "label:_UiText(_objectModeV602?" not in m
assert 'OpenCvScanV603.analyzeOriented' in read('native/MainActivity.kt')
assert 'OpenCVLoader.initLocal()' in n and 'Imgproc.Canny' in n and 'Imgproc.findContours' in n
assert 'PageOutlineV476.analyzeLiveOriented' in n and 'ScanRankV603.choose' in n
assert w.count('org.opencv:opencv:4.12.0')==2
assert 'ScanRankV603Test' in w
assert 'LayoutBuilder(builder:(context,limits)=>Column' in s and 'Expanded(child:SingleChildScrollView' in s
assert 'styles.length' in a and '_collectionStyle*_LogoPresetsV602.motifCount+index' in s
assert '_LogoBackgroundV603.palettes' in s and 'studioBg' in s
png=(r/'native/tospik_launcher_v63.png').read_bytes()
assert struct.unpack('>II',png[16:24])==(512,512) and png[25]==6
print('V6.3 source checks PASS (not Android runtime).')
