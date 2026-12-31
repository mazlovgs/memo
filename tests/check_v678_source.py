from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
r=Path(__file__).resolve().parents[1]
def read(n):return (r/n).read_text()
m=read('lib/main.dart');n=read('native/MainActivity.kt');s=read('lib/studio_v57.dart');w=read('.github/workflows/build-apk.yml')
assert w.count('com.google.zxing:core:3.5.4')==2
assert 'primary.ifEmpty{BarcodeFallbackV678.frame' in n and 'primary.ifEmpty{BarcodeFallbackV678.bitmap' in n
assert 'BarcodeScanning.getClient()' in n
assert 'if(primary.text.isNotBlank())return primary' in read('native/OcrRetryV678.kt')
assert 'OcrRetryV678.read' in read('native/PdfToolsV45.kt') and 'OcrRetryV678.read' in read('native/ExtraTools.kt')
assert 'FormGridV679.compact(TableGridV674.detectForm677' in read('native/PdfLayoutV669.kt') and '?:FormGridV679.compact(TableGridV674.detectForm678' in read('native/PdfLayoutV669.kt')
review=m.split('Widget _pageReview() {',1)[1].split('bool _confirmingClose',1)[0]
assert '_readCodes674(page)' not in review and '_scanTextV675(page)' not in review
assert "widget.initialActionV677=='Metin OCR'" in m and 'setLiveCodeModeV677' in m
assert 'template-text-back-v678' in s and 'updateTextV678' in s and 'canPop:widget.initial==null' in s
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
assert '--split-per-abi' not in w
print('V678 integration and package preservation PASS')
