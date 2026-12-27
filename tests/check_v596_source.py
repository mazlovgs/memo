from pathlib import Path
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text()
a=(r/'lib/showcase_v592.dart').read_text()
n=(r/'native/MainActivity.kt').read_text()
g=(r/'native/PageOutlineV476.java').read_text()
h=m.split('Widget _buildHomeTab()',1)[1].split('Widget _buildScannerTab()',1)[0]
assert 'Belge tara' not in h and 'Dosya ekle' not in h
assert 'expanded:true' in h and 'borderless:true' in h
assert '_smoothLiveQuadV596' in m and 'foregroundCandidate' in g and 'chromaBoundary' in g
assert 'guided.verified' in n and 'autoReview = automatic' in n and 'builtin_v596' in n
assert 'height:116' in a and 'height:226' in a and 'EditorialSceneV596' in a
assert 'assets/editorial_v596/' in (r/'pubspec.yaml').read_text()
for name in ['premium','scan','edit','convert','ocr','library']:
    assert (r/'assets/editorial_v596'/f'{name}.jpg').stat().st_size>10000
for lang in ['tr','en','de']:
    for name in ['quick','guide']:
        assert (r/'native/tospik_v54'/f'{name}_{lang}.pdf').read_bytes().startswith(b'%PDF')
assert 'LiveScanV596Test' in (r/'.github/workflows/build-apk.yml').read_text()
print('V5.9.6 source contract PASS: home, editorial images, stacked-page detection, guided crop. Not device execution.')
