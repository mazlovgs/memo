from pathlib import Path
from release_version import DISPLAY_VERSION,PACKAGE_VERSION
r=lambda p:Path(p).read_text()
c=r('native/OfficeConversionV688.kt'); e=r('native/ExtraTools.kt'); s=r('native/OfficeStyleV704.kt'); w=r('.github/workflows/build-apk.yml')
assert f'TospikPDF {DISPLAY_VERSION}' in r('lib/main.dart') and f'version: {PACKAGE_VERSION}' in r('pubspec.yaml')
assert 'temp,quality,bitmap)' in c and 'if(sourceKind==TospikDocumentV688.Source.OCR)bitmap else null' in c
assert 'OfficeStyleV704.refineGridV716(bitmap,page.grid,words)' in c
assert 'if((form==null||natural!=null)&&native.isEmpty()&&raw.isBlank()&&engine=="auto")OfficeStyleV704.refineGridV716' in e
assert 'if(grid.naturalForm)return naturalMatchesV7195' in r('native/OfficeStyleGridV716.java')
assert 'grid.physicalFormV697' in s and 'break@candidateLoop' in s and 'catch(_:OutOfMemoryError)' in s
assert 'V716StyleGridTest' in w and 'check_v716_source.py' in w and 'native/OfficeStyleGridV716.java' in w
print('V716 source wiring PASS (static only)')
