from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
read=lambda path: Path(path).read_text(encoding='utf-8')
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
main=read('lib/main.dart'); native=read('native/MainActivity.kt'); runtime=read('native/OperationProgressV64.kt'); retry=read('native/OcrRetryV678.kt')
assert DISPLAY_VERSION in main
assert 'SizedBox(width:double.infinity,child:FilledButton.icon(style:qrPrimaryStyleV699()' in main
assert 'FilledButton.icon(style:qrPrimaryStyleV699()' in read('lib/scanner_v693.dart')
assert 'minimumSize:const Size(0,52)' in read('lib/scanner_v693.dart')
assert 'engineMetricsV699' in native and 'EngineRuntimeV699.snapshot()' in native
assert 'pending.firstOrNull{it.id==id}' in runtime and 'cancelRequested' in runtime
assert 'tryBeginMlKit(bytes,heap)' in retry and 'if(task.isComplete)release()else task.addOnCompleteListener' in retry
assert 'EngineRuntimeV699.begin("office_session"' in read('native/OfficeOcrV679.kt')
assert 'EngineRuntimeV699.begin("tesseract_isolated"' in read('native/OfficeOcrProcessV694.kt')
assert 'synced.getFD().sync()' in read('native/OfficeEditorV679.java')
assert 'FormFieldsV698.java' in read('scripts/test_engines_v682.sh')
assert 'test_runtime_v699.sh' in read('.github/workflows/build-apk.yml')
print('V699 integration source checks PASS (not Android runtime validation)')
