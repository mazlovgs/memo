from release_version import PACKAGE_VERSION, DISPLAY_VERSION
"""Static packaging/integration checks, not Android or Flutter execution."""
from pathlib import Path
p=Path(__file__).resolve().parents[1]
def r(f):return (p/f).read_text()
assert f'version: {PACKAGE_VERSION}' in r('pubspec.yaml')
fonts=list((p/'assets/fonts_v669').iterdir())
assert len(fonts)==20
for font in fonts:
    assert (font/'LICENSE.txt').is_file()
    for style in ('Regular','Bold','Italic','BoldItalic'):
        f=font/(style+'.ttf')
        assert f.is_file() and f.stat().st_size>10000
        assert 'assets/fonts_v669/'+font.name+'/'+style+'.ttf' in r('pubspec.yaml')
assert 'smart_v669.dart' in r('lib/main.dart') and 'smartV669' in r('native/MainActivity.kt')
assert 'vaultV669' in r('native/MainActivity.kt') and 'setUserAuthenticationRequired(true)' in r('native/SecureVaultV669.kt')
assert 'AtomicFile' in r('native/SmartDocumentsV669.kt')
assert 'Düzenlemek için metne dokun.' in r('tests/flutter/v598_canvas_test.dart')
assert 'expect(nativeCalls,1);expect(ocrCalls,0)' in r('tests/flutter/v598_canvas_test.dart')
print('V6.6.9 source and asset contracts PASS.')
