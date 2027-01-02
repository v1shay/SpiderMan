import {readFileSync} from 'node:fs'
import {gunzipSync} from 'node:zlib'
import {runInNewContext} from 'node:vm'
import assert from 'node:assert/strict'
const read=name=>readFileSync('dist/'+name,'utf8')
const html=read('index.html')
const code=html.slice(html.indexOf('function estimateRefresh'),html.indexOf('const displayKey'))
for(const hz of [30,60,120,144,165,240]){
 const samples=Array.from({length:24},(_,i)=>1000/hz*(i===8?2:1)+.06*(i%2?1:-1))
 assert.equal(runInNewContext(code+';estimateRefresh(samples)',{samples}),hz)
}
console.log('Cadence estimator passed 30/60/120/144/165/240 Hz with jitter and one missed refresh')
const bridge=read(html.match(/defer src="([^"]+)/)[1])
const worker=read(bridge.match(/skylineWorker=new Worker\('([^']+)/)[1])
const load=k=>gunzipSync(readFileSync('dist/'+k))
const [files,rows,peaks]=JSON.parse(load(worker.match(/JSON.parse.*await read\('([^']+)/)[1]))
let count=0,boxes=0,mats=new Set()
const build=runInNewContext(worker+';peaks=shapes;build',{shapes:peaks,postMessage({data}){
 for(let j=0;j<data.length;j+=16){
  boxes++
  for(let i=0;i<16;i++)assert(Number.isFinite(data[j+i]))
  assert(data[j+12]+data[j+13]+data[j+14]>0)
 }
}})
const packets={}
for(let row of rows)for(let i=0;i<3;i++){
 const [offset,n]=row[7][i]
 if(!n)continue
 const key=i===2?'far':row[5]
 const v=packets[key]??=new Int16Array(new Uint8Array(load(files[key])).buffer)
 for(let k=0;k<n;k++)mats.add(v[offset+8*k+7])
 count+=n;build(row,i,v)
}
console.log({records:count,boxes,materials:mats.size,tiles:rows.length})
