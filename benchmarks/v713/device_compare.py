#!/usr/bin/env python3
"""Score operator-recorded same-device OCR trials. No cloud requests or rankings.
Input files stay local; output contains metrics and metadata, not OCR text.
Only trials recorded against the identical fixture hash are accepted. This
verifies corpus identity, not that an operator actually used the reported app.
"""
from pathlib import Path
import argparse, json, math, statistics
from metrics import digest, score
FIELDS=('app','app_version','device','os','network','profile','fixture','run_id','input_sha256','status')
STATUSES={'ok','error','timeout','unsupported'}
NETWORKS={'offline','online'}
def local_file(root,name,max_bytes):
    if not isinstance(name,str) or not name:raise ValueError('missing local file')
    path=(root/name).resolve()
    if not path.is_relative_to(root.resolve()) or not path.is_file() or path.stat().st_size>max_bytes:raise ValueError('invalid local file')
    return path
def compare(manifest_path,measurements_path):
    root=manifest_path.resolve().parent;manifest=json.loads(manifest_path.read_text(encoding='utf-8'));fixtures={}
    for c in manifest['fixtures']:
        if c['id'] in fixtures:raise ValueError('duplicate fixture')
        image=local_file(root,c['image'],50_000_000);truth=local_file(root,c['truth'],100_000)
        if digest(image)!=c['sha256'] or digest(truth)!=c['truth_sha256']:raise ValueError('corpus hash mismatch')
        fixtures[c['id']]=(c,truth.read_text(encoding='utf-8'))
    values=json.loads(measurements_path.read_text(encoding='utf-8'));records=[];seen=set()
    if not isinstance(values,list):raise ValueError('measurements must be an array')
    for r in values:
        if not isinstance(r,dict) or any(not isinstance(r.get(k),str) or not r[k].strip() or len(r[k])>240 for k in FIELDS):raise ValueError('missing trial metadata')
        if r['network'] not in NETWORKS or r['status'] not in STATUSES or r['fixture'] not in fixtures:raise ValueError('invalid trial classification')
        key=tuple(r[k] for k in FIELDS[:8]);
        if key in seen:raise ValueError('duplicate trial')
        seen.add(key)
        c,truth=fixtures[r['fixture']]
        if r['input_sha256']!=c['sha256']:raise ValueError('input hash differs')
        seconds=r.get('duration_seconds')
        if seconds is not None and (isinstance(seconds,bool) or not isinstance(seconds,(int,float)) or not math.isfinite(seconds) or seconds<0):raise ValueError('invalid duration')
        row={k:r[k] for k in FIELDS};row['duration_seconds']=seconds;row['language']=c.get('language');row['layout']=c.get('layout')
        if r['status']=='ok':
            output=local_file(measurements_path.resolve().parent,r.get('text_file'),20_000).read_text(encoding='utf-8')
            row.update(score(truth,output))
        records.append(row)
    groups={}
    for r in records:groups.setdefault(tuple(r[k] for k in FIELDS[:6]),[]).append(r)
    summaries=[]
    for key,rs in sorted(groups.items()):
        ok=[r for r in rs if r['status']=='ok'];times=sorted(r['duration_seconds'] for r in ok if r['duration_seconds'] is not None);chars=sum(r['characters'] for r in ok);words=sum(r['words'] for r in ok)
        summaries.append({**dict(zip(FIELDS[:6],key)),'trials':len(rs),'successful':len(ok),'failures':{s:sum(r['status']==s for r in rs) for s in STATUSES if s!='ok'},'fixtures_attempted':sorted({r['fixture'] for r in rs}),'fixtures_successful':sorted({r['fixture'] for r in ok}),'CER_success_only':sum(r['char_errors'] for r in ok)/chars if chars else None,'WER_success_only':sum(r['word_errors'] for r in ok)/words if words else None,'timed_successes':len(times),'p50_seconds':statistics.median(times) if times else None,'p95_seconds_nearest_rank':times[math.ceil(.95*len(times))-1] if times else None})
    return {'scope':'operator-recorded device trials; compare only identical device, OS, input hashes, network and equivalent profiles; no cross-coverage ranking; errors/timeouts/unsupported remain in the denominator of completion rates','records':records,'summary':summaries}
def main():
    p=argparse.ArgumentParser();p.add_argument('manifest',type=Path);p.add_argument('measurements',type=Path);p.add_argument('--output',type=Path,required=True);a=p.parse_args();a.output.write_text(json.dumps(compare(a.manifest,a.measurements),ensure_ascii=False,indent=2),encoding='utf-8')
if __name__=='__main__':main()
