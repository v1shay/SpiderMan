"""Restore gameplay links and offline atlas from the V2 archive."""
from find_move import dbopen,terms,Path,json
import gzip,hashlib,os,re,shutil,sys,tempfile
from urllib.parse import quote
HERE=Path(__file__).resolve().parent
def install(root,dest):
    if dest.exists(): raise SystemExit(f'Existing view left intact at {dest}')
    dest.parent.mkdir(parents=True,exist_ok=True)
    temp=Path(tempfile.mkdtemp(dir=dest.parent))
    data=[]
    try:
        db=dbopen()
        with gzip.open(HERE.parent/'index.jsonl.gz','rt',encoding='utf8') as poses:
            for (doc,),line in zip(db.execute('select data from clips order by id'),poses,strict=True):
                a=json.loads(doc)
                r=json.loads(line)
                src=root/a['file']
                if r['id']!=a['id'] or hashlib.sha256(src.read_bytes()).hexdigest()!=a['sha256']:
                    raise ValueError(src)
                name=re.sub(r'[/:\\]','-',a['name']+' - '+a['rig'])[:130]
                for route in [a['path']]+a['also']:
                    link=temp/route/(a['id']+' - '+name+src.suffix)
                    link.parent.mkdir(parents=True,exist_ok=True)
                    link.symlink_to(os.path.relpath(src,link.parent))
                u={j:v for j,v in a.items() if j not in 'file stroke kinematics prior prior_caveat sha256 source_name'.split()}
                speed=' → '.join(str(a['kinematics'][x]['speed']) for x in ['entry','exit'])
                u.update(strip=r['strip'],root=r['group'].split('/')[0],travel=a['kinematics']['travel'],
                         times='–'.join(map(str,a['stroke'].get('window',[]))),safe='safe' in terms(a),
                         speed=speed if a['pace']!='unknown' else 'speed unavailable',url=quote(os.path.relpath(src,temp)))
                data.append(u)
        payload=json.dumps(data,separators=(',',':'),ensure_ascii=False).replace('<','\\u003c')
        html=(HERE/'atlas.html.in').read_text(encoding='utf8').replace('__DATA__',payload)
        (temp/'index.html').write_text(html,encoding='utf8')
        temp.rename(dest)
    finally:
        if temp.exists():shutil.rmtree(temp)
    print(dest)
if __name__=='__main__':
    root=Path(sys.argv[1]).resolve()
    install(root,root/'By gameplay/Non-Mixamo')
