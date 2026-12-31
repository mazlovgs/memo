from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(p):return (r/p).read_text()
m=read('lib/main.dart');ui=read('lib/professional_v65.dart');n=read('native/MainActivity.kt');e=read('native/ProfessionalV65.kt');w=read('.github/workflows/build-apk.yml')
assert "part 'professional_v65.dart';" in m
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
for action in ['fields','fill','text','target','redact','images','compare','note','receipt','receiptHints','bookmark']:
    assert '"'+action+'"->' in n and "'"+action+"'" in ui,action
assert 'LosslessFactory.createFromImage(output,bitmap)' in e and 'PDDocument(MemoryUsageSetting' in e
assert 'ProRulesV65.maskPixels' in e and 'PDFTextStripper().getText(it).isBlank()' in e
assert 'ttsSpeakV65' in n and 'isNetworkConnectionRequired' in n and 'TTS_SERVICE' in w
assert 'splitBookV65' in n and 'splitBookV65' in read('lib/release_v670.dart') and '_splitBookPagesV670' in m
assert 'professional_v65.dart' in w and 'ProRulesV65Test' in w
assert 'v65_max' in read('native/PdfToolsV42.kt')
print('V6.5 source checks PASS (not Android runtime).')
