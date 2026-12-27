"""Optional cold Chrome smoke test. Run against the local server or an authorized preview."""
import argparse
import json
import re
import statistics
import subprocess
import threading
import time
from playwright.sync_api import sync_playwright


class DeviceActivity:
    """Optional macmon sampler. Retain only the whole-device active percentage."""
    def __init__(self, executable):
        self.samples = []
        self.process = subprocess.Popen([executable, 'pipe', '-i', '250'],
                                        stdout=subprocess.PIPE, text=True)
        self.thread = threading.Thread(target=self.read, daemon=True)
        self.thread.start()

    def read(self):
        for line in self.process.stdout:
            try:
                ratio = float(json.loads(line)['gpu_active_ratio'])
            except (ValueError, KeyError, TypeError):
                continue
            if 0 <= ratio <= 1:
                self.samples.append((time.monotonic(), ratio * 100))

    def report(self, origin, r):
        def stats(begin, end):
            # Exclude samples spanning a phase boundary.
            values = [v for t,v in self.samples if begin + .25 <= t <= end]
            return dict(samples=len(values), mean=round(statistics.mean(values),2),
                        peak=round(max(values),2)) if values else None
        a,b,c,d = (origin + r[k]/1000 for k in ('start','end','entered','last'))
        return dict(blank=stats(origin-3,origin), intro=stats(a,b),
                    transition=stats(b,c), gameplay=stats(c,d))

    def close(self):
        if self.process.poll() is None:
            self.process.terminate()
        self.process.wait(timeout=5)
        self.thread.join(timeout=2)
        self.process.stdout.close()


