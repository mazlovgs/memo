from pathlib import Path
r=Path(__file__).resolve().parents[1]
n=(r/'native/MainActivity.kt').read_text()
j=(r/'native/PageOutlineV476.java').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
assert 'OpenCvScanV603.analyzeOriented(luma, blue, red' in n
assert 'if (verified) raw.map' in n
assert 'tracked.fresh' in n and 'else emptyArray<DoubleArray>()' in n
assert 'OpenCvScanV603.analyzeOriented(image.luma,image.blue,image.red' in n
assert 'decodeOrientedBitmap(path, 320)' in n or 'decodeOrientedBitmap(path, 512)' in n
assert 'allowFallback = false, partialGallery' in n
assert 'PageOutlineV476Test' in w
assert 'version: 1.4.' in (r/'pubspec.yaml').read_text()
print("V4.7.6 source-contract checks PASS (not Android runtime).")
