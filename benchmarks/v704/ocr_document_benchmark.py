#!/usr/bin/env python3
"""Local desktop benchmark of the actual Java planner and detail kernel.
Tesseract, JDK, Pillow required. No downloads or private PDF content."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import argparse, hashlib, importlib.util, json, os, re, subprocess, tempfile, time, unicodedata, sys
ROOT=Path(__file__).resolve().parents[2]
LANG={
'eng':['Archive verification record','Invoice amount: 72.40 EUR','Check the printed serial number.','The pages remain in the correct order.','Confirm delivery and retain the copy.','Document review and inspection','The original file is not modified.','Small letters must remain readable.','Reference date: 18 April 2027','Approved by the reviewing team.'],
'deu':['Prüfung der archivierten Belege','Rechnungsbetrag: 72,40 EUR','Bitte die Seriennummer prüfen.','Die Seiten bleiben in richtiger Folge.','Lieferung bestätigen und Kopie behalten.','Übersicht zur Dokumentenprüfung','Die Originaldatei bleibt unverändert.','Kleine Schrift muss lesbar bleiben.','Prüfdatum: 18. April 2027','Bestätigung durch das Prüfteam.'],
 'tur':['Arşiv belgelerinin doğrulanması','Fatura tutarı: 72,40 EUR','Basılı seri numarasını kontrol edin.','Sayfalar doğru sırada kalmalıdır.','Teslimatı onaylayın ve kopyayı saklayın.','Belge inceleme ve kontrolü','Özgün dosya değiştirilmez.','Küçük yazılar okunabilir kalmalıdır.','İnceleme tarihi: 18 Nisan 2027','İnceleme ekibinin onayı.']}
FONT=Path(os.environ.get('TOSPIK_BENCH_FONT','/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf'))
SERIF=Path(os.environ.get('TOSPIK_BENCH_SERIF','/usr/share/fonts/truetype/liberation/LiberationSerif-Regular.ttf'))
def sha(path):return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def norm(s):return ' '.join(unicodedata.normalize('NFC',s).split())
def distance(a,b):
    row=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        nex=[i]
        for j,y in enumerate(b,1):nex.append(min(nex[-1]+1,row[j]+1,row[j-1]+(x!=y)))
        row=nex
    return row[-1]
def render(lines,layout,font,low=False):
    im=Image.new('RGB',(1600,1050),(237,238,235) if low else (246,245,242));d=ImageDraw.Draw(im)
    f=ImageFont.truetype(str(font),30);ink=(120,122,118) if low else (32,33,35)
    for i,line in enumerate(lines):
        col=i//5 if layout=='two' else 0;row=i%5 if layout=='two' else i
        assert d.textlength(line,font=f)<(710 if layout=='two' else 1450)
        d.text((70+col*810,95+row*(135 if layout=='two' else 87)),line,font=f,fill=ink)
    return im.resize((1200,788),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(.65 if low else .45))
def call_tess(im,psm,work):
    path=work/'input.png';im.save(path);rssfile=work/'rss.txt';rssfile.unlink(missing_ok=True)
    argv=['tesseract',str(path),'stdout','-l','eng+deu+tur','--psm',str(psm)]
    if Path('/usr/bin/time').exists():argv=['/usr/bin/time','-f','%M','-o',str(rssfile)]+argv
    start=time.perf_counter();p=subprocess.run(argv,capture_output=True,text=True,env={**os.environ,'OMP_THREAD_LIMIT':'1'},timeout=40,check=True)
    return p.stdout,time.perf_counter()-start,int(rssfile.read_text().strip()) if rssfile.is_file() else None
def score(truth,text):
    a,b=norm(truth),norm(text);ce=distance(a,b);we=distance(a.split(),b.split());return {'characters':len(a),'words':len(a.split()),'char_errors':ce,'word_errors':we,'CER':ce/len(a),'WER':we/len(a.split()),'recognized':b}
def main():
    p=argparse.ArgumentParser();p.add_argument('--group',choices=['eng','deu','tur','real'],required=True);p.add_argument('--adapters',type=Path);args=p.parse_args()
    adapters=json.loads(args.adapters.read_text()) if args.adapters else {}
    assert isinstance(adapters,dict)
    records=[];detail_records=[];coverage=[]
    with tempfile.TemporaryDirectory(prefix='v704-doc-') as tmp:
        work=Path(tmp);classes=work/'classes';classes.mkdir();subprocess.run(['javac','-d',str(classes),str(ROOT/'native/OcrColumnPlanV704.java'),str(ROOT/'native/DocumentEnhancement.java'),str(ROOT/'benchmarks/v704/ProbeV704.java')],check=True)
        def probe(mode,path,extra=()):return subprocess.check_output(['java','-Djava.awt.headless=true','-cp',str(classes),'ProbeV704',mode,str(path),*map(str,extra)],text=True,timeout=10).strip()
        cases=[]
        if args.group!='real':
            lang=args.group;lines=LANG[lang]
            for layout in ['single','two']:
                sample=lines[:5] if layout=='single' else lines
                cases.append((f'{lang}_{layout}',lang,render(sample,layout,SERIF if lang=='deu' else FONT),'\n'.join(sample),'new synthetic full page'))
        else:
            reg=Image.open(ROOT/'benchmarks/v688/registration.png').convert('RGB');alk=Image.open(ROOT/'benchmarks/v692/alkmene-screen-crop.png').convert('RGB')
            def scaledcrop(im,box,logical):return im.crop(tuple(round(v*(im.width/logical[0] if i%2==0 else im.height/logical[1])) for i,v in enumerate(box)))
            cases.extend([('registration_labels','eng',scaledcrop(reg,(30,194,105,407),(453,640)),"FULL NAME\nADDRESS\nZIP CODE\nCITY\nCOUNTRY\nPLACE OF BIRTH\nMARITAL STATUS\nREGION\nMOTHER'S NAME\nFATHER'S NAME\nNATIONALITY\nID NUMBER\nTIN NUMBER\nOTHER ID",'existing manually transcribed screenshot crop'),('alkmene_headlines','deu',alk.crop((204,121,480,593)),'MEINER\nMUND\nHYGIENE\nKANN\nNIEMAND\nDAS\nWASSER\nREICHEN.','existing manually transcribed screenshot crop')])
        for name,lang,im,truth,kind in cases:
            path=work/'page.png';im.save(path);start=time.perf_counter();specs=[tuple(map(int,s.split(','))) for s in probe('plan',path).splitlines()];plan_time=time.perf_counter()-start
            assert sum(w*h for x,y,w,h,psm in specs)==im.width*im.height
            for mode in ['full_psm11','full_psm3','java_auto_rescue']:
                plan=specs if mode=='java_auto_rescue' else [(0,0,im.width,im.height,11 if mode=='full_psm11' else 3)]
                values=[];elapsed=0;rss=[]
                for x,y,w,h,psm in plan:
                    val,seconds,peak=call_tess(im.crop((x,y,x+w,y+h)),psm,work);values.append(val);elapsed+=seconds
                    if peak is not None:rss.append(peak)
                fallback=mode=='java_auto_rescue' and len(plan)>1 and any(not norm(v) for v in values)
                if fallback:
                    val,seconds,peak=call_tess(im,11,work);values=[val];elapsed+=seconds
                    if peak is not None:rss.append(peak)
                records.append({'fixture':name,'fixture_kind':kind,'language':lang,'fixture_sha256':sha(path),'mode':mode,'regions':plan,'empty_column_fallback':fallback,'inference_seconds':round(elapsed,4),'planner_subprocess_seconds':round(plan_time,4) if mode=='java_auto_rescue' else 0,'peak_child_rss_kib':max(rss) if rss else None,**score(truth,'\n'.join(values))})
            for engine,argv in adapters.items():
                assert isinstance(argv,list) and all(isinstance(s,str) for s in argv)
                try:
                    start=time.perf_counter();r=subprocess.run(argv+[str(path),lang],capture_output=True,text=True,timeout=90,check=True);elapsed=time.perf_counter()-start;v=json.loads(r.stdout)
                    assert re.fullmatch('[a-f0-9]{64}',v['model_sha256']) and isinstance(v['model_id'],str) and isinstance(v['text'],str)
                    records.append({'fixture':name,'fixture_kind':kind,'mode':engine,'model_id':v['model_id'],'model_sha256':v['model_sha256'],'inference_seconds':round(elapsed,4),**score(truth,v['text'])})
                except Exception as exc:records.append({'fixture':name,'mode':engine,'failure':type(exc).__name__})
            print(name+' complete; regions='+str(len(specs)),file=sys.stderr,flush=True)
        if args.group!='real':
            lang=args.group;lines=LANG[lang];truth='\n'.join(lines[:5]);im=render(lines[:5],'single',FONT,low=True);path=work/'low.png';out=work/'detail.png';im.save(path)
            n,total,mae=probe('detail',path,[out]).split(',');before,ts,_=call_tess(im,11,work);after,ta,_=call_tess(Image.open(out).convert('RGB'),11,work)
            detail_records.append({'fixture':lang+'_low_contrast','changed_pixels':int(n),'pixels':int(total),'mean_blue_delta':float(mae),'baseline':{**score(truth,before),'seconds':round(ts,4)},'explicit_detail_kernel':{**score(truth,after),'seconds':round(ta,4)}})
        else:
            for name,im in [('Alkmene_full',alk),('Registration_full',reg),('EARTH_full',Image.open(ROOT/'benchmarks/v691/wind-user-screen-crop.png').convert('RGB'))]:
                path=work/'full.png';im.save(path);coverage.append({'fixture':name,'plan':[tuple(map(int,s.split(','))) for s in probe('plan',path).splitlines()],'accuracy_scored':False})
    langs=subprocess.check_output(['tesseract','--list-langs'],text=True);match=re.search(r'"([^"]+)"',langs);directory=Path(match.group(1)) if match else Path('/usr/share/tesseract-ocr/5/tessdata')
    report={'group':args.group,'desktop_only':True,'engine':subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],'model_languages':'eng+deu+tur','model_sha256':{k:sha(directory/(k+'.traineddata')) for k in LANG if (directory/(k+'.traineddata')).exists()},'font_sha256':{'sans':sha(FONT),'serif':sha(SERIF)},'module_available':{m:importlib.util.find_spec(m) is not None for m in ['rapidocr','rapidocr_onnxruntime','paddleocr','paddle','onnxruntime']},'measurement':'one desktop run per candidate; process includes model load. CER/WER include reading order. Java scaling differs from Android Bitmap. Exact Java planner and detail kernel, not full Android inference/preview. Detail benchmark does not include full scan tone pipeline.','records':records,'detail_records':detail_records,'full_fixture_geometry_only':coverage}
    print(json.dumps(report,indent=2,ensure_ascii=False))
if __name__=='__main__':main()
