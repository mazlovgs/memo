from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text();n=(r/'native/MainActivity.kt').read_text();c=(r/'lib/workspace_v48.dart').read_text();p=(r/'native/PdfToolsV44.kt').read_text()
a=(r/'lib/account_v58.dart').read_text();s=(r/'lib/showcase_v592.dart').read_text()
camera=m.split('class _LiveCameraScannerPageState',1)[1].split('class _ScanBatchPage',1)[0]
assert '(automatic && !_autoScan)' in camera and 'await _setScanPaused(true)' in camera and 'finally { await _setScanPaused(false); }' in camera
assert 'onCrop(captured)' in camera and 'widget.pages.last' not in camera and 'qr_code_scanner' not in camera
assert 'scanPausedV598 || !CameraXBridge.autoCaptureEnabled' in n and 'epoch == CameraXBridge.scanEpochV598' in n
assert 'surfaceV598' in (r/'native/LivePageGateV593.java').read_text()
assert 'tries>12' in (r/'native/PageOutlineV476.java').read_text()
assert c.index("'pdfCanvasTextV598'") < c.index("'pdfCanvasOcrV49'")
assert 'nativeTextV598' in p and 'PDFTextStripper' in p and 'moveImagesV598' in p and 'COSFloat(matrix[j])' in p
assert 'fontFactor' in c and 'fontFactor' in p and 'widthAtOne*fs' in p
assert 'MintBackdropV598' in m and 'BrandMedallionV598' in s and 'RaisedIconV598' in m
assert 'adPrivacy:true' in m and '_commerce.privacyOptions()' in m and 'onPressed:onAdPrivacy' in (r/'lib/legal_v663.dart').read_text()
assert '_internalStorageV598' in m and 'assets/cloud_v598/' in (r/'pubspec.yaml').read_text()
assert all((r/'assets/cloud_v598'/f'{name}.png').is_file() for name in ['drive','dropbox','onedrive','sharepoint'])
assert 'FacebookAuthProvider' in (r/'backend_v58/server.mjs').read_text() and 'serverConfigured' in a
assert len(re.findall(r'^\s*ToolSpec\(id:',m,re.M))==42
assert len(list((r/'assets/visual_v597').glob('*.jpg')))==68
assert f'version: {PACKAGE_VERSION}' in (r/'pubspec.yaml').read_text()
print('V5.9.8 source PASS: manual capture gate, crop session, source PDF edits, brand assets, storage and consent. Not device execution.')
