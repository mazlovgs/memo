#!/usr/bin/env python3
"""Reproducible, offline OCR benchmark and synthetic device-comparison corpus.
Only local inference. No private reference files, remote service, or fabricated
scores. Desktop language hints are an oracle comparison, not automatic routing.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import argparse, hashlib, json, math, os, platform, re, statistics, subprocess, tempfile, time, unicodedata
ROOT=Path(__file__).resolve().parents[2]
TEXT={
 'eng':['Quality assurance checklist','Order reference QA-1937','Verify all pages before export.','Payment total: 76.50 EUR','The original remains unchanged.','Review date: 14 October 2026','Small labels must stay legible.','Approved by the review team.'],
 'deu':['Checkliste zur Qualitätssicherung','Bestellnummer QA-1937','Alle Seiten vor dem Export prüfen.','Zahlungsbetrag: 76,50 EUR','Die Originaldatei bleibt unverändert.','Prüfdatum: 14. Oktober 2026','Kleine Beschriftungen müssen lesbar bleiben.','Vom Prüfteam bestätigt.'],
 'tur':['Kalite güvence kontrol listesi','Sipariş numarası QA-1937','Dışa aktarmadan önce tüm sayfaları denetleyin.','Ödeme tutarı: 76,50 EUR','Özgün dosya değiştirilmeden kalır.','İnceleme tarihi: 14 Ekim 2026','Küçük etiketler okunabilir olmalıdır.','İnceleme ekibi tarafından onaylandı.']}
FONTDIR=Path(os.environ.get('TOSPIK_BENCH_FONTDIR','/usr/share/fonts/truetype/liberation'))
from metrics import digest, score
def font(name,size):return ImageFont.truetype(str(FONTDIR/name),size)
def corpus(out):
    out.mkdir(parents=True,exist_ok=True);cases=[]
    for lang,lines in TEXT.items():
        for layout in ['large','two_column']:
            if layout=='large':
                im=Image.new('RGB',(3000,4000),(244,241,234));d=ImageDraw.Draw(im)
                for i,line in enumerate(lines):
                    f=font('LiberationSerif-Regular.ttf' if lang=='deu' else 'LiberationSans-Regular.ttf', [66,48,54,46,42,38,28,30][i]);d.text((180,240+i*440),line,fill=(32,34,32) if i<6 else (108,108,102),font=f)
                im=im.filter(ImageFilter.GaussianBlur(.65))
            else:
                im=Image.new('RGB',(1600,1200),(246,245,242));d=ImageDraw.Draw(im)
                for i,line in enumerate(lines):
                    f=font('LiberationSans-Regular.ttf',28); assert d.textlength(line,font=f)<745
                    d.text((40+(i//4)*800,140+(i%4)*230),line,fill=(46,48,43),font=f)
                im=im.filter(ImageFilter.GaussianBlur(.45))
            name=f'{lang}_{layout}';p=out/(name+'.png');im.save(p,optimize=False);truth=out/(name+'.txt');truth.write_text('\n'.join(lines)+'\n',encoding='utf-8')
            cases.append({'id':name,'layout':layout,'language':lang,'image':p.name,'truth':truth.name,'sha256':digest(p),'truth_sha256':digest(truth),'size':list(im.size)})
    manifest={'synthetic':True,'normalization':'NFC, collapse whitespace, case-sensitive, punctuation and reading order retained','fixtures':cases}
    (out/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf-8');return manifest

def tess(path,lang,psm,work):
    mem=work/'rss.txt';mem.unlink(missing_ok=True);argv=['tesseract',str(path),'stdout','-l',lang,'--psm',str(psm)]
    if Path('/usr/bin/time').exists():argv=['/usr/bin/time','-f','%M','-o',str(mem)]+argv
    start=time.perf_counter();r=subprocess.run(argv,capture_output=True,text=True,timeout=45,check=True,env={**os.environ,'OMP_THREAD_LIMIT':'1'});elapsed=time.perf_counter()-start
    return r.stdout,elapsed,int(mem.read_text().strip()) if mem.exists() else None

def region_inputs(path,im,classes,work,stem):
    plan=subprocess.check_output(['java','-Djava.awt.headless=true','-cp',str(classes),'ProbeV704','plan',str(path)],text=True).strip()
    regions=[]
    for i,s in enumerate(plan.splitlines()):
        x,y,w,h,psm=map(int,s.split(','));crop=work/f'{stem}_{i}.png';im.crop((x,y,x+w,y+h)).save(crop);regions.append((crop,psm))
    return regions

def summarize(records):
    summary={}
    for layout,mode in sorted({(r['layout'],r['mode']) for r in records}):
        rs=[r for r in records if r['mode']==mode and r['layout']==layout];times=sorted(r['seconds'] for r in rs);mem=[r['peak_child_rss_kib'] for r in rs if r['peak_child_rss_kib'] is not None]
        summary[layout+'/'+mode]={'runs':len(rs),'CER':sum(r['char_errors'] for r in rs)/sum(r['characters'] for r in rs),'WER':sum(r['word_errors'] for r in rs)/sum(r['words'] for r in rs),'p50_seconds':statistics.median(times),'p95_seconds_nearest_rank':times[math.ceil(.95*len(times))-1],'max_child_rss_kib':max(mem) if mem else None}
    return summary

def benchmark(out,repeats,group):
    manifest=json.loads((out/'manifest.json').read_text()) if (out/'manifest.json').is_file() else corpus(out);records=[]
    with tempfile.TemporaryDirectory(prefix='v713-bench-') as td:
        work=Path(td);classes=work/'classes';classes.mkdir();subprocess.run(['javac','-d',str(classes),str(ROOT/'native/OcrRescueV713.java'),str(ROOT/'native/OcrColumnPlanV704.java'),str(ROOT/'native/DocumentEnhancement.java'),str(ROOT/'benchmarks/v704/ProbeV704.java'),str(ROOT/'benchmarks/v713/ProbeV713.java')],check=True)
        for c in manifest['fixtures']:
            if group!='all' and c['language']!=group:continue
            p=out/c['image'];assert digest(p)==c['sha256'] and digest(out/c['truth'])==c['truth_sha256'];im=Image.open(p).convert('RGB');truth=(out/c['truth']).read_text();lang=c['language'];mixed='eng+deu+tur'
            variants=[('multilingual_sparse_full',mixed,[(p,11)])]
            if c['layout']=='large':
                result=subprocess.check_output(['java','-cp',str(classes),'ProbeV713',str(im.width),str(im.height),'6500000'],text=True).strip();assert result!='unchanged';dims=tuple(map(int,result.split(',')))
                resized=work/'bounded.png';small=im.resize(dims,Image.Resampling.BILINEAR);small.save(resized)
                regions=region_inputs(resized,small,classes,work,'bounded')
                variants += [('multilingual_bounded_rescue',mixed,regions),('known_language_bounded_oracle',lang,regions)]
            else:
                variants += [('multilingual_auto_layout',mixed,[(p,3)]),('multilingual_java_regions',mixed,region_inputs(p,im,classes,work,'page'))]
            for name,langs,inputs in variants:
                for rep in range(repeats):
                    texts=[];secs=0;rss=[];sizes=[]
                    for path,psm in inputs:
                        text,elapsed,peak=tess(path,langs,psm,work);texts.append(text);secs+=elapsed
                        if peak is not None:rss.append(peak)
                        with Image.open(path) as a:sizes.append(list(a.size))
                    rec={'id':c['id'],'layout':c['layout'],'language':lang,'mode':name,'model_languages':langs,'run':rep+1,'seconds':round(secs,4),'peak_child_rss_kib':max(rss) if rss else None,'input_sizes':sizes,'region_psm':[psm for _,psm in inputs],**score(truth,'\n'.join(texts))};records.append(rec)
                print(c['id'],name,'CER',round(rec['CER']*100,3),'sec',round(rec['seconds'],2),flush=True)
    models=subprocess.check_output(['tesseract','--list-langs'],text=True);match=re.search(r'"([^\"]+)"',models);d=Path(match.group(1)) if match else Path('/usr/share/tesseract-ocr/5/tessdata')
    return {'scope':'desktop Tesseract only, synthetic fixed corpus; not Android or competitor app; timings include CLI/model initialization, exclude resize/planner; no ML Kit-empty condition simulated; Java plan is exact but bitmap resampling is desktop; no confidence-based worker filtering','engine':subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],'model_sha256':{k:digest(d/(k+'.traineddata')) for k in TEXT},'font_sha256':{n:digest(FONTDIR/n) for n in ['LiberationSans-Regular.ttf','LiberationSerif-Regular.ttf']},'host':platform.machine(),'repeats':repeats,'summary':summarize(records),'cli_invocations':sum(len(r['region_psm']) for r in records),'fixtures':manifest['fixtures'],'records':records,'unmeasured':['Android ML Kit','Android Tesseract','RapidOCR','PaddleOCR','CamScanner','iLovePDF','Adobe Acrobat','Foxit','Smallpdf']}

def main():
    p=argparse.ArgumentParser();p.add_argument('--corpus',type=Path,required=True);p.add_argument('--results',type=Path);p.add_argument('--repeats',type=int,default=2);p.add_argument('--group',choices=['all',*TEXT],default='all');args=p.parse_args()
    if args.results:
        if not 1<=args.repeats<=5:raise ValueError('1 to 5 repeats')
        report=benchmark(args.corpus,args.repeats,args.group);args.results.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8')
    else:corpus(args.corpus)
if __name__=='__main__':main()
