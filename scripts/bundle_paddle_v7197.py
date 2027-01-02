#!/usr/bin/env python3
"""Pin model bytes, verify model metadata and actual CPU inference before bundling.
No documents are sent to a service. Called on the GitHub build runner only."""
import hashlib, json, os, shutil, subprocess, sys
from pathlib import Path
import numpy as np
import onnxruntime as ort
from PIL import Image

URL = 'https://www.modelscope.cn/models/RapidAI/RapidOCR/resolve/v3.10.0/onnx/PP-OCRv5/rec/latin_PP-OCRv5_rec_mobile.onnx'
SHA = 'b20bd37c168a570f583afbc8cd7925603890efbcdc000a59e22c269d160b5f5a'
repo = Path(__file__).resolve().parents[1]
main = Path(sys.argv[1])
work = Path(os.environ.get('RUNNER_TEMP','/tmp'))/'tospik-paddle-v7197'
work.mkdir(parents=True,exist_ok=True)
model = work/'latin_rec.onnx'
# No model or dictionary gets packaged until the checksum and actual inference pass.
if not model.exists() or hashlib.sha256(model.read_bytes()).hexdigest()!=SHA:
    tmp=work/'latin_rec.part'
    subprocess.run(['curl','--fail','--location','--retry','2','--connect-timeout','15','--max-time','90',URL,'-o',str(tmp)],check=True)
    assert hashlib.sha256(tmp.read_bytes()).hexdigest()==SHA, 'model SHA-256 mismatch'
    tmp.replace(model)
assert 100000<=model.stat().st_size<=20000000
opts=ort.SessionOptions(); opts.intra_op_num_threads=2; opts.inter_op_num_threads=1
session=ort.InferenceSession(str(model),sess_options=opts,providers=['CPUExecutionProvider'])
assert len(session.get_inputs())==1
inp=session.get_inputs()[0]
assert inp.type=='tensor(float)' and len(inp.shape)==4
assert all(not isinstance(d,int) or d==expected for d,expected in zip(inp.shape,(1,3,48,320))), inp.shape
labels=session.get_modelmeta().custom_metadata_map['character'].splitlines()
assert len(labels)>100 and all(labels), 'unexpected dictionary'
# Same BGR normalization, zero padding and greedy CTC as Android.
def infer(crop):
    rw=min(320,max(1,int(np.ceil(48*crop.width/crop.height))))
    img=np.asarray(crop.convert('RGB').resize((rw,48),Image.Resampling.BILINEAR),dtype=np.float32)[:,:,::-1]
    x=np.zeros((1,3,48,320),dtype=np.float32); x[0,:,:,:rw]=(img/127.5-1).transpose(2,0,1)
    y=session.run(None,{inp.name:x})[0]
    assert y.ndim==3 and y.shape[0]==1 and 0<y.shape[1]<=512
    assert np.isfinite(y).all() and (y>=0).all() and (y<=1.00001).all() and np.max(np.abs(y.sum(axis=-1)-1))<=.05
    return y[0]
# Actual, independent crops from the project's registration benchmark.
source=Image.open(repo/'benchmarks/v688/registration.png')
import csv
with (repo/'benchmarks/v688/paddle-form.tsv').open(encoding='utf-8') as f:
    records=list(csv.DictReader(f,delimiter='\t'))
chosen=[r for r in records if r['text'] in {'REGISTRATION','FORM','COUNTRY','NATIONALITY','GENDER','REGION','OTHER','SINGLE','CITY'} and int(r['width'])/int(r['height'])<=6]
assert len(chosen)>=3,'benchmark crops missing'
readings=[]
for r in chosen:
    l,t,w,h=(int(r[k]) for k in ('left','top','width','height'))
    y=infer(source.crop((max(0,l-2),max(0,t-2),min(source.width,l+w+2),min(source.height,t+h+2))))
    if y.shape[1]==len(labels)+2 and ' ' not in labels: labels.append(' ')
    assert y.shape[1]==len(labels)+1, (y.shape,len(labels))
    text=[]; previous=-1
    for k in y.argmax(axis=1):
        if k and k!=previous:text.append(labels[k-1])
        previous=k
    readings.append({'expected':r['text'],'read':''.join(text)})
correct=sum(x['read']==x['expected'] for x in readings)
print('PP-OCRv5 regional real CPU smoke:',correct,'/',len(readings),json.dumps(readings,ensure_ascii=False))
# Do not ship a recognizer that cannot even read most of these simple words.
assert correct>=max(2,(len(readings)+1)//2),'regional inference accuracy smoke failed'
assert 'Ü' in labels and 'ü' in labels and 'ş' in labels and 'ğ' in labels, 'Latin language coverage missing'
dest=main/'assets/models_v7197'; dest.mkdir(parents=True,exist_ok=True)
shutil.copyfile(model,dest/'latin_rec.onnx')
(dest/'labels.txt').write_text('\n'.join(labels)+'\n',encoding='utf-8')
license_dir=main/'assets/licenses_v681'; license_dir.mkdir(parents=True,exist_ok=True)
shutil.copyfile(repo/'native/paddle_v7197/LICENSE.txt',license_dir/'PP-OCRv5-LICENSE.txt')
shutil.copyfile(repo/'native/paddle_v7197/SOURCES.txt',license_dir/'PP-OCRv5-SOURCES.txt')
print('PP-OCRv5 verified and bundled:',model.stat().st_size,'bytes')
