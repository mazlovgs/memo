from pathlib import Path
import tempfile,json,sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'benchmarks/v713'))
from metrics import score,digest
from device_compare import compare
assert score('Türkçe\nÖrnek','Türkçe  O\u0308rnek')['CER']==0
assert score('hello','hell')['char_errors']==1
assert score('ONE two','one two')['char_errors']==3
assert score('one two','two one')['word_errors']==2
with tempfile.TemporaryDirectory() as d:
    r=Path(d);(r/'image.png').write_bytes(b'synthetic test bytes, not a document');(r/'truth.txt').write_text('one two',encoding='utf-8');(r/'out.txt').write_text('one',encoding='utf-8')
    fixture={'id':'test','image':'image.png','truth':'truth.txt','sha256':digest(r/'image.png'),'truth_sha256':digest(r/'truth.txt')}
    manifest=r/'manifest.json';manifest.write_text(json.dumps({'fixtures':[fixture]}));trials=r/'trials.json'
    row={'app':'TEST ONLY','app_version':'1','device':'simulated','os':'simulated','network':'offline','profile':'ocr_text','fixture':'test','run_id':'1','input_sha256':fixture['sha256'],'status':'ok','text_file':'out.txt','duration_seconds':1.0}
    def run(rows):trials.write_text(json.dumps(rows));return compare(manifest,trials)
    result=run([row,{**row,'run_id':'2','status':'timeout','duration_seconds':5}]);s=result['summary'][0]
    assert s['successful']==1 and s['trials']==2 and s['failures']['timeout']==1 and s['WER_success_only']==.5
    assert 'text' not in result['records'][0] and 'text_file' not in result['records'][0]
    (r/'empty.txt').write_text('');assert run([{**row,'text_file':'empty.txt'}])['records'][0]['CER']==1
    for bad in ([row,row],[{**row,'input_sha256':'invalid'}],[{**row,'text_file':'../not_allowed.txt'}],[{**row,'duration_seconds':-1}]):
        try:run(bad)
        except ValueError:pass
        else:raise AssertionError('invalid data accepted')
print('V713 benchmark normalization / scoring / corpus integrity / failure reporting PASS (synthetic unit test)')
