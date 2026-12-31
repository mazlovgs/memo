"""Actual Tesseract desktop inference on supplied form screenshot crop.
Ground truth is manually transcribed from the legible left-hand labels.
No fabricated scores or Android-equivalence claim."""
import csv, io, json, re, subprocess, time, resource
from pathlib import Path
from PIL import Image, ImageOps
root=Path(__file__).resolve().parents[2]
im=Image.open(root/'benchmarks/v688/registration.png').convert('RGB')
# Coordinates on the 453x640 reference viewing frame; actual pixels scaled.
zones=[('header',(29,67,156,104),'REGISTRATION FORM'),
       ('identity',(30,194,105,407),"FULL NAME ADDRESS ZIP CODE CITY COUNTRY PLACE OF BIRTH MARITAL STATUS REGION MOTHER'S NAME FATHER'S NAME NATIONALITY ID NUMBER TIN NUMBER OTHER ID"),
       ('address',(30,441,72,484),'STATE ZIP-CODE PHONE')]
def norm(t):return ' '.join(re.findall(r"[A-Z0-9]+",t.upper()))
def edit(a,b):
 d=list(range(len(b)+1))
 for i,x in enumerate(a,1):
  n=[i]
  for j,y in enumerate(b,1):n.append(min(n[-1]+1,d[j]+1,d[j-1]+(x!=y)))
  d=n
 return d[-1]
def bbox(b):return tuple(round(v*(im.width/453 if i%2==0 else im.height/640)) for i,v in enumerate(b))
def tsv(image,psm):
 bio=io.BytesIO();image.save(bio,format='PNG');st=time.perf_counter()
 p=subprocess.run(['tesseract','stdin','stdout','-l','eng','--psm',str(psm),'tsv'],input=bio.getvalue(),capture_output=True,check=True)
 return list(csv.DictReader(io.StringIO(p.stdout.decode()),delimiter='\t')),round(time.perf_counter()-st,3)
def tokens(rows,b=None):
 out=[]
 for r in rows:
  if not r['text'].strip() or r['level']!='5':continue
  x=int(r['left'])+int(r['width'])/2;y=int(r['top'])+int(r['height'])/2
  if b and not(b[0]<=x<=b[2] and b[1]<=y<=b[3]):continue
  out.append(r['text'])
 return ' '.join(out)
def evaluate(name, outputs, sec):
 results=[];chars=words=ce=we=0
 for (key,_,truth),actual in zip(zones,outputs):
  a,b=norm(truth),norm(actual);c=edit(a,b);w=edit(a.split(),b.split());chars+=len(a);words+=len(a.split());ce+=c;we+=w
  results.append(dict(region=key,expected=truth,actual=actual,character_errors=c,word_errors=w))
 return dict(candidate=name,CER=round(ce/chars,4),WER=round(we/words,4),seconds=round(sec,3),regions=results)
out=[]
for mode in (3,11):
 rows,sec=tsv(im,mode);out.append(evaluate(f'full_psm{mode}',[tokens(rows,bbox(b)) for _,b,_ in zones],sec))
for mode in (6,):
 for scale in (1,2):
  sec=0;values=[]
  for _,b,_ in zones:
   crop=ImageOps.autocontrast(im.crop(bbox(b)).convert('L'),cutoff=1)
   if scale>1:crop=crop.resize((crop.width*scale,crop.height*scale),Image.Resampling.LANCZOS)
   rows,t=tsv(crop,mode);sec+=t;values.append(tokens(rows))
  out.append(evaluate(f'region_psm{mode}_{scale}x',values,sec))
# Trial: automatically retry low-confidence single words. This candidate
# is intentionally NOT enabled in production: it was slower and sometimes
# turned a correct word into an incorrect one.
rows,sec=tsv(im,11);attempted=0;changes=[]
for r in rows:
 if r['level']!='5' or not r['text'].strip() or float(r['conf'])>=68:continue
 if len(r['text'])<2 or not any(c.isalpha() for c in r['text']):continue
 if attempted>=30:break
 x,y,w,h=map(int,[r['left'],r['top'],r['width'],r['height']]);pad=max(2,int(h*.16));attempted+=1
 crop=ImageOps.autocontrast(im.crop((max(0,x-pad),max(0,y-pad),min(im.width,x+w+pad),min(im.height,y+h+pad))).convert('L'),cutoff=1)
 trial,t=tsv(crop,8);sec+=t
 trial=[a for a in trial if a['level']=='5' and a['text'].strip()]
 if len(trial)!=1:continue
 a=trial[0];confidence=float(a['conf']);ratio=int(a['width'])/w
 if confidence>=86 and confidence>float(r['conf'])+20 and .65<ratio<1.5 and any(c.isalpha() for c in a['text']):
  changes.append([r['text'],a['text']]);r['text']=a['text']
auto=evaluate('auto_region_low_conf',[tokens(rows,bbox(b)) for _,b,_ in zones],sec)
auto.update(attempts=attempted,changes=changes,production=False)
out.append(auto)
report=dict(engine=subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],language='eng',source='user-provided screenshot crop, manually transcribed subset, not original PDF',peak_child_rss_kib=resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss,results=out)
print(json.dumps(report,indent=2))
