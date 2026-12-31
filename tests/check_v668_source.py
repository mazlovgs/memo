from release_version import PACKAGE_VERSION, DISPLAY_VERSION
"""Integration contracts for the new workbench; not a Flutter/runtime substitute."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart');w=read('lib/workbench_v668.dart');p=read('lib/professional_v65.dart');c=read('lib/cloud_access_v64.dart');n=read('native/MainActivity.kt');e=read('lib/workspace_v48.dart')
assert 'part \'workbench_v668.dart\';' in m
assert 'Expanded(child:Container' in w and 'scrollDirection:Axis.horizontal' in w
assert 'widget.panels[index].child' in w and 'initialIndex:' in m
assert '_SizeAnalysisV668(before:' in m and 'size/maxSize' in w
assert '_batchConvertV668' in m and "resetProgressV64" in m
assert 'selectMultipleV668' in c and 'selectedV668.values.toList()' in c
assert 'manualReceipt.contains(e.key)' in p and "receiptHints(enhanced:true)" in p
assert 'ProRulesV65.receiptRows' in n and 'receiptMode=true' in n
assert 'final drawing=(redact&&!maskZoom||form&&manualFormV672)&&!busy' in p and 'onPointerMove:' in p and 'onTapUp:redact' not in p
assert 'textOnlyV668' in e and 'textOnlyV668:selectedTool==' in m
assert 'comparisonPreview()' in p
assert "'daily':" in read('lib/studio_v57.dart') and "'letter':" in read('lib/studio_v57.dart')
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
print('V6.6.8 source integration PASS (not runtime).')
