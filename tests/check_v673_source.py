from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
import re
s=Path('lib/studio_v57.dart').read_text()
names=s.split('const _templateNamesV57=',1)[1].split('};',1)[0]
ids=re.findall(r"""['"]([a-z0-9_]+)['"]\s*:\s*\["|['"]([a-z0-9_]+)['"]\s*:\s*\['""",names)
ids=[a or b for a,b in ids]
assert len(ids)==len(set(ids))==100,(len(ids),len(set(ids)))
spec=s.split('const _templateSpecsV673=',1)[1].split('};',1)[0]
assert len(re.findall(r'^\s*"[a-z0-9_]+":\(',spec,re.M))==72
assert '_paragraphLayoutV673' in s and 'wrapWidth' in s and 'boxHeight' in s
assert 'drawParagraphV673' in Path('native/TemplateStudioV57.kt').read_text()
assert 'paragraphV673(doc,page,args,paragraph' in Path('native/PdfToolsV44.kt').read_text()
assert 'boxFieldsV673' in Path('native/MainActivity.kt').read_text()
assert 'checkCandidate' in Path('native/SmartDocumentsV669.kt').read_text()
assert 'receiptWarningsV673' in Path('native/SmartRulesV669.java').read_text()
assert 'archivePreflightV673' in Path('native/PdfToolsV45.kt').read_text()
assert PACKAGE_VERSION in Path('pubspec.yaml').read_text()
print('V6.7.3 source checks PASS (not Android execution)')
