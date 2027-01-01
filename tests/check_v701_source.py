from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
m=r('lib/main.dart');n=r('native/MainActivity.kt');s=r('lib/signature_placement_v701.dart');o=r('lib/office_editor_v679.dart')
assert DISPLAY_VERSION in m and PACKAGE_VERSION in r('pubspec.yaml')
assert 'onScaleUpdate' in s and 'onTapUp' in s and 'onPanUpdate' in s
assert 'signatureAngleV701' in m and n.count('signatureAngleV701')==2
assert 'SignatureGeometryV701.pose' in r('native/ScanStudioV675.kt')
assert '_revealCellV701' in o and 'transformationController:_sheetTransformV701' in o
assert 'CompressionPolicyV702.photo' in r('native/PdfToolsV42.kt') and 'ImageMask' in r('native/PdfToolsV42.kt')
print('V701 source integration PASS (not Android execution)')
