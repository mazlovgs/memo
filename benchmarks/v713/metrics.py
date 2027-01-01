"""Deterministic local text error metrics. No correction or case folding."""
from pathlib import Path
import hashlib, unicodedata
def digest(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def normalize(s):return ' '.join(unicodedata.normalize('NFC',s).split())
def distance(a,b):
    row=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        nex=[i]
        for j,y in enumerate(b,1):nex.append(min(nex[-1]+1,row[j]+1,row[j-1]+(x!=y)))
        row=nex
    return row[-1]
def score(truth,text):
    a,b=normalize(truth),normalize(text)
    if len(a)*len(b)>20_000_000:raise ValueError("benchmark text comparison exceeds local work limit")
    n=distance(a,b);m=distance(a.split(),b.split());return {'characters':len(a),'words':len(a.split()),'char_errors':n,'word_errors':m,'CER':n/max(1,len(a)),'WER':m/max(1,len(a.split()))}
