"""Run actual pinned ONNX weights on a generated, unruled table; export detections
for the exact Java cell reconstruction and XLSX writer regression."""
import sys
import numpy as np
import onnxruntime as ort
from PIL import Image, ImageDraw, ImageFont
im=Image.new("RGB",(800,400),"white")
d=ImageDraw.Draw(im)
font=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",25)
words=[]
for i,row in enumerate([("Product","Qty","Total"),("Apples","2","3.20"),("Bread","1","2.50"),("Milk","4","7.00"),("Rice","1","4.90")]):
    for j,value in enumerate(row):
        xy=(20+j*255,25+i*75)
        d.text(xy,value,fill="black",font=font)
        l,t,r,b=d.textbbox(xy,value,font=font)
        words.append(("W",value,l,t,r-l,b-t))
x=np.asarray(im).astype(np.float32)/255
x=(x-np.array([.485,.456,.406],dtype=np.float32))/np.array([.229,.224,.225],dtype=np.float32)
opts=ort.SessionOptions()
opts.intra_op_num_threads=2
opts.inter_op_num_threads=1
session=ort.InferenceSession(sys.argv[1],sess_options=opts,providers=["CPUExecutionProvider"])
assert [(i.name,i.type) for i in session.get_inputs()]==[("pixel_values","tensor(float)")]
logits,boxes=session.run(["logits","pred_boxes"],{"pixel_values":x.transpose(2,0,1)[None]})
assert logits.shape==(1,125,7) and boxes.shape==(1,125,4)
assert np.isfinite(logits).all() and np.isfinite(boxes).all()
with open(sys.argv[2],"w") as out:
    for row,box in zip(logits[0],boxes[0]):
        kind=int(row.argmax())
        score=float(1/np.exp(row-row[kind]).sum())
        if kind==6 or score<.70:continue
        cx,cy,w,h=map(float,box)
        coords=(max(0,(cx-w/2)*800),max(0,(cy-h/2)*400),min(800,(cx+w/2)*800),min(400,(cy+h/2)*400))
        print("B",kind,score,*coords,sep="\t",file=out)
    for word in words:print(*word,sep="\t",file=out)
print("Actual pinned ONNX inference PASS")
