"""Desktop PDF object rewrite probe (PyMuPDF/Pillow, NOT Android PDFBox).
Tests the fixture's previously excluded known sRGB JPEGs with the same profile
thresholds. Keeps PDF dictionaries/ICC, text and drawing operators; reports
render similarity. Does not claim Android runtime validation.
Usage: python benchmarks/v702/pdf_probe.py OUTPUT_DIRECTORY
"""
import io, hashlib, json, pathlib, sys, time
import fitz
from PIL import Image, ImageCms
import numpy as np
ROOT=pathlib.Path(__file__).resolve().parents[2]
SOURCE=ROOT/'tests/fixtures/Tospik-v42-sikistirma.pdf'
OUT=pathlib.Path(sys.argv[1]); OUT.mkdir(parents=True,exist_ok=True)
profiles={'low':(2400,88),'medium':(1800,74),'high':(1300,55),'custom':(1000,50)}
known={'eddaf344b5edea13269e0d20055f335610e5e0b6e33e6e536f2701bc18c5f7d5','0a8a33aea66a6f154a5642ebe168ef287e73265d9f7b51c42a45e6eedbacda7a','92ee9b685eeaa2e4486e84f0a64c5d7bba07da8e777e9f3a021753d0a067d26c'}
def render(p):
    z=p.get_pixmap(matrix=fitz.Matrix(1,1),alpha=False)
    return np.frombuffer(z.samples,dtype=np.uint8).reshape(z.height,z.width,z.n)
def fingerprint(p):
    return (p.get_text(),p.get_drawings(),p.get_links(),tuple(p.rect))
source_hash=hashlib.sha256(SOURCE.read_bytes()).hexdigest()
results=[]
with fitz.open(SOURCE) as src:
    original=[fingerprint(p) for p in src]
    for level,(side,quality) in profiles.items():
        start=time.perf_counter();changed=0;icc_hashes=set();target=OUT/f'{level}.pdf'
        with fitz.open(SOURCE) as doc:
            imgs={i[0]:i for p in doc for i in p.get_images(full=True)}
            for x,i in imgs.items():
                if i[8]!='DCTDecode' or i[5]!='ICCBased' or i[1]!=0:continue
                typ,ref=doc.xref_get_key(x,'ColorSpace')
                if typ!='xref':continue
                cs=doc.xref_object(int(ref.split()[0]))
                import re
                match=re.search(r'/ICCBased\s+(\d+)\s+0\s+R',cs)
                if not match:continue
                profile=doc.xref_stream(int(match.group(1)))
                digest=hashlib.sha256(profile).hexdigest()
                if digest not in known:continue
                icc_hashes.add(digest)
                raw=doc.xref_stream_raw(x)
                image=Image.open(io.BytesIO(raw)).convert('RGB')
                image.thumbnail((side,side),Image.Resampling.LANCZOS)
                buf=io.BytesIO();image.save(buf,'JPEG',quality=quality)
                if len(buf.getvalue())+256>=len(raw):continue
                # This desktop adapter replaces the encoded stream in-place;
                # Android uses PDFBox JPEGFactory and resource replacement.
                doc.update_stream(x,buf.getvalue(),compress=False)
                doc.xref_set_key(x,'Filter','/DCTDecode')
                doc.xref_set_key(x,'Width',str(image.width));doc.xref_set_key(x,'Height',str(image.height))
                changed+=1
            doc.save(target,garbage=4,deflate=True)
        with fitz.open(target) as dst:
            assert len(dst)==len(src) and [fingerprint(p) for p in dst]==original
            for p in dst:
                for i in p.get_images(full=True):assert i[5]=='ICCBased'
            psnr=[]
            for a,b in zip(src,dst):
                m=np.mean((render(a).astype('float32')-render(b).astype('float32'))**2)
                psnr.append(round(float(10*np.log10(255**2/max(m,1e-10))),2))
        results.append(dict(level=level,side=side,quality=quality,original_bytes=SOURCE.stat().st_size,output_bytes=target.stat().st_size,changed=changed,icc_sha256=sorted(icc_hashes),pages=len(src),text_vectors_links_page_boxes_equal=True,render_psnr_db=psnr,seconds=round(time.perf_counter()-start,3)))
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==source_hash
assert all(r['changed']==4 and r['output_bytes']<r['original_bytes'] for r in results)
print(json.dumps(dict(environment='desktop PyMuPDF/Pillow adapter; not Android PDFBox',fixture=SOURCE.name,source_sha256=source_hash,results=results),indent=2))
