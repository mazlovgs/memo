from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
root=Path(__file__).resolve().parents[1]
def read(n):return (root/n).read_text()
m=read('lib/main.dart'); c=read('lib/workspace_v48.dart'); s=read('lib/studio_v57.dart')
assert m.index('initialPick=await _pickToolSourcesV665')<m.index('_toolSession = true;',m.index('initialPick=await _pickToolSourcesV665'))
assert "if(_toolInputs.isNotEmpty && id!='PDF Birleştir')" in m
assert "templateV671:args" in m and 'initial:{...item.templateV671!' in m
assert '_activeRegionV671' in c and "signatureV671" in c and 'opacityV671' in c
assert 'AndroidKeyStore' in read('native/SignatureVaultV671.kt') and 'AES/GCM/NoPadding' in read('native/SignatureVaultV671.kt')
assert "bottomRatio" in read('native/ProfessionalV65.kt') and "idGlareV671" in read('lib/release_v670.dart')
assert PACKAGE_VERSION in read('pubspec.yaml')
print('V6.7.1 source integration PASS (not device execution)')
