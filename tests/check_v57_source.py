from pathlib import Path
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text(); c=(r/'lib/workspace_v48.dart').read_text()
s=(r/'lib/studio_v57.dart').read_text(); n=(r/'native/MainActivity.kt').read_text()
p=(r/'native/TemplateStudioV57.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
assert 'TospikPDF' in m and 'TospikPDF' in w
assert 'windowSplashScreenAnimatedIcon' in w and 'tospik_launcher_v57.png' in w
assert (r/'native/tospik_launcher_v57.png').read_bytes()[:8]==b'\x89PNG\r\n\x1a\n'
assert 'compactFileNameV57' in m and 'compactFileNameV57' in c
assert 'TemplateStudioV57' in m and 'templateV57' in m and 'templateV57' in n
assert 'PDDocument.load(target)' in p and 'require(count in 1..50)' in p
assert 'templateCommandsV57' in s and 'commands' in p
assert all("'"+key+"':" in s for key in ['blank','ruled','grid','dots','notebook','meeting','checklist','music','labels','invoice','cv','weekly'])
assert '_pageRailV57' in c and 'pdfReaderSearch' in c and 'Not ekle' in c
assert 'v57_studio_test.dart' in w and 'check_v57_source.py' in w
print('V5.7 source checks PASS: launcher, splash, filenames, vector template studio, page rail, search and notes. Not runtime.')
