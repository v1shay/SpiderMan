// Regression checks for the two CPU/GPU contracts most likely to fail silently.
// Run with node tools/performance.mjs from a source checkout. No generated assets.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'
import {TriangleGrid} from '../web/window.mjs'

const html = readFileSync(new URL('../web/index.html', import.meta.url), 'utf8')
const start = html.indexOf('function estimateRefresh(')
const end = html.indexOf('let refreshTimer', start)
assert.ok(start >= 0 && end > start)
const estimate = runInNewContext(html.slice(start, end) + '\nestimateRefresh')
for (const hz of [30, 45, 48, 50, 60, 72, 75, 80, 90, 100, 120, 144, 165, 180, 240, 360]) {
  const interval = 1000 / hz
  for (const slots of [[1], [1, 2, 2], [1, 1, 1, 3]]) {
    for (const jitter of [0, 0.048]) {
      // Opposite timing errors cancel at each pair of callbacks. At 60 Hz
      // the old short-cluster mean reported 63 Hz for the jittered sequence.
      const samples = Array.from({length: 24}, (_, i) =>
        interval * (slots[i % slots.length] + (i % 2 ? jitter : -jitter)))
      assert.equal(estimate(samples), hz, JSON.stringify({hz, slots, jitter}))
    }
  }
}

// Match mesh_hit in field.gdshaderinc. Compare every accepted ID, in
// original order, with an exhaustive scan of the unpacked cell.
function scan(out, header, bands, elevated, trim) {
  const [x, y, z] = header
  let first = x & 262143
  const count = elevated ? z : y
  let end = first + (count & 8388607)
  if (z < 8388608) {
    end = first + (count & 63)
    if (trim && [1, 2, 4].includes(bands)) {
      const bounds = bands === 4 ? (x >> 18) + ((y >> 18) << 6) : (bands === 1 ? y : z) >> 6
      end = Math.min(end, first + ((bounds >> 6) & 63))
      first += bounds & 63
    }
  }
  const ids = []
  if (!trim) {
    for (let i = first; i < end; i++) if ((out[i] >> 20) & bands) ids.push(out[i])
    return ids
  }
  // Mirror the shader's XY/ZW pair selection, including its zero sentinel.
  for (let k = first & -2; k < end; k += 2) {
    const word = out.subarray((k >> 2) * 4, (k >> 2) * 4 + 4)
    const pair = k & 2 ? word.subarray(2) : word.subarray(0, 2)
    const a = k >= first ? pair[0] : 0
    const b = k + 1 < end ? pair[1] : 0
    if ((a >> 20) & bands) ids.push(a)
    if ((b >> 20) & bands) ids.push(b)
  }
  return ids
}

const grid = new TriangleGrid()
for (const n of [0, 1, 2, 31, 62, 63, 64, 65, 130]) {
  const v = new Float32Array(n * 9)
  for (let i = 0; i < n; i++) {
    const y = [0, 1, 2, 5, 10, 20, 32, 55][i % 8]
    v.set([1, y, 1, 2, y, 1, 1, y, 2], i * 9)
  }
  grid.tiles.set(0, {row: ['mesh', 0, 0, 4, 4], kind: 0, v})
  const {out, refs, omitted} = grid.render(0, 0)
  assert.equal(omitted, 0)
  assert.equal(refs, n)
  assert.equal(out[0] & 262143, 16384)
  assert.equal(out[2] >= 8388608, n >= 64)
  for (const elevated of [true, false]) {
    const header = out.subarray(0, 4)
    const all = scan(out, header, 15, elevated, false)
    assert.equal(all.length, elevated ? n - 2 * Math.floor(n / 8) - Math.min(n % 8, 2) : n)
    for (const bands of [1, 2, 4, 8, 3, 6, 7, 12, 14, 15]) {
      assert.deepEqual(scan(out, header, bands, elevated, true),
        all.filter(id => (id >> 20) & bands))
    }
  }
  grid.spare39 = out
}
// Offset the same set of faces by one ID per cell. Both neighboring
// cells contain valid faces, so any overread would resolve a false hit.
const adjacent = new TriangleGrid()
const faces = []
for (let cell = 0; cell < 8; cell++) {
  const x = cell * 4 + 1
  for (let j = 0; j < 5; j++) faces.push(x, 4, 1, x + 1, 4, 1, x, 4, 2)
}
adjacent.tiles.set(0, {row: ['mesh', 0, 0, 32, 4], kind: 0, v: new Float32Array(faces)})
const {out} = adjacent.render(0, 0)
for (let cell = 1; cell < 7; cell++) {
  const header = out.subarray(cell * 4, cell * 4 + 4)
  const first = header[0] & 262143
  assert.deepEqual(scan(out, header, 2, true, true), [...out.slice(first, first + 5)])
}
console.log('Passed refresh estimation and reflection cell range tests.')

