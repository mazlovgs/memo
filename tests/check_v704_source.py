from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
m=r('lib/main.dart');n=r('native/MainActivity.kt');s=r('native/ScanStudioV675.kt');o=r('native/OfficeOcrV679.kt');w=r('.github/workflows/build-apk.yml');worker=r('native/OfficeOcrProcessV694.kt');c=r('native/OfficeConversionV688.kt');runtime=r('native/OperationProgressV64.kt')
assert f'TospikPDF {DISPLAY_VERSION}' in m and f'version: {PACKAGE_VERSION}' in r('pubspec.yaml')
assert '_draft.sharpenV675=v;_originalV666=false;' in m
assert m.count("'sharpenV675':draft.sharpenV675")==2 and n.count('ScanStudioV675.sharpen(processed)')==2
assert 'if(sharpenDetail)ScanStudioV675.sharpen(out,preTone=true)' in n
assert 'perspective, call.argument<Boolean>("sharpenV675")==true)' in n and 'perspective, p["sharpenV675"]==true)' in n
assert 'DocumentEnhancement.detailRowV704' in s and 'OpenCVLoader' not in s[s.index('fun sharpen('):s.index('/** Visual signature')]
assert 'primary.isNotEmpty()&&!regionalTrial' in o and 'if(primary.isEmpty())rescueRegionsV704(bitmap)' in o
assert 'OcrColumnPlanV704.plan' in o and 'OcrFusionV679.columnLayoutV704' in o and 'hasFaintRules' in r('native/OcrColumnPlanV704.java')
assert 'else OfficeOcrV679.layout(bitmap,vision,words)' in r('native/DocumentOcrV680.kt')
assert 'PSM_SINGLE_BLOCK' in worker and 'columnRescue&&missedColumn' in worker and 'OCR deadline' in worker
assert '18000L' in worker and 'OfficeStyleV704.refine(styleSource,guarded.editable)' in c and 'if(format=="PPTX")bitmap else null' in c
assert 'source==TospikDocumentV688.Source.OCR' in c and 't.value.count{it.isLetter()}' in r('native/OfficeStyleV704.kt')
assert 'ocr_region_plan' in runtime and 'office_style' in runtime
for f in ['V704DetailTest','V704ColumnPlanTest','V704ColumnLayoutTest','V704RasterFontTest','tests/check_v704_source.py','native/OfficeStyleV704.kt','native/OcrColumnPlanV704.java','native/RasterFontV704.java']:assert f in w
print('V704 detail / shared OCR rescue / style source wiring PASS (not Android execution)')
