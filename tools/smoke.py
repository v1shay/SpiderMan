"""Optional cold Chrome smoke test. Run against the local server or an authorized preview."""
import sys
import re
from playwright.sync_api import sync_playwright


def run(browser, base, film):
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
        page.goto(base.rstrip('/')+'/?native=1&fps=auto&intro='+film, wait_until='domcontentloaded')
        page.wait_for_function("document.documentElement.dataset.gameScene==='locker'",timeout=120000)
        page.keyboard.press('Enter')
        page.wait_for_function("document.documentElement.dataset.gameScene==='game'",timeout=60000)

        page.keyboard.down('w')
        page.mouse.down()
        page.wait_for_timeout(4000)
        page.mouse.up()
        page.keyboard.up('w')
        state=page.evaluate("""()=>{
          const c=document.getElementById('canvas'), d=document.documentElement.dataset
          const gl=c.getContext('webgl2'), rect=c.getBoundingClientRect()
          return {screen:[screen.width,screen.height], viewport:[innerWidth,innerHeight],
            css:[rect.width,rect.height], canvas:[c.width,c.height], visible:!document.hidden,
            gpu:[gl.drawingBufferWidth,gl.drawingBufferHeight],world:[+d.worldWidth,+d.worldHeight],
            scale:+d.internalScale,dpr:devicePixelRatio}
        }""")
        print(film, cities, state, flush=True)
        pixels=[round(n*state['dpr']) for n in state['viewport']]
        if (cdp.send('Browser.getWindowForTarget')['bounds']['windowState']!='fullscreen'
            or state['screen'][0]!=state['viewport'][0] or state['screen'][1]-state['viewport'][1]>30
            or not state['visible'] or state['css']!=state['viewport'] or state['scale']!=1
            or not (state['canvas']==state['gpu']==state['world']==pixels)
            or not any(cities) or min(pixels)<480 or errors):
            raise RuntimeError((state,errors))
    finally:
        ctx.close()


if __name__ == '__main__':
    with sync_playwright() as pw:
        for film in sys.argv[2:] or ['fall','snow','rail','storm']:
            run(pw.chromium,sys.argv[1] if len(sys.argv)>1 else 'http://127.0.0.1:8898',film)
