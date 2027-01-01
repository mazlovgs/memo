from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
m=Path('lib/main.dart').read_text();n=Path('native/MainActivity.kt').read_text();s=Path('native/ScanStudioV675.kt').read_text();w=Path('.github/workflows/build-apk.yml').read_text()
assert f'TospikPDF {DISPLAY_VERSION}' in m and f'version: {PACKAGE_VERSION}' in Path('pubspec.yaml').read_text()
e=m.split('class _ScanPageEditorScreenState',1)[1].split('class _BottomBarBtn',1)[0]
b=m.split('class _ScanBatchPageState',1)[1].split('class _ScanSaveConfig',1)[0]
assert 'ModalRoute.of(context)?.isCurrent!=true' in e and 'ModalRoute.of(context)?.isCurrent!=true' in b
assert '_finishPageV715(null)' in e and '_finishPageV715(_draft)' in e and 'PopScope<ScanPageDraft>' in e
assert "key:const ValueKey('scan-apply-v715')" in e and "_UiText('KAYDET'" not in e
assert 'Timer(const Duration(seconds:1)' in b and 'scan-undo-delete-v715' in b and b.count('_removePageV715(')==3
assert 'showSnackBar(SnackBar(content:Text(_v670(\'Sayfa silindi\'' not in b
assert "'watermarkText': draft.watermarkText" in m and m.count("'textOverlaysV715': _scanOverlayPayloadV715(draft)")==2
assert n.count('ScanStudioV675.decorationsV715(processed,')==2
assert 'fun decorationsV715' in s and 'c.drawText(mark' in s and 'c.drawText(text' in s
assert '"watermarkText" to null,"textOverlaysV715" to emptyList<Any>()' in n
assert 'check_v715_source.py' in w and 'v715_scan_editor_test.dart' in w
print('V715 source wiring PASS (static only; Flutter/Android execution required)')
