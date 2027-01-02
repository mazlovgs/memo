import argparse, csv, json, re, time
from pathlib import Path
from collections import defaultdict

# Manually transcribed visible labels, not supplied to any recognition engine.
LABELS = ['REGISTRATION FORM','STREET NAME','CITY NAME','PHONE NUMBER','E-MAIL ADDRESS','WEBSITE','PERSONAL INFORMATION','FULL NAME','ADDRESS','ZIP CODE','CITY','COUNTRY','PLACE OF BIRTH','MARITAL STATUS','REGION',"MOTHER'S NAME","FATHER'S NAME",'NATIONALITY','ID NUMBER','TIN NUMBER','OTHER ID','GENDER','DATE OF BIRTH','RESIDENCE STATUS','PRESENT ADDRESS','PERMANENT ADDRESS']

def norm(s):
    return ' '.join(re.findall(r'[A-Z0-9]+',s.upper()))

def score(lines):
    # Match complete normalized words within a line or adjacent lines, not substrings.
    text = ' '+norm(' '.join(lines))+' '
    hits = {label: (' '+norm(label)+' ') in text for label in LABELS}
    return {'matched':sum(hits.values()),'total':len(hits),'labels':hits}

def read_tsv(path):
    groups=defaultdict(list)
    with path.open(encoding='utf-8',newline='') as f:
        for r in csv.DictReader(f,delimiter='\t'):
            if r['level']=='5' and r['text'].strip():
                groups[tuple(r[k] for k in ('page_num','block_num','par_num','line_num'))].append(r['text'])
    return [' '.join(x) for x in groups.values()]

def main():
    p=argparse.ArgumentParser(); p.add_argument('--fixtures',type=Path,default=Path('benchmarks/v688')); p.add_argument('--out',type=Path,default=Path('ocr4-results')); p.add_argument('--baseline-only',action='store_true'); a=p.parse_args(); a.out.mkdir(parents=True,exist_ok=True)
    report={}
    for name in ['form-3','form-11']:
        lines=read_tsv(a.fixtures/(name+'.tsv')); report[name]=score(lines); (a.out/(name+'.txt')).write_text('\n'.join(lines),encoding='utf-8')
    if not a.baseline_only:
        from paddleocr import PaddleOCR
        start=time.perf_counter()
        engine=PaddleOCR(lang='en',ocr_version='PP-OCRv5',device='cpu',use_doc_orientation_classify=False,use_doc_unwarping=False,use_textline_orientation=False)
        init=time.perf_counter()-start; start=time.perf_counter()
        results=list(engine.predict(input=str(a.fixtures/'registration.png')))
        elapsed=time.perf_counter()-start; items=[]
        for result in results:
            for txt, conf, poly in zip(result['rec_texts'],result['rec_scores'],result['rec_polys']):
                items.append({'text':str(txt),'confidence':float(conf),'polygon':[[float(x),float(y)] for x,y in poly]})
        if not items: raise RuntimeError('PaddleOCR returned no text')
        lines=[i['text'] for i in items]; report['paddle_ppocrv5']=dict(score(lines),init_seconds=init,inference_seconds=elapsed,regions=len(items)); (a.out/'paddle-regions.json').write_text(json.dumps(items,ensure_ascii=False,indent=2),encoding='utf-8'); (a.out/'paddle.txt').write_text('\n'.join(lines),encoding='utf-8')
    (a.out/'report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    for name,r in report.items(): print(f"{name}: {r['matched']}/{r['total']} labels")
if __name__=='__main__': main()
