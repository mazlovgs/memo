#!/usr/bin/env python3
"""Offline, full-page OCR holdout. Synthetic truth is independent of OCR output.
Optional local engines: --adapters JSON_FILE (map name -> argv array). Each
adapter receives IMAGE_PATH LANGUAGE_CODE and prints a JSON object with text,
model_id, model_sha256. Install/verify models separately; this script never
fetches weights or packages. No shell, no production changes. Desktop only.
"""
import argparse, hashlib, importlib.util, json, os, re, statistics, subprocess, tempfile, time, unicodedata
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np

LANG={
'eng': ['Delivery and inspection record','Reference ID 418072','Quantity: 27 boxes','The original invoice is retained.','Payment due: 14 February 2027','Check the address before sending.','Small print: no change to the original.','Signature and confirmation'],
'deu': ['Lieferung und Prüfprotokoll','Referenznummer 418072','Menge: 27 Kartons','Die ursprüngliche Rechnung bleibt erhalten.','Zahlungsfrist: 14. Februar 2027','Adresse vor dem Versand prüfen.','Kleindruck: keine Änderung am Original.','Unterschrift und Bestätigung'],
 'tur':['Teslimat ve inceleme kaydı','Başvuru numarası 418072','Miktar: 27 kutu','Özgün fatura değişmeden saklanır.','Ödeme tarihi: 14 Şubat 2027','Göndermeden önce adresi doğrulayın.','Küçük yazı: özgün belge değiştirilmez.','İmza ve onay']}
FONT=Path(os.environ.get('TOSPIK_BENCH_FONT','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'))

def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def norm(s):return ' '.join(unicodedata.normalize('NFC',s).split())
def distance(a,b):
    prev=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        cur=[i]
        for j,y in enumerate(b,1):cur.append(min(cur[-1]+1,prev[j]+1,prev[j-1]+(x!=y)))
        prev=cur
    return prev[-1]
def fixture(lines,layout):
    im=Image.new('L',(1200,680),248);d=ImageDraw.Draw(im)
    big=ImageFont.truetype(str(FONT),24);small=ImageFont.truetype(str(FONT),19)
    if layout=='single':
        for i,line in enumerate(lines):d.text((70,45+i*66),line,font=big if i==0 else small,fill=25)
        return im.resize((780,442),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(.35))
    # Wide vertical gutter; all rows are generated from truth, no OCR-derived crops.
    for i,line in enumerate(lines):
        c=i//4;r=i%4;d.text((55+c*610,65+r*95),line,font=small,fill=30)
    return im.resize((960,544),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(.45))
def auto_regions(im):
    ink=np.asarray(im)<150
    yy,xx=np.nonzero(ink)
    if not len(xx):return [(0,0,im.width,im.height)]
    l,r=int(xx.min()),int(xx.max())+1;t,b=int(yy.min()),int(yy.max())+1
    density=ink[t:b,l:r].sum(axis=0)
    # Long empty vertical gutter in the middle; left/right both need ink.
    gaps=[];start=None
    for i,blank in enumerate(density==0):
        if blank and start is None:start=i
        if not blank and start is not None:gaps.append((start,i));start=None
    candidates=[(a,z) for a,z in gaps if z-a>=max(14,(r-l)*.06) and (r-l)*.30<(a+z)/2<(r-l)*.70]
    splits=[(l,r)]
    if candidates:
        a,z=max(candidates,key=lambda q:q[1]-q[0]);splits=[(l,l+a),(l+z,r)]
    boxes=[]
    for a,z in splits:
        ys,xs=np.nonzero(ink[:,a:z])
        if len(xs):boxes.append((max(0,a-8),max(0,int(ys.min())-8),min(im.width,z+8),min(im.height,int(ys.max())+9)))
    return boxes or [(0,0,im.width,im.height)]

def run_command(argv,root,timeout=60):
    # GNU time reports peak RSS of the desktop subprocess in KiB. No Android equivalence.
    stat=Path(root)/'rss.txt';stat.unlink(missing_ok=True)
    cmd=(['/usr/bin/time','-f','%M','-o',str(stat)]+argv if Path('/usr/bin/time').exists() else argv)
    env={**os.environ,'OMP_THREAD_LIMIT':'1'}
    start=time.perf_counter();p=subprocess.run(cmd,capture_output=True,text=True,env=env,timeout=timeout,check=True)
    ms=1000*(time.perf_counter()-start)
    rss=int(stat.read_text().strip()) if stat.exists() and stat.read_text().strip().isdigit() else None
    return p.stdout,ms,rss

