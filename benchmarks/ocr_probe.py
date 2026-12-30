"""Desktop Tesseract diagnostic; not Android motor ranking."""
import subprocess,time,re,json
from pathlib import Path
from PIL import Image,ImageOps,ImageFilter
p=Path(__file__).parent
labels=['REGISTRATION','FORM','STREET NAME','CITY NAME','PHONE NUMBER','E-MAIL ADDRESS','WEBSITE','PERSONAL INFORMATION','FULL NAME','ADDRESS','ZIP CODE','CITY','COUNTRY','PLACE OF BIRTH','MARITAL STATUS','REGION',"MOTHER'S NAME","FATHER'S NAME",'NATIONALITY','ID NUMBER','TIN NUMBER','OTHER ID','GENDER','DATE OF BIRTH','RESIDENCE STATUS','PRESENT ADDRESS','PERMANENT ADDRESS']
import tempfile
results=[]
with tempfile.TemporaryDirectory() as d:
 im=Image.open(p/'registration-reference.png').convert('L')
 for scale in (1,3):
  for mode in (3,6,11):
   image=ImageOps.autocontrast(im.resize((im.width*scale,im.height*scale),Image.Resampling.LANCZOS)); f=Path(d)/'input.png';image.save(f)
   start=time.monotonic(); out=subprocess.check_output(['tesseract',str(f),'stdout','-l','eng','--psm',str(mode)],stderr=subprocess.DEVNULL,text=True,timeout=30)
   norm=lambda s:re.sub(r'[^A-Z0-9]','',s.upper())
   hits=[x for x in labels if norm(x) in norm(out)]
   results.append(dict(scale=scale,psm=mode,seconds=round(time.monotonic()-start,3),label_hits=len(hits),label_total=len(labels),missing=[x for x in labels if x not in hits]))
print(json.dumps(results,indent=2))
