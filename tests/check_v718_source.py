from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
m=Path('lib/main.dart').read_text(); c=Path('lib/workspace_v48.dart').read_text()
assert f'TospikPDF {DISPLAY_VERSION}' in m and f'version: {PACKAGE_VERSION}' in Path('pubspec.yaml').read_text()
assert m.split('final List<ToolSpec> tools = const [',1)[1].split('\n  ];',1)[0].count('ToolSpec(id:')==42
assert "_ui('${visible.length} araç')" in m and 'tools.length+1' not in m
assert 'return PdfSwipePageV718(' in m and 'onStep: (delta)=>_go(_index+delta)' in m
assert 'count:_count, initialPage:_page' in c and "'previewPage':page" in c
assert '_pointers.length==1' in c and '&&_fit' in c and 'delta.dx.abs()>delta.dy.abs()*1.5' in c
assert 'if(_loading||index<0||index>=widget.count)return' in c
assert Path('tests/flutter/v718_pdf_preview_test.dart').exists()
print('V718 source PASS (static only)')
