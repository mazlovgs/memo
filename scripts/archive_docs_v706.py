"""Conservative root-document migration. Preview by default; no source deletion."""
import argparse, hashlib, re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
PAT=re.compile(r'^(?:TospikPDF-)?V(\d+(?:\.\d+){1,3})-.*\.(?:md|txt)$',re.I)

def plan(root):
    candidates=[]
    for p in root.iterdir():
        m=PAT.fullmatch(p.name)
        if p.is_file() and not p.is_symlink() and m and tuple(map(int,m[1].split('.')))<(7,0,5): candidates.append(p)
    # Conservative: retain anything named explicitly in other project text files.
    refs=set()
    for p in root.rglob('*'):
        if not p.is_file() or p.is_symlink() or any(x in ('.git','.dart_tool','build','archive','__pycache__') for x in p.relative_to(root).parts):continue
        if p.suffix.lower() not in ('.md','.txt','.py','.sh','.yaml','.yml','.dart','.kt','.java','.json','.xml','.gradle','.ps1','.properties','.kts'):continue
        try: text=p.read_text(encoding='utf-8')
        except (UnicodeError,OSError):continue
        for c in candidates:
            if c!=p and c.name.casefold() in text.casefold():refs.add(c.name)
    return sorted(c for c in candidates if c.name not in refs and not (root/'docs/archive'/c.name).exists())

def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--apply',action='store_true');args=parser.parse_args()
    files=plan(ROOT);print(f'{len(files)} documents eligible; '+('MOVE' if args.apply else 'PREVIEW ONLY'))
    for p in files:
        dst=ROOT/'docs/archive'/p.name;print(f'{p.name} -> docs/archive/{p.name}')
        if args.apply:
            dst.parent.mkdir(parents=True,exist_ok=True)
            if dst.exists():raise FileExistsError(dst)
            digest=hashlib.sha256(p.read_bytes()).digest();p.rename(dst)
            if hashlib.sha256(dst.read_bytes()).digest()!=digest:raise IOError('Verify moved file: '+str(dst))
if __name__=='__main__':main()
