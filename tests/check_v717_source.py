from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
m=r('lib/main.dart'); n=r('native/MainActivity.kt'); w=r('.github/workflows/build-apk.yml')
assert f'TospikPDF {DISPLAY_VERSION}' in m and f'version: {PACKAGE_VERSION}' in r('pubspec.yaml')
assert m.split('final List<ToolSpec> tools = const [',1)[1].split('\n  ];',1)[0].count('ToolSpec(id:')==42
assert "'${tools.length+1} araç • Tarayıcı ayrı sekmede':'${visible.length} araç'" in m
assert '${tools.length+1} işlev' not in m
assert 'PreviewQueueV717.create(1,8)' in n and n.count('PreviewQueueV717.create(')==3
assert 'PDF_READER_BUSY' in n and 'previewExecutorV56.shutdown()' in n
assert 'V717PreviewQueueTest' in w and 'check_v717_source.py' in w
print('V717 source checks PASS (static only)')
