from pathlib import Path
from release_version import DISPLAY_VERSION,PACKAGE_VERSION
r=lambda p:Path(p).read_text()
s=r('native/PdfToolsV42.kt');w=r('.github/workflows/build-apk.yml')
assert DISPLAY_VERSION in r('lib/main.dart') and PACKAGE_VERSION in r('pubspec.yaml')
assert 'CompressionPolicyV702.knownSrgb' in s and 'CompressionPolicyV702.photo' in s
assert 'replacement.setColorSpace(image.colorSpace)' in s
assert 'losslessImageV702' in s and 'createRawOutputStream' in s
assert 'exactDuplicateV702' in s and 'CompressionPolicyV702.sameBytes' in s
assert 'if (target.length() >= originalBytes)' in s and 'source.copyTo(target, overwrite = true)' in s
assert 'if(level=="lossless")null' in s and 'OperationProgressV64.check()' in s
assert 'V702CompressionTest' in w and 'tests/check_v702_source.py' in w
print('V702 compression integration source PASS (not Android execution)')
