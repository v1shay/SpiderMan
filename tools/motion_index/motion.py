"""Query the offline V2 motion catalog, or install a new relative-link view."""
from pathlib import Path
from urllib.parse import quote
from collections import Counter
import csv, json, os, argparse, gzip, hashlib, shutil, tempfile
HERE=Path(__file__).resolve().parent

def records():
    with gzip.open(HERE/'index.jsonl.gz','rt',encoding='utf8') as f:
        for line in f:
            yield json.loads(line)

def flatten(r):
    keys='id group family cluster sequence name rig collection state seconds v2 tags file source sha256 link observation v2_review inspection caveat'.split()
    d={k:r[k] for k in keys}
    for k in 'travel vertical shape turn start end displacement hip_range foot_max hand_max samples peak_step'.split():
        d[k]=r['metrics'][k]
    d['focus_kind']='Selected strike' if 'strike' in r['metrics'] else 'Largest scored stroke'
    for k in 'limb arc plane height start time delta'.split():
        d['focus_'+k]=r['focus'].get(k,'')
    d['neighbors']=' '.join(x['id'] for x in r['neighbors'])
    d['top_tracks']=json.dumps(r['top_tracks'],ensure_ascii=False)
    return d

def export_csv(rows,dest):
    with open(dest,'w',encoding='utf-8-sig',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(flatten(rows[0])))
        w.writeheader()
        w.writerows(map(flatten,rows))

def browser(rows,root,dest):
    brief=[]
    for r in rows:
        item={k:r[k] for k in 'id group family cluster sequence name rig collection state seconds v2 tags file observation inspection caveat focus neighbors strip v2_review'.split()}
        item['path']=quote(os.path.relpath(root/r['file'],dest.parent))
        item.update({k:r['metrics'][k] for k in 'shape travel vertical turn start end displacement'.split()})
        item['selected']='strike' in r['metrics']
        brief.append(item)
    payload=json.dumps(brief,separators=(',',':'),ensure_ascii=False).replace('<','\\u003c')
    dest.write_text((HERE/'template.html').read_text(encoding='utf8').replace('/*DATA*/',payload),encoding='utf8')

def install(rows,root):
    dest=root/'By micro motion'/'Non-Mixamo'
    if dest.exists(): raise SystemExit(f'Existing view left intact at {dest}')
    if not (root/'By origin/Non-Mixamo/Catalog.csv').is_file():raise SystemExit('Expected the V2 Animations directory')
    dest.parent.mkdir(exist_ok=True)
    temp=Path(tempfile.mkdtemp(dir=dest.parent))
    try:
        for r in rows:
            src=root/r['file']
            if hashlib.sha256(src.read_bytes()).hexdigest()!=r['sha256']:raise ValueError(src)
            link=temp/r['link']
            link.parent.mkdir(exist_ok=True,parents=True)
            link.symlink_to(os.path.relpath(src,link.parent))
            assert link.samefile(src)
        export_csv(rows,temp/'Catalog.csv')
        browser(rows,root,temp/'index.html')
        shutil.copyfile(HERE/'README.md',temp/'README.md')
        temp.rename(dest)
    finally:
        if temp.exists():shutil.rmtree(temp)
    print(dest)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('terms',nargs='*')
    p.add_argument('--install',type=Path,metavar='ANIMATIONS')
    p.add_argument('--near',metavar='ID')
    p.add_argument('--family',metavar='ID')
    p.add_argument('--sequence',metavar='ID')
    p.add_argument('--json',action='store_true')
    p.add_argument('--groups',action='store_true')
    p.add_argument('--poses',action='store_true')
    args=p.parse_args()
    rows=list(records())
    if args.install:return install(rows,args.install.resolve())
    index={r['id']:r for r in rows}
    for key in ('near','family','sequence'):
        arg=getattr(args,key)
        if not arg:continue
        if arg.upper() not in index:p.error('Expected an N-number such as N0555')
        seed=index[arg.upper()]
        if key=='near':rows=[index[x['id']] for x in seed['neighbors']]
        else:rows=[r for r in rows if r[key]==seed[key]]
    matches=[]
    for r in rows:
        if r['state']=='Pose' and not args.poses:continue
        text=' '.join(str(r[k]) for k in 'id group family cluster sequence name rig collection observation'.split()).lower()
        if all(t.lower() in text for t in args.terms):matches.append(r)
    if args.groups:
        for group,n in sorted(Counter(r['group'] for r in matches).items()):print(n,group,sep='\t')
    else:
        for r in matches:
            if args.json:print(json.dumps({k:v for k,v in r.items() if k!='strip'},ensure_ascii=False))
            else:print(r['id'],r['family'],r['group'],r['file'],sep='\t')

if __name__=='__main__':main()