// Optional profiling must leave normal frame delivery intact, including a
// missing extension, slow driver, busy query target or GPU clock reset.
const gpuSource = html.slice(html.indexOf('function gpuCapture()'), html.indexOf('function installFramePacing()'))
function timerTest(enabled) {
  let made=0, open=false, disjoint=false, available=false, frames=0, busy=false
  const gl={
    getExtension:()=>enabled?{}:null, isContextLost:()=>false,
    createQuery:()=>({id:++made}), getParameter:()=>disjoint, getQuery:()=>busy,
    QUERY_RESULT_AVAILABLE:1, QUERY_RESULT:2,
    getQueryParameter(q,k){if(k===1)return available;assert.ok(available);return 4250000},
    beginQuery(){assert.ok(!open);open=true}, endQuery(){assert.ok(open);open=false}
  }
  const window={}
  const capture=runInNewContext(gpuSource+'\ngpuCapture()', {
    window, gameCanvas:{getContext:()=>gl}, performance,
    document:{documentElement:{dataset:{gameScene:'game'}}}
  })
  const advance=n=>{for(let i=0;i<n;i++)assert.equal(capture(t=>{frames++;return t},i),i)}
  advance(120)
  assert.equal(made,enabled?4:0)
  disjoint=true
  advance(12)
  disjoint=false
  available=true
  advance(12)
  busy=true
  advance(12)
  assert.equal(frames,156)
  assert.equal(open,false)
  const stats=window.smv2GPU
  assert.equal(stats.status,enabled?'active':'unsupported')
  assert.equal(stats.invalid,enabled?4:0)
  if(enabled)assert.equal(stats.frames[0].gpuMs,4.25)
}
timerTest(false)
timerTest(true)
console.log('Passed nonblocking GPU timer tests.')

// Drive the exact browser governor with delivered frame intervals.
const createBudget = runInNewContext(html.slice(html.indexOf('function worldBudget('),
  html.indexOf('const fitWorld=')) + '\nworldBudget', {worldLimit:()=>1})
for(const hz of [60,120,144]){
  const step=createBudget()
  const tick=(ms,playing=true)=>step(ms,hz,playing)
  const normal=1000/hz
  for(let i=0;i<120;i++)assert.equal(tick(80,false),1)
  for(let i=0;i<180;i++)assert.equal(tick(i===50?125:normal),1)
  // A brief cluster followed by normal presentation needs no resize.
  const burst=createBudget()
  for(let i=0;i<hz;i++){
    assert.equal(burst(i<3?normal*2:normal,hz,true),1)
  }
  let scale
  for(let i=0;i<20;i++)scale=tick(1000/13)
  // Motion 239 steps down by 1/64 per four-frame window plus a settle frame.
  assert.equal(scale,1-4/64)
  for(let i=0;i<240;i++)scale=tick(1000/13)
  assert.equal(scale,.25)
  for(let i=0;i<hz*45;i++)scale=tick(normal)
  assert.equal(scale,1)
  for(let i=0;i<60;i++)scale=tick(2*normal)
  assert.ok(scale<1)
  assert.equal(tick(normal,false),1)
}
// A device that is just below full-resolution throughput should not
// retry the same allocation every five seconds after repeated failures.
for(const hz of [60,120]){
  const tick=createBudget()
  let scale=1,elapsed=0,previous=1,frame=0
  const up=[]
  while(elapsed<20500){
    const ms=(scale===1 && ++frame%4===0?2:1)*1000/hz
    previous=scale
    scale=tick(ms,hz,true)
    elapsed+=ms
    if(previous<1 && scale===1)up.push(elapsed)
  }
  assert.equal(up.length,3)
  assert.ok(up[2]-up[1]>=9000)
  for(let i=0;i<30*hz;i++)scale=tick(1000/hz,hz,true)
  assert.equal(scale,1)
}
console.log('Passed native UI, sustained overload and recovery cadence tests.')

import {sweep40} from '../web/window.mjs'
{
  const raw=new Uint8Array(4+512*64+24)
  new DataView(raw.buffer).setUint32(0,256,true)
  const rows=new Float32Array(raw.buffer,4,512*16)
  for(let i=0;i<512;i++){
    rows[i*16+3]=(i*37)%512
    rows[i*16+10]=1
    rows[i*16+12]=45
    rows[i*16+15]=i
  }
  raw.fill(71,raw.length-24)
  const batches=sweep40(raw,1)
  const seen=new Set()
  let offset=0
  assert.ok(batches.length>16)
  for(let b=0;b<batches.length;b+=8){
    const [type,count,x,y,z,w,h,d]=batches.slice(b,b+8)
    for(let j=0;j<count;j++,offset+=16){
      const id=rows[offset+15]
      assert.equal(type,Number(id>=256))
      assert.ok(x<=rows[offset+3] && x+w>=rows[offset+3])
      assert.ok(z<=-45 && z+d>=0)
      seen.add(id)
    }
  }
  assert.equal(seen.size,512)
  assert.ok(raw.slice(-24).every(v=>v===71))
}
console.log('Passed swept traffic bounds and population preservation tests.')

// A slow suit transfer with steady progress must not restart from byte zero.
// Contract the watchdog in this test, keeping retry and stream logic intact.
{
  let requests=0
  const download=runInNewContext(html.slice(html.indexOf('async function download('),
    html.indexOf('const approach = new Map()'))+'\ndownload',{
    phone:false, compressed33:true, assetURL:x=>x, AbortController, Response,
    TransformStream, clearTimeout, setTimeout:(fn,ms)=>setTimeout(fn,ms===18000?100:ms),
    fetch:async (_,opts)=>{
      requests++
      return new Response(new ReadableStream({
        start(controller){
          opts.signal.addEventListener('abort',()=>controller.error(Error('aborted')))
        },
        async pull(controller){
          await new Promise(done=>setTimeout(done,30))
          if(!opts.signal.aborted){
            controller.enqueue(Uint8Array.of(17))
            if(++this.n===6)controller.close()
          }
        },
        n:0
      }))
    }
  })
  const result=await download('suit.pck')
  assert.deepEqual([...new Uint8Array(result)],Array(6).fill(17))
  assert.equal(requests,1)
}
console.log('Passed slow continuous suit download test.')
