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
base,sec=run(im,3);sparse,secs=run(im,11)
# Retry low-confidence lines, not hardcoded labels. Only accept equal word
# count, sufficient confidence margin and roughly overlapping coordinates.
groups={}
for i,r in enumerate(base):groups.setdefault(r['line'],[]).append((i,r))
candidate=[dict(r) for r in base];elapsed=sec;attempted=accepted=0
for group in sorted(groups.values(),key=lambda g:sum(r['conf'] for _,r in g)/len(g)):
 if attempted>=12:break
 if not 2<=len(group)<=12 or min(r['conf'] for _,r in group)>=65:continue
 l=min(r['box'][0] for _,r in group);t=min(r['box'][1] for _,r in group);rr=max(r['box'][2] for _,r in group);bb=max(r['box'][3] for _,r in group)
 pad=max(2,(bb-t)//6);l=max(0,l-pad);t=max(0,t-pad);rr=min(im.width,rr+pad);bb=min(im.height,bb+pad)
 crop=ImageOps.autocontrast(im.crop((l,t,rr,bb)).convert('L'),cutoff=1).resize(((rr-l)*2,(bb-t)*2),Image.Resampling.LANCZOS)
 out,spent=run(crop,7);elapsed+=spent;attempted+=1
 if len(out)!=len(group):continue
 for (i,old),new in zip(group,out):
  if old['conf']>=65 or new['conf']<85 or new['conf']<old['conf']+20:continue
  x,y,a,b=new['box'];mapped=(l+x/2,t+y/2,l+a/2,t+b/2)
  o=old['box'];inter=max(0,min(o[2],mapped[2])-max(o[0],mapped[0]))*max(0,min(o[3],mapped[3])-max(o[1],mapped[1]))
  if inter<.6*(o[2]-o[0])*(o[3]-o[1]):continue
  candidate[i]['text']=new['text'];accepted+=1
print(json.dumps(dict(engine=subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],language='eng',source='actual user screenshot crop; three manually transcribed scoring zones',baseline_psm3=score(base,sec),baseline_psm11=score(sparse,secs),regional_line_trial=score(candidate,elapsed),attempts=attempted,accepted=accepted,production=False),indent=2))
