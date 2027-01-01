from pathlib import Path
import json
from release_version import DISPLAY_VERSION,PACKAGE_VERSION
r=lambda p:Path(p).read_text(encoding='utf-8')
assert f'TospikPDF {DISPLAY_VERSION}' in r('lib/main.dart') and f'version: {PACKAGE_VERSION}' in r('pubspec.yaml')
o=r('native/OfficeOcrV679.kt');w=r('.github/workflows/build-apk.yml');h=r('native/OcrRescueV713.java');rt=r('native/OperationProgressV64.kt')
assert o.index('primary.isNotEmpty()&&!regionalTrial')<o.index('if(primary.isEmpty()&&bitmap.width.toLong()*bitmap.height>OcrRescueV713.WORKER_LIMIT)')
for t in ['OcrRescueV713.pixelBudget(available)','Bitmap.createScaledBitmap(bitmap,dims[0],dims[1],true)','OcrRescueV713.project','OfficeOcrProcessV694.run(context,scaled,regions)','owned?.recycle()','catch(e:java.util.concurrent.CancellationException){throw e}']:assert t in o,t
assert 'TARGET_PIXELS=6500000L' in h and 'WORKER_LIMIT=7000000L' in h and '"ocr_rescue_scale" to Stats()' in rt
for t in ['V713OcrRescueTest','tests/check_v713_source.py','tests/test_v713_benchmark.py','scripts/test_ocr_rescue_v713.sh']:assert t in w,t
report=json.loads(r('benchmarks/v713/results.json'));manifest=json.loads(r('benchmarks/v713/corpus_manifest.json'))
assert len(manifest['fixtures'])==6 and len(report['records'])==36 and report['cli_invocations']==42
assert report['fixtures']==manifest['fixtures'] and report['repeats']==2
assert 'Android ML Kit' in report['unmeasured'] and 'RapidOCR' in report['unmeasured'] and 'CamScanner' in report['unmeasured']
for name in ['DEVIR.txt','ROADMAP.md','TELEFON-TESTI.txt','BENCHMARK-KILAVUZU.md','TEST-SONUCLARI.txt']:assert Path('docs/archive/V7.1.3',name).is_file(),name
print('V713 OCR rescue / benchmark / archive source wiring PASS (not Android execution)')
