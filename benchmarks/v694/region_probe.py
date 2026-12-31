"""Desktop Tesseract inference, never Android or ML Kit. Automatic candidate
regions derived from baseline OCR boxes; reference transcription only scores."""
import csv, io, json, re, subprocess, time
from pathlib import Path
from PIL import Image, ImageOps
root=Path(__file__).resolve().parents[2]
im=Image.open(root/'benchmarks/v688/registration.png').convert('RGB')
zones=[((29,67,156,104),'REGISTRATION FORM'),((30,194,105,407),"FULL NAME ADDRESS ZIP CODE CITY COUNTRY PLACE OF BIRTH MARITAL STATUS REGION MOTHER'S NAME FATHER'S NAME NATIONALITY ID NUMBER TIN NUMBER OTHER ID"),((30,441,72,484),'STATE ZIP-CODE PHONE')]
def norm(t):return ' '.join(re.findall(r'[A-Z0-9]+',t.upper()))
def edit(a,b):
 d=list(range(len(b)+1))
 for i,x in enumerate(a,1):
  n=[i]
  for j,y in enumerate(b,1):n.append(min(n[-1]+1,d[j]+1,d[j-1]+(x!=y)))
  d=n
 return d[-1]
def run(image,psm):
 bio=io.BytesIO();image.save(bio,format='PNG');st=time.perf_counter()
 p=subprocess.run(['tesseract','stdin','stdout','-l','eng','--psm',str(psm),'tsv'],input=bio.getvalue(),capture_output=True,check=True)
 rows=[]
 for r in csv.DictReader(io.StringIO(p.stdout.decode()),delimiter='\t'):
  if r['level']=='5' and r['text'].strip():
   x,y,w,h=map(int,[r['left'],r['top'],r['width'],r['height']])
   rows.append(dict(text=r['text'],box=(x,y,x+w,y+h),conf=float(r['conf']),line=tuple(r[k] for k in ('block_num','par_num','line_num'))))
 return rows,time.perf_counter()-st
def score(rows,sec):
 ce=we=nc=nw=0
 for b,t in zones:
  b=tuple(round(v*(im.width/453 if i%2==0 else im.height/640)) for i,v in enumerate(b))
  sub=[r for r in rows if b[0]<=(r['box'][0]+r['box'][2])/2<=b[2] and b[1]<=(r['box'][1]+r['box'][3])/2<=b[3]]
  a=norm(t);v=norm(' '.join(r['text'] for r in sub));ce+=edit(a,v);we+=edit(a.split(),v.split());nc+=len(a);nw+=len(a.split())
 return dict(CER=round(ce/nc,4),WER=round(we/nw,4),seconds=round(sec,3))
base,sec=run(im,3)
candidate=[dict(r) for r in base];elapsed=sec;attempted=accepted=0;regions=[];area=0
def protected(t):return not t.strip() or any(c.isdigit() for c in t) or '@' in t
def overlap(a,b):return max(0,min(a[2],b[2])-max(a[0],b[0]))*max(0,min(a[3],b[3])-max(a[1],b[1]))
def size(b):return (b[2]-b[0])*(b[3]-b[1])
for i,r in sorted(enumerate(base),key=lambda p:p[1]['conf']):
 if attempted>=8:break
 if not 0<=r['conf']<68 or protected(r['text']):continue
 l,t,rr,bb=r['box'];pad=max(3, __import__('math').ceil((bb-t)*.25))
 box=(max(0,l-pad),max(0,t-pad),min(im.width,rr+pad),min(im.height,bb+pad))
 if any(overlap(box,b)>0 for b in regions) or area+size(box)>im.width*im.height/4:continue
 regions.append(box);area+=size(box);l,t,rr,bb=box
 scale=2 if bb-t<100 and rr-l<1500 else 1
 crop=im.crop(box).resize(((rr-l)*scale,(bb-t)*scale),Image.Resampling.BILINEAR)
 out,spent=run(crop,7);elapsed+=spent;attempted+=1
 for new in out:
  if protected(new['text']) or new['conf']<90 or new['conf']<r['conf']+22:continue
  x,y,a,b=new['box'];mapped=(l+x/scale,t+y/scale,l+a/scale,t+b/scale)
  if overlap(r['box'],mapped)<.65*max(size(r['box']),size(mapped)):continue
  if sum(overlap(o['box'],mapped)>.2*size(mapped) for o in base)!=1:continue
  if candidate[i]['text']!=new['text']:accepted+=1
  candidate[i]['text']=new['text'];break
print(json.dumps(dict(engine=subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],language='eng',source='actual user screenshot crop; three manually transcribed scoring zones',baseline=score(base,sec),regional_trial=score(candidate,elapsed),attempts=attempted,accepted=accepted,production=False,limitation='Desktop Tesseract for both passes; not ML Kit, not Android; no claim of improvement.'),indent=2))
