#!/usr/bin/env python3
"""Offline desktop experiment: three synthetic languages and three manually
transcribed screenshot crops. No Android equivalence or fabricated engine scores.
Requires Tesseract, Pillow and eng/deu/tur traineddata. No network access.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import hashlib, importlib.util, io, json, os, re, statistics, subprocess, time, unicodedata, sys
ROOT=Path(__file__).resolve().parents[2]
LANGS={'eng':'Registration form\nFull name and mailing address\nCountry, date of birth and nationality.\nReference number: 50731\nThe original document remains unchanged.',
       'deu':'Anmeldung und persönliche Angaben\nStraße, Wohnort und Geburtsdatum\nÄnderungen sind möglich. Grüße aus Österreich.\nReferenznummer: 50731\nDie ursprüngliche Datei bleibt unverändert.',
       'tur':'Kayıt formu ve kişisel bilgiler\nAdı, soyadı, doğum tarihi ve açık adres\nÇalışma, ölçüm ve güvenli dönüşüm.\nBaşvuru numarası: 50731\nÖzgün belge değişmeden kalır.'}
FONT=Path(os.environ.get('TOSPIK_BENCH_FONT','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'))
def render(text):
    font=ImageFont.truetype(str(FONT),23)
    im=Image.new('L',(760,245),246);d=ImageDraw.Draw(im)
    for i,line in enumerate(text.splitlines()):d.text((24,16+i*42),line,font=font,fill=37)
    return im.resize((380,122),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(.35))
def scale_crop(im,box,logical):return im.crop(tuple(round(v*(im.width/logical[0] if i%2==0 else im.height/logical[1])) for i,v in enumerate(box)))
reg=Image.open(ROOT/'benchmarks/v688/registration.png').convert('L')
alk=Image.open(ROOT/'benchmarks/v692/alkmene-screen-crop.png').convert('L')
refs=[(f'synthetic_{lang}',lang,render(text),text,'synthetic') for lang,text in LANGS.items()]
refs += [('registration_labels','eng',scale_crop(reg,(30,194,105,407),(453,640)),"FULL NAME\nADDRESS\nZIP CODE\nCITY\nCOUNTRY\nPLACE OF BIRTH\nMARITAL STATUS\nREGION\nMOTHER'S NAME\nFATHER'S NAME\nNATIONALITY\nID NUMBER\nTIN NUMBER\nOTHER ID",'manual screenshot crop'),
         ('alkmene_headlines','deu',alk.crop((204,121,480,593)),'MEINER\nMUND\nHYGIENE\nKANN\nNIEMAND\nDAS\nWASSER\nREICHEN.','manual screenshot crop'),
         ('alkmene_small','deu',alk.crop((199,632,443,687)),'Natürliche Kraft mit Boost.\nDenn doppelt wirkt besser.','manual screenshot crop')]
def norm(s):return ' '.join(unicodedata.normalize('NFC',s).split())
def distance(a,b):
    d=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        n=[i]
        for j,y in enumerate(b,1):n.append(min(n[-1]+1,d[j]+1,d[j-1]+(x!=y)))
        d=n
    return d[-1]
def invoke(im,lang,psm,scale):
    if scale>1:im=im.resize((im.width*scale,im.height*scale),Image.Resampling.LANCZOS)
    out=io.BytesIO();im.save(out,format='PNG');env={**os.environ,'OMP_THREAD_LIMIT':'1'}
    t=time.perf_counter();p=subprocess.run(['tesseract','stdin','stdout','-l',lang,'--psm',str(psm)],input=out.getvalue(),capture_output=True,env=env,check=True,timeout=45)
    return p.stdout.decode('utf-8'),time.perf_counter()-t
results=[]
for name,lang,im,truth,kind in refs:
    for mode,model,psm,scale in [('three_lang_psm11','eng+deu+tur',11,1),('single_psm11',lang,11,1),('single_psm6',lang,6,1),('single_psm6_2x',lang,6,2)]:
        times=[];texts=[]
        for _ in range(3):
            value,t=invoke(im,model,psm,scale);texts.append(norm(value));times.append(round(t,4))
        a=norm(truth);b=texts[0]
        results.append({'fixture':name,'fixture_kind':kind,'language':lang,'candidate':mode,'model_languages':model,'psm':psm,'scale':scale,'truth':a,'actual':b,'CER':round(distance(a,b)/len(a),5),'WER':round(distance(a.split(),b.split())/len(a.split()),5),'characters':len(a),'words':len(a.split()),'seconds':times,'median_s':round(statistics.median(times),4),'stable_text':len(set(texts))==1})
    print(name+' complete',file=sys.stderr,flush=True)
langs=subprocess.run(['tesseract','--list-langs'],capture_output=True,text=True,check=True).stdout
match=re.search(r'"([^"]+)"',langs);data=Path(match.group(1)) if match else Path('/usr/share/tesseract-ocr/5/tessdata')
models={k:hashlib.sha256((data/(k+'.traineddata')).read_bytes()).hexdigest() for k in LANGS if (data/(k+'.traineddata')).exists()}
report={'engine':subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],'model_sha256':models,'synthetic_font_sha256':hashlib.sha256(FONT.read_bytes()).hexdigest(),'repeats':3,'threads':1,'timing':'new desktop subprocess each trial incl invocation; median, not Android or reliable P95','scoring':'exact case/punctuation NFC, whitespace normalized; manually transcribed crops are not full-page detection','rapidocr_installed':any(importlib.util.find_spec(m) is not None for m in ['rapidocr','rapidocr_onnxruntime']),'paddleocr_installed':importlib.util.find_spec('paddleocr') is not None,'onnxruntime_installed':importlib.util.find_spec('onnxruntime') is not None,'production_ocr_policy_changed':False,'results':results}
print(json.dumps(report,indent=2,ensure_ascii=False))
