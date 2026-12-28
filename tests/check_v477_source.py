from pathlib import Path
r=Path(__file__).resolve().parents[1]
n=(r/'native/MainActivity.kt').read_text()
j=(r/'native/PageOutlineV476.java').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
import re
version=re.search(r'version: 1\.4\.(\d+)\+(\d+)', (r/'pubspec.yaml').read_text())
assert version and int(version[1])>=14 and int(version[2])>=17
for symbol in ('UniformPageV477.candidate','EdgeRefineV477.refine'):
    assert symbol in j, symbol
for filename in ('UniformPageV477.java','EdgeRefineV477.java','PageOutlineV477Test.java'):
    assert filename in w,filename
assert 'java -cp /tmp/tospik-detector-test PageOutlineV477Test' in w
assert 'OpenCvScanV603.analyzeOriented(luma, blue, red' in n
assert 'OpenCvScanV603.analyzeOriented(image.luma,image.blue,image.red' in n
assert 'decodeOrientedBitmap(path, 512)' in n
assert '288.0/maxOf(w,h)' in n
assert 'if (verified) raw.map' in n
assert '!shutterState.fresh' in n
print('V4.7.7 source-contract checks PASS (not Android runtime).')