def run(browser, base, film, audit_display=False, seconds=0, mbps=0, monitor=None, fixed=False):
    ctx = browser.launch_persistent_context('', channel='chrome', headless=False, no_viewport=True,
        ignore_default_args=['--enable-automation'],
        args=['--window-position=0,0','--kiosk', '--disable-gpu-shader-disk-cache'])
    try:
        page = ctx.pages[0]
        cdp = ctx.new_cdp_session(page)
        cdp.send('Network.enable')
        cdp.send('Network.setCacheDisabled', {'cacheDisabled':True})
        cdp.send('Network.setBypassServiceWorker', {'bypass':True})
        page.wait_for_timeout(1300)
        win = cdp.send('Browser.getWindowForTarget')
        if win['bounds']['windowState'] != 'fullscreen':
            cdp.send('Browser.setWindowBounds', {'windowId':win['windowId'],'bounds':{'windowState':'fullscreen'}})
        page.wait_for_function('innerWidth===screen.width && innerHeight>=screen.height-30',timeout=10000)
        errors = []
        cities = []
        def console(message):
            match = re.search(r'NYC LIVE .* tiles (\d+) hud true', message.text)
            if match:
                cities.append(int(match[1]))
            if message.type == 'error':
                errors.append(message.text[:250])
        page.on('console',console)
        page.on('pageerror', lambda error: errors.append(str(error)))
        page.on('response', lambda r: errors.append((r.status,r.url)) if r.status>=400 else None)
        # Also exercise the default display settings, without native/FPS overrides.
        flags='timings=1' if audit_display else 'native=1&fps=auto'
        if fixed:
            flags += "&fixed=1"
        if mbps:
            cdp.send('Network.emulateNetworkConditions', dict(offline=False, latency=50,
                downloadThroughput=mbps*125000, uploadThroughput=500000))
        if seconds:
            flags += '&timings=1' if not audit_display else ''
            page.add_init_script("""{
              const r=window.coldReport={waits:0,gaps:[],tasks:[],focusLoss:0};
              const events=['playing','waiting','ended','error'];
              for(const name of events)document.addEventListener(name,e=>{
                const v=e.target;
                if(v.id!=='freefall')return;
                if(name==='playing')r.start??=performance.now();
                if(name==='waiting' && r.start)r.waits++;
                if(name==='ended'){
                  r.end=performance.now();
                  const quality=v.getVideoPlaybackQuality();
                  r.dropped=quality.droppedVideoFrames;
                  r.totalVideoFrames=quality.totalVideoFrames;
                  r.video=[v.videoWidth,v.videoHeight,v.duration];
                }
              },true);
              new PerformanceObserver(l=>{
                for(const task of l.getEntries())r.tasks.push([task.startTime,task.duration]);
              }).observe({type:'longtask',buffered:true});
              let previous;
              function frame(t){
                const scene=document.documentElement?.dataset.gameScene;
                if(document.getElementById('suit-dock'))r.legacyPanel=true;
                if(scene==='locker')r.locker??=performance.now();
                if(scene==='game'){
                  r.entered??=performance.now();
                  if(previous!==undefined)r.gaps.push(t-previous);
                  previous=t;
                  r.first??=t;
                  r.last=t;
                  const data=document.documentElement.dataset;
                  const drawn=Number(data.drawn);
                  const sample=Number(data.drawTimeMs);
                  if(drawn && sample && drawn!==r.endDraw?.[1]){
                    r.beginDraw??=[sample,drawn];
                    r.endDraw=[sample,drawn];
                  }
                  if(document.hidden || !document.hasFocus() ||
                     innerWidth!==screen.width || innerHeight<screen.height-30)r.focusLoss++;
                }
                requestAnimationFrame(frame);
              }
              requestAnimationFrame(frame);
              addEventListener('blur',()=>{if(r.start)r.focusLoss++});
            }""")
        if monitor:
            page.wait_for_timeout(3000)
        page.goto(base.rstrip('/')+'/?'+flags+'&intro='+film, wait_until='domcontentloaded')
        page.wait_for_function("document.documentElement.dataset.gameScene==='locker'",timeout=120000)
        if audit_display:
            # Count real engine submissions while the locker is still visible.
            page.wait_for_function('window.smv2PixelAudit?.frames > 0', timeout=5000)
        page.keyboard.press('Enter')
        page.wait_for_function("document.documentElement.dataset.gameScene==='game'",timeout=60000)

        page.keyboard.down('w')
        page.mouse.down()
        if seconds:
            for step in range(seconds):
                if step%5==0:
                    page.mouse.up()
                    page.keyboard.press('Space',delay=60)
                    page.mouse.down()
                page.wait_for_timeout(1000)
        else:
            page.wait_for_timeout(4000)
        page.mouse.up()
        page.keyboard.up('w')
        state=page.evaluate("""async ()=>{
          const c=document.getElementById('canvas'), d=document.documentElement.dataset
          const gl=c.getContext('webgl2'), rect=c.getBoundingClientRect()
          // A rounded CSS viewport times a fractional DPR can be a pixel off.
          const expected=await new Promise(resolve=>{
            const observer=new ResizeObserver(([entry])=>{
              observer.disconnect()
              const box=entry.devicePixelContentBoxSize?.[0]
              resolve(box?[box.inlineSize,box.blockSize]:
                [Math.round(rect.width*devicePixelRatio),Math.round(rect.height*devicePixelRatio)])
            })
            observer.observe(c)
          })
          return {screen:[screen.width,screen.height], viewport:[innerWidth,innerHeight],
            expected, audit:window.smv2PixelAudit, refresh:window.smv2Refresh,
            target:window.smv2TargetFPS, auto:window.smv2AutoFPS, focus:document.hasFocus(),
            css:[rect.width,rect.height], canvas:[c.width,c.height], visible:!document.hidden,
            gpu:[gl.drawingBufferWidth,gl.drawingBufferHeight],world:[+d.worldWidth,+d.worldHeight],
            scale:+d.internalScale,dpr:devicePixelRatio}
        }""")
        print(film, cities, state, flush=True)
        pixels=state['expected']
        audit=state.get('audit')
        missed=[]
        if seconds:
            r=page.evaluate('''() => {
                const marks={};
                for(const entry of performance.getEntriesByType('mark')){
                  if(/^(film39-|city38-|locker39-|locker-city-)/.test(entry.name))
                    marks[entry.name]=entry.startTime;
                }
                const critical=performance.getEntriesByType('resource')
                  .filter(x=>x.startTime<window.coldReport.locker && x.encodedBodySize>500000)
                  .sort((a,b)=>b.responseEnd-a.responseEnd).slice(0,12)
                  .map(x=>[new URL(x.name).pathname.split('/').pop(),x.encodedBodySize,
                           Math.round(x.startTime),Math.round(x.responseStart),Math.round(x.responseEnd)]);
                return {...window.coldReport,marks,critical};
            }''')
            gaps=sorted(r.pop('gaps'))
            if not gaps or not r.get('end') or not r.get('locker'):
                raise RuntimeError(('Incomplete cold measurement',r,errors))
            tasks=r.pop('tasks')
            # A fast reveal event can mask a stalled first paint. Keep these
            # intervals separate from time spent waiting on the network.
            boundary=r['marks'].get('locker39-paint-boundary')
            if boundary is not None:
                r['lockerPaintBoundaryMs']=boundary-r['end']
            r['longestTaskByPhaseMs']={}
            for name,left,right in [('startup',0,r['start']),('movie',r['start'],r['end']),
                                    ('handoff',r['end'],r['entered']),('game',r['entered'],r['last'])]:
                r['longestTaskByPhaseMs'][name]=max(
                    (max(0,min(t+d,right)-max(t,left)) for t,d in tasks),default=0)
            budget=1000/state['target']
            start,count=r.get('beginDraw',(0,0))
            end,drawn=r.get('endDraw',(0,0))
            draw_rate=1000*(drawn-count)/(end-start) if end>start else None
            r.update(fixedNative=fixed,engineDrawHz=draw_rate,playbackExcessMs=r['end']-r['start']-1000*r['video'][2],
                     handoffMs=r['locker']-r['end'],
                     liveLockerMs=r['locker']-r['end'],gameMs=r['entered']-r['end'],mbps=mbps or 'unlimited',
                     longestTaskMs=max((t[1] for t in tasks),default=0),
                     callbackHz=1000*len(gaps)/(r['last']-r['first']),
                     p99Ms=gaps[int(len(gaps)*.99)],worstMs=gaps[-1],
                     gapsOverOneAndHalfFrames=sum(g>1.5*budget for g in gaps))
            if monitor:
                now=page.evaluate('performance.now()')
                r['systemGpuPercent']=monitor.report(time.monotonic()-now/1000,r)
                if not r['systemGpuPercent']['gameplay']:
                    missed.append('system GPU evidence')
            print(json.dumps(r),flush=True)
            if r['waits'] or r['dropped'] or r['playbackExcessMs']>2*budget:
                missed.append('media playback')
            if r.get('legacyPanel'): missed.append('obsolete locker')
            if r['focusLoss']:
                missed.append('focus')
            if r['handoffMs']>budget or r['liveLockerMs']>budget:
                missed.append('3D locker handoff')
            if (r['gapsOverOneAndHalfFrames'] or r['callbackHz']<state['target']*.99
                    or not draw_rate or draw_rate<state['target']*.99):
                missed.append('frame pacing')
        if (audit_display or seconds) and (not audit or not audit['frames'] or audit['mismatches']):
            raise RuntimeError(('Native display audit failed',audit))
        covers=all(abs(a-b)<1 for a,b in zip(state['css'],state['viewport']))
        if (cdp.send('Browser.getWindowForTarget')['bounds']['windowState']!='fullscreen'
            or state['screen'][0]!=state['viewport'][0] or state['screen'][1]-state['viewport'][1]>30
            or not state['visible'] or not state['focus'] or not covers or state['scale']!=1
            or not state['auto'] or state['target']!=state['refresh']
            or not (state['canvas']==state['gpu']==state['world']==pixels)
            or not any(cities) or min(pixels)<480 or errors):
            raise RuntimeError((state,errors,missed))
        if missed:
            raise RuntimeError('Missed '+', '.join(missed))
    finally:
        ctx.close()


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base',nargs='?',default='http://127.0.0.1:8898')
    parser.add_argument('films',nargs='*')
    parser.add_argument('--fixed',action='store_true',
        help='Force native world resolution so adaptive resizing cannot mask a frame miss')
    parser.add_argument('--audit-display',action='store_true',
        help='Exercise default display settings and audit each visible locker/game engine callback')
    parser.add_argument('--measure',type=int,default=0,metavar='SECONDS',
        help='Require uninterrupted playback, one-refresh locker handoff and sustained movement')
    parser.add_argument('--mbps',type=float,default=0,help='Limit cold download speed with 50 ms latency')
    parser.add_argument('--macmon',metavar='PATH',help='Sample whole-system GPU activity in percent')
    args=parser.parse_args()
    if args.macmon and not args.measure: parser.error('--macmon requires --measure')
    if args.measure<0 or args.mbps<0: parser.error('Expected nonnegative duration and bandwidth')
    if 0<args.measure<4: parser.error('Measure for at least four seconds to sample engine draws')
    with sync_playwright() as pw:
        failures=[]
        for film in args.films or ['fall','snow','rail','storm']:
            try:
                monitor=DeviceActivity(args.macmon) if args.macmon else None
                try:
                    run(pw.chromium,args.base,film,args.audit_display,args.measure,args.mbps,monitor,args.fixed)
                finally:
                    if monitor: monitor.close()
            except Exception as error:
                failures.append((film,str(error)))
                print(film,error,flush=True)
        if failures:
            raise SystemExit('Failed openings '+', '.join(film for film,_ in failures))
