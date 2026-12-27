"""Indexed gameplay search. Python standard library only."""
import argparse,sqlite3,json,math
from pathlib import Path
def norm(x):return str(x).casefold().strip().replace(' ','-').replace('_','-')
aliases=dict(kick='kicks',dodge='dodges',jump='jumps',swing='swinging',dive='dives',punch='punch-picks',normal='style:standard',side='lane:side',rising='lift:rising',airborne='state:air',counter='counters',zip='zips',land='landings',run='running',wall='walls',flip='flips',dash='dashes',block='blocks',walk='walking',fall='falls',grapple='grapples',upward='arc:up',downward='arc:down',sweep='sweeps')
def terms(a):
 k=a['kinematics']
 yield a['id']
 if 'strike' in a:
  d=a['strike']
  for key in ('source','lane','lift','style','reach','stroke_direction'):
   yield key+':'+d[key]
  if d['kind']=='punch':yield 'punch-picks'
  if d['kind']!='kick':yield 'punch-pool'
 for p in [a['path']]+a['also']:
  d,b,c=p.split('/',2)
  yield 'branch:'+d;yield 'branch:'+b;yield 'branch:'+d+'/'+b;yield 'branch:'+p;yield c;yield b+'/'+c
 for f in ['direction','state','next','pace','phase','momentum','quality','arc','side','height','family','entry','exit','rig']:
  if a[f]:yield f+':'+a[f]
 for f in ['direction','pace','momentum','phase','family']:yield a[f]
 for f in ['travel','body_travel']:yield f+':'+k[f]
 for w in ['entry','exit']:
  for f in ['vertical','relative','pace']:yield w+'-'+f+':'+k[w][f]
 for t in a['tags']:yield 'tag:'+t
 if a['quality']=='standard' and a['momentum']!='stripped' and a['state']!='reference' and 'body hold' not in k['diagnostics']:yield 'safe'
 if a['recheck']:yield 'rechecked'
def dbopen():
 return sqlite3.connect(Path(__file__).with_name('moves.sqlite').resolve().as_uri()+'?mode=ro',uri=True)
def get(db,i):
 row=db.execute('select data from clips where id=?',(i.upper(),)).fetchone()
 if not row:raise ValueError('Unknown clip '+i)
 return json.loads(row[0])
def lookup(db,words,expand=False,after=None):
 keys=[aliases.get(norm(w),norm(w)) for w in words]
 if 'kicks' in keys and 'jumps' in keys:keys=['tag:jump' if k=='jumps' else k for k in keys]
 if expand:keys=['punch-pool' if w=='punch-picks' else w for w in keys]
 if not expand and set(keys)&{'kicks','combat/kicks'}:keys.append('tag:selected-kick')
 if after:
  prev=get(db,after)
  if not keys:keys=['state:'+prev['next']]
 if not keys:raise ValueError('Choose an action or filter. See --tree.')
 keys=['branch:'+t if db.execute('select 1 from posting where term=? limit 1',('branch:'+t,)).fetchone() else t for t in keys]
 sub=' intersect '.join(['select id from posting where term=?']*len(keys))
 return sub,keys
