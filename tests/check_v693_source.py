from pathlib import Path
from release_version import PACKAGE_VERSION, DISPLAY_VERSION
m=Path('lib/main.dart').read_text()
s=Path('lib/scanner_v693.dart').read_text()
n=Path('native/MainActivity.kt').read_text()
assert f'version: {PACKAGE_VERSION}' in Path('pubspec.yaml').read_text()
assert f'TospikPDF {DISPLAY_VERSION}' in m
assert 'scannerCategoriesV693' in m and 'scannerCategoryV693(selected)' in m
assert 'late bool _autoScan = false;' in m and 'bool autoScan = false;' in m
assert 'setLiveCodeModeV677' in m[m.index('Future<void> _initializeV693'):m.index('Future<void> _syncFlashMode')]
assert 'cameraControlsV693' in n and 'setZoomRatio' in n and 'setExposureCompensationIndex' in n
assert 'codeFormatsV693' in n and 'frameDetailsV693' in n and 'codeSensitiveV693' in s
assert 'onGalleryV693' in m and 'duplicateScanPageV693' in m and '_applyFilterToAllV693' in m
assert 'if(!c.sensitive' in m and 'if(!code.sensitive' in s
o=Path('native/OfficeOcrV679.kt').read_text()
worker=Path('native/OfficeOcrProcessV694.kt').read_text()
assert 'closed.set(true)' in worker and 'stopWorker()' in worker and 'dir.deleteRecursively()' in worker
assert 'region_ms=' in worker and 'OcrRegionsV694.select' in o
print('V693 source checks PASS')
