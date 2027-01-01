"""Local desktop experiment: Java ImageIO + PyMuPDF, not Android PDFBox.
Usage: python benchmarks/v703/pdf_scan_probe.py SOURCE_PDF PRIVATE_OUTPUT_DIR
Only tests simple single full-page opaque RGB Flate scans. No network access.
Never commit the input, temporary images or the output PDFs to a public repo.
"""
import hashlib,json,pathlib,subprocess,sys,time
import fitz
import numpy as np
ROOT=pathlib.Path(__file__).resolve().parents[2]
SOURCE=pathlib.Path(sys.argv[1]); OUT=pathlib.Path(sys.argv[2]);OUT.mkdir(parents=True,exist_ok=True)
IN=OUT/'input';IN.mkdir(exist_ok=True);JPEG=OUT/'jpeg';CLASSES=OUT/'classes';CLASSES.mkdir(exist_ok=True)
original_hash=hashlib.sha256(SOURCE.read_bytes()).hexdigest()
images={}
with fitz.open(SOURCE) as src:
    for i,p in enumerate(src):
        rows=p.get_images(full=True)
        if len(rows)!=1 or p.get_text().strip() or p.get_drawings() or p.first_annot is not None:continue
        x,smask,w,h,bpc,color,_,_,fmt,_=rows[0]
        if smask or bpc!=8 or color!='DeviceRGB' or fmt!='FlateDecode' or w*h>4_000_000:continue
        places=p.get_image_rects(x)
        if len(places)!=1:continue
        r=places[0];inter=r&p.rect
        if inter.get_area()<.85*p.rect.get_area() or inter.get_area()<.97*r.get_area():continue
        if x in images:continue
        if any(src.xref_get_key(x,key)[0]!='null' for key in ('Mask','SMask','Decode','OC','Alternates','StructParent','F','Intent')):continue
        fitz.Pixmap(src,x).save(IN/f'{x}.png');images[x]=(w,h)
    pages=len(src)
subprocess.run(['javac','-d',str(CLASSES),str(ROOT/'native/ScanCompressionV703.java'),str(ROOT/'tests/V703ScanCompressionTest.java'),str(ROOT/'benchmarks/v703/ScanProbeV703.java')],check=True)
t0=time.perf_counter()
proc=subprocess.run(['java','-Djava.awt.headless=true','-cp',str(CLASSES),'ScanProbeV703',str(IN),str(JPEG)],check=True,text=True,capture_output=True)
metrics={}
for line in proc.stdout.splitlines():
    p=line.split(',')
    if len(p)==8:
        x,level,q,sz,mae,severe,edge,color=p
        metrics[(int(x),level)]={'quality':int(q),'bytes':int(sz),'mae':float(mae),'severe_fraction':float(severe),'edge_retention':float(edge),'color_mae':float(color)}
def fingerprint(p):return (tuple(p.rect),tuple(p.cropbox),tuple(p.mediabox),p.rotation,p.get_text(),p.get_drawings(),p.get_links(),p.read_contents())
def pix(p):
    z=p.get_pixmap(matrix=fitz.Matrix(1,1),alpha=False)
    return np.frombuffer(z.samples,dtype=np.uint8).reshape(z.height,z.width,z.n)
results=[]
with fitz.open(SOURCE) as src:
    original=[fingerprint(p) for p in src]
    for level in ('low','medium','high','custom'):
        path=OUT/f'{level}.pdf';changed=[]
        with fitz.open(SOURCE) as doc:
            for x,(w,h) in images.items():
                file=JPEG/f'{x}-{level}.jpg'
                if not file.exists():continue
                raw=file.read_bytes()
                if len(raw)+256>=len(doc.xref_stream_raw(x)):continue
                doc.update_stream(x,raw,compress=False);doc.xref_set_key(x,'Filter','/DCTDecode');doc.xref_set_key(x,'DecodeParms','null');changed.append(x)
            doc.save(path,garbage=4,deflate=True)
        with fitz.open(path) as dst:
            assert len(dst)==pages and [fingerprint(p) for p in dst]==original
            all_psnr=[]
            for a,b in zip(src,dst):
                ax,bx=pix(a),pix(b);assert ax.shape==bx.shape
                mse=np.mean((ax.astype('float32')-bx.astype('float32'))**2)
                all_psnr.append(float(10*np.log10(255**2/max(mse,1e-10))))
                assert [x[2:4] for x in a.get_images(full=True)]==[x[2:4] for x in b.get_images(full=True)]
        scores=[metrics[(x,level)] for x in changed]
        results.append(dict(level=level,original_bytes=SOURCE.stat().st_size,output_bytes=path.stat().st_size,changed=len(changed),pages=pages,geometry_content_text_links_equal=True,minimum_render_psnr_db=round(min(all_psnr),3),minimum_edge_retention=min((s['edge_retention'] for s in scores),default=None),maximum_mae=max((s['mae'] for s in scores),default=None),maximum_color_mae=max((s['color_mae'] for s in scores),default=None),quality_counts={str(q):sum(s['quality']==q for s in scores) for q in sorted({s['quality'] for s in scores})}))
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==original_hash
print(json.dumps(dict(environment='desktop Java ImageIO + PyMuPDF; not Android PDFBox',source_bytes=SOURCE.stat().st_size,pages=pages,eligible_images=len(images),original_unchanged=True,seconds=round(time.perf_counter()-t0,3),results=results),indent=2))
