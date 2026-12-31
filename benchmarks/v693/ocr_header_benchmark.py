"""Desktop actual inference on previous user screenshot crop; not Android.
Manually annotated scoring region, no production routing change."""
import csv, io, json, re, subprocess, time
from pathlib import Path
from PIL import Image, ImageOps
root=Path(__file__).resolve().parents[2]
im=Image.open(root/'benchmarks/v692/alkmene-screen-crop.png').convert('RGB')
box=(200,90,490,590)
reference='MEINER MUND HYGIENE KANN NIEMAND DAS WASSER REICHEN'
def norm(s):return ' '.join(re.findall(r'[A-Z]+',s.upper()))
def edit(a,b):
    d=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        n=[i]
        for j,y in enumerate(b,1):n.append(min(n[-1]+1,d[j]+1,d[j-1]+(x!=y)))
        d=n
    return d[-1]
def run(image,psm,region=None):
    f=io.BytesIO();image.save(f,format='PNG');start=time.perf_counter()
    p=subprocess.run(['tesseract','stdin','stdout','-l','eng','--psm',str(psm),'tsv'],input=f.getvalue(),capture_output=True,check=True,timeout=90)
    elapsed=time.perf_counter()-start
    words=[]
    for r in csv.DictReader(io.StringIO(p.stdout.decode()),delimiter='\t'):
        if r['level']!='5' or not r['text'].strip():continue
        x,y,w,h=map(int,[r['left'],r['top'],r['width'],r['height']])
        if region and not(region[0]<=x+w/2<=region[2] and region[1]<=y+h/2<=region[3]):continue
        words.append((y+h/2,x,r['text']))
    result=norm(' '.join(t for _,_,t in sorted(words)))
    return dict(CER=round(edit(reference,result)/len(reference),4),WER=round(edit(reference.split(),result.split())/len(reference.split()),4),seconds=round(elapsed,3),recognized=result)
crop=ImageOps.autocontrast(im.crop(box).convert('L'),cutoff=1)
print(json.dumps(dict(engine=subprocess.check_output(['tesseract','--version'],text=True).splitlines()[0],language='eng',source='user Alkmene screenshot crop; manually scored eight German uppercase header words',reference=reference,full_psm3=run(im,3,box),full_psm11=run(im,11,box),manual_crop_psm6=run(crop,6),production=False),indent=2))