def search(db,words,expand=False,after=None):
 sub,keys=lookup(db,words,expand,after)
 if after:prev=get(db,after)
 sql='select data from clips where id in ('+sub+')'
 for data, in db.execute(sql,keys):
  a=json.loads(data)
  if after:
   if prev['id']==a['id']:continue
   same=prev['next']==a['state']
   score=50*same+10*(prev['exit']==a['entry'])+12*(prev['rig']==a['rig'])
   v=None
   if prev['kinematics']['exit']['yaw'] is not None and a['kinematics']['entry']['yaw'] is not None and all(x['quality']=='standard' and x['momentum'] not in ('cut','stripped','in-place') and x['state']!='reference' for x in (prev,a)):
    def local(x):
     u,y,z=x['velocity'];t=math.radians(x['yaw'])
     return (u*math.cos(t)-z*math.sin(t),y,u*math.sin(t)+z*math.cos(t))
    v=round(math.dist(local(prev['kinematics']['exit']),local(a['kinematics']['entry'])),3)
    score+=max(0,16-4*v)
   a['transition']=dict(state_match=same,speed_vector_gap=v,score=round(score,2))
  yield a
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument('words',nargs='*',help='kick from-above, jump phase:release, dodge left, N0555')
 for opt in 'tree ids count json all expand safe'.split():p.add_argument('--'+opt,action='store_true')
 p.add_argument('--variants',metavar='ID',help='Similar strikes, including opposite limbs')
 p.add_argument('--cross-source',action='store_true',help='Only variants from another collection')
 p.add_argument('--different-rig',action='store_true')
 p.add_argument('--different-pace',action='store_true')
 p.add_argument('--limit',type=int,default=8);p.add_argument('--after');p.add_argument('--values')
 o=p.parse_args();db=dbopen()
 if o.variants and o.after:p.error('Choose --variants or --after')
 if not o.variants and (o.cross_source or o.different_rig or o.different_pace):p.error('Specify --variants ID')
 if o.variants:
  try:seed=get(db,o.variants)
  except ValueError as e:p.error(str(e))
  if 'strike' not in seed:p.error('No measured strike for this clip')
  o.words.append('kick' if seed['strike']['kind']=='kick' else 'punch')
  if seed['strike']['kind']=='hand':o.expand=True
 if o.values:
  key=norm(o.values)+':'
  for term,n in db.execute('select term,count(*) from posting where term>=? and term<? group by term',(key,key+'\uffff')):print(term,n)
  return
 if o.tree or not(o.words or o.after or o.safe):
  for path,n in db.execute('select path,n from tree order by path'):
   if not o.words and path.count('/')>1:continue
   if all(('punches' if norm(w)=='punch' else aliases.get(norm(w),norm(w))) in norm(path) for w in o.words):print('  '*path.count('/')+path,str(n))
  return
 if o.variants:
  sub,keys=lookup(db,o.words+(['safe'] if o.safe else []),o.expand)
  allowed={i for i, in db.execute(sub,keys)}
  rows=[]
  for i,gap in seed['strike']['matches']:
   if i not in allowed:continue
   a=get(db,i)
   if o.cross_source and a['strike']['source']==seed['strike']['source']:continue
   if o.different_rig and a['rig']==seed['rig']:continue
   if o.different_pace and (a['pace']==seed['pace'] or 'unknown' in [a['pace'],seed['pace']]):continue
   a['shape_gap']=gap;rows.append(a)
 elif (o.count or o.ids) and not o.after:
  sub,keys=lookup(db,o.words+(['safe'] if o.safe else []),o.expand)
  if o.count:print(db.execute('select count(*) from ('+sub+')',keys).fetchone()[0])
  else:print(' '.join(x[0] for x in db.execute(sub,keys)))
  return
 else:
  try:rows=list(search(db,o.words+(['safe'] if o.safe else []),o.expand,o.after))
  except ValueError as e:p.error(str(e))
  rows.sort(key=lambda a:(-a.get('transition',{}).get('score',0),-a['rank'],a['id']))
 if o.count:print(len(rows));return
 if o.ids:print(' '.join(a['id'] for a in rows));return
 shown=rows if o.all else rows[:o.limit]
 for a in shown:
  if 'strike' in a:a['strike'].pop('matches',None)
 if o.json:print(json.dumps(dict(total=len(rows),clips=shown),ensure_ascii=False));return
 print(len(rows),'matches')
 for a in shown:
  if 'strike' in a:
   d=a['strike']
   print(a['id'],d['source'],a['name'],d['style'],a['side'],a['arc'],d['lane'],'hip-'+d['lift'],a['pace'],a['momentum'],a['quality'],a.get('shape_gap',a.get('transition',{}).get('score','')))
   continue
  print(a['id'],a['path'],a['name'],a['state']+'→'+a['next'],a['direction'],a['momentum'],a['quality'],a.get('transition',{}).get('score',''))
if __name__=='__main__':main()