def run_tess(im,lang,mode,root):
    boxes=auto_regions(im) if mode=='auto_columns_single_lang' else [(0,0,im.width,im.height)]
    model='eng+deu+tur' if mode=='multilang_psm3' else lang
    psm='6' if mode=='auto_columns_single_lang' else '3'
    chunks=[];times=[];peaks=[]
    for i,box in enumerate(boxes):
        path=Path(root)/f'region{i}.png';im.crop(box).save(path)
        text,ms,rss=run_command(['tesseract',str(path),'stdout','-l',model,'--psm',psm],root)
        chunks.append(text);times.append(ms)
        if rss is not None:peaks.append(rss)
    return '\n'.join(chunks),sum(times),max(peaks) if peaks else None,len(boxes),model

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--adapters',type=Path);ap.add_argument('--repeats',type=int,default=2);args=ap.parse_args()
    if not 1<=args.repeats<=10:raise ValueError('repeats')
    adapters=json.loads(args.adapters.read_text()) if args.adapters else {}
    if not isinstance(adapters,dict):raise ValueError("adapter object required")
    for key,argv in adapters.items():
        if key in {"multilang_psm3","single_lang_psm3","auto_columns_single_lang"}:raise ValueError("reserved candidate name")
        if not isinstance(argv,list) or not argv or not all(isinstance(s,str) and s for s in argv):raise ValueError('adapter argv list required')
    results=[]
    with tempfile.TemporaryDirectory(prefix='tospik-ocr699-') as root:
        for lang,lines in LANG.items():
            truth=norm('\n'.join(lines))
            for layout in ['single','two_columns']:
                im=fixture(lines,layout);path=Path(root)/'fixture.png';im.save(path);image_hash=sha(path)
                for name in ['multilang_psm3','single_lang_psm3','auto_columns_single_lang',*adapters]:
                    trials=[];failure=None
                    for _ in range(args.repeats):
                        try:
                            start=time.perf_counter()
                            if name in adapters:
                                raw,ms,rss=run_command(adapters[name]+[str(path),lang],root);data=json.loads(raw);text=data['text'];model=data['model_id'];hash_value=data['model_sha256'];regions=data.get('regions')
                                if not isinstance(text,str) or not isinstance(model,str) or not re.fullmatch('[0-9a-f]{64}',hash_value):raise ValueError('adapter result missing model identity/hash')
                            else:
                                text,ms,rss,regions,model=run_tess(im,lang,name,root);hash_value=None
                            elapsed=1000*(time.perf_counter()-start);actual=norm(text)
                            trials.append({'text':actual,'char_errors':distance(truth,actual),'word_errors':distance(truth.split(),actual.split()),'CER':distance(truth,actual)/len(truth),'WER':distance(truth.split(),actual.split())/len(truth.split()),'inference_subprocess_ms':round(ms,2),'pipeline_ms':round(elapsed,2),'peak_subprocess_rss_kib':rss,'regions':regions,'model':model,'adapter_model_sha256':hash_value})
                        except Exception as e:
                            failure=type(e).__name__;break
                    results.append({'fixture':f'{lang}_{layout}','fixture_sha256':image_hash,'truth':truth,'characters':len(truth),'words':len(truth.split()),'candidate':name,'trials':trials,'failure':failure})
                print(f'{lang}_{layout} complete',file=__import__('sys').stderr,flush=True)
    langs=subprocess.check_output(['tesseract','--list-langs'],text=True);match=re.search(r'"([^"]+)"',langs);directory=Path(match.group(1)) if match else Path('/usr/share/tesseract-ocr/5/tessdata')
    print(json.dumps({'desktop_only':True,'fixture_kind':'new synthetic full pages; automatic projection region trial, no manual crops','repeats':args.repeats,'engine':subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],'model_sha256':{k:sha(directory/(k+'.traineddata')) for k in LANG if (directory/(k+'.traineddata')).exists()},'font_sha256':sha(FONT),'module_available':{m:importlib.util.find_spec(m) is not None for m in ['rapidocr','rapidocr_onnxruntime','paddleocr','onnxruntime']},'adapter_names':list(adapters),'metrics':'CER/WER exact NFC normalized whitespace; pipeline includes projection, PNG preparation and subprocess; RSS per desktop child, not total process/native memory; small sample, not Android or statistically reliable P95','production_policy_changed':False,'results':results},ensure_ascii=False,indent=2))
if __name__=='__main__':main()
