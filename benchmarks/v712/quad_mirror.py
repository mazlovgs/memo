import cv2 as c,numpy as np,time,json
from pathlib import Path
# Desktop mirror of ContourCountV711; does not execute Android Kotlin.
def detect(img,sample,region,quad=None):
 h,w=img.shape[:2];sw,sh=sample;areaRef=sw*sh;small=min(sw,sh);large=max(sw,sh);g=c.cvtColor(img,c.COLOR_BGR2GRAY); C=[]; start=time.perf_counter();limited=False
 for src in [g,c.createCLAHE(clipLimit=2.5,tileGridSize=(8,8)).apply(g)]:
  src=c.GaussianBlur(src,(3,3),0); masks=[]
  for lo in [6,12,22,32,45]:
   e=c.Canny(src,lo,lo*2.7);masks.extend([e,c.morphologyEx(e,c.MORPH_CLOSE,np.ones((3,3),np.uint8))])
  for bs in [15,25,39,55]:
   for offset in [2,5,9]:
    t=c.adaptiveThreshold(src,255,c.ADAPTIVE_THRESH_GAUSSIAN_C,c.THRESH_BINARY_INV,bs,offset);masks.extend([t,255-t])
  for mask in masks:
   if time.perf_counter()-start>7:limited=True;break
   cs,_=c.findContours(mask,c.RETR_LIST,c.CHAIN_APPROX_SIMPLE)
   for ct in cs:
    area=c.contourArea(ct)
    if not areaRef*.20<=area<=areaRef*2.8:continue
    (x,y),(a,b),ang=c.minAreaRect(ct)
    if not(region[0]<=x<=region[2] and region[1]<=y<=region[3]):continue
    if quad is not None and c.pointPolygonTest(np.asarray(quad,np.float32),(float(x),float(y)),False)<0:continue
    if min(a,b)<small*.48 or min(a,b)>small*1.8 or max(a,b)<large*.55 or max(a,b)>large*1.65:continue
    ext=area/(a*b);hull=c.contourArea(c.convexHull(ct));solid=area/hull if hull else 0
    if ext<.57 or solid<.8:continue
    score=ext+solid*.4-abs(np.log(a*b/areaRef))*.2
    if len(C)<12000:C.append((score,x,y,a,b))
    else:limited=True;break
 C.sort(key=lambda v:-v[0]);N=[]
 for v in C:
  if any(np.hypot(v[1]-a[1],v[2]-a[2])<max(small*.60,min(v[3],v[4],a[3],a[4])*.65) for a in N):continue
  if len(N)>=500:limited=True;break
  N.append(v)
 return [(v[1],v[2]) for v in N],round((time.perf_counter()-start)*1000,1),limited

def evaluate(pts,truth,tolerance=14):
 pairs=sorted((np.hypot(p[0]-t[0],p[1]-t[1]),i,j) for i,p in enumerate(pts) for j,t in enumerate(truth));a=set();b=set()
 for d,i,j in pairs:
  if d<=tolerance and i not in a and j not in b:a.add(i);b.add(j)
 return dict(candidates=len(pts),tp=len(a),fp=len(pts)-len(a),fn=len(truth)-len(b))

def synthetic():
 im=np.full((420,620,3),75,np.uint8);truth=[]
 for j in range(4):
  for i in range(5):
   x=65+i*90;y=70+j*85;truth.append((x,y));c.rectangle(im,(x-25,y-22),(x+25,y+22),(25,25,25),-1);c.rectangle(im,(x-25,y-22),(x+25,y+22),(160,160,160),2);c.putText(im,chr(65+len(truth)-1),(x-8,y+7),c.FONT_HERSHEY_SIMPLEX,.65,(230,230,230),2)
 pts,ms,limited=detect(im,(50,44),(25,30,490,365));r=evaluate(pts,truth);r.update(ms=ms,limited=limited,case='synthetic_20');return r

# Known synthetic targets inside a slanted ROI; identical distractors in its bounding box.
def asymmetric():
 im=np.full((420,620,3),75,np.uint8)
 quad=np.array([[150,40],[570,40],[470,380],[50,380]],np.float32)
 inside=[(x,y) for y in (90,175,260,345) for x in (100,200,300,400,500) if c.pointPolygonTest(quad,(float(x),float(y)),True)>28]
 outside=[(x,y) for x,y in [(80,90),(530,345)] if c.pointPolygonTest(quad,(float(x),float(y)),True)<-28]
 for k,(x,y) in enumerate(inside+outside):
  c.rectangle(im,(x-24,y-20),(x+24,y+20),(25,25,25),-1);c.rectangle(im,(x-24,y-20),(x+24,y+20),(160,160,160),2);c.putText(im,chr(65+k),(x-8,y+7),c.FONT_HERSHEY_SIMPLEX,.65,(230,230,230),2)
 bbox=(50,40,570,380);a,t1,l1=detect(im,(48,40),bbox);b,t2,l2=detect(im,(48,40),bbox,quad)
 return dict(reference=len(inside),distractors=len(outside),rectangle=dict(evaluate(a,inside),ms=t1,limited=l1),quad=dict(evaluate(b,inside),ms=t2,limited=l2),description='Desktop mirror; same contour thresholds; polygon center gate before NMS; synthetic only')
if __name__=='__main__':
 c.setNumThreads(1)
 print(json.dumps(asymmetric(),indent=2))
