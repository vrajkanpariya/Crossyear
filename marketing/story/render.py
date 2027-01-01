import asyncio,subprocess,os
from playwright.async_api import async_playwright
K=1
SC=[(n,a*K,z*K) for n,a,z in [("intro",0,3.6),("add",3.6,10),("log",10,14.5),("fill",14.5,19.5),("tabs",19.5,23.5),("coach",23.5,30),("outro",30,35)]]
FPS=60
async def main():
  async with async_playwright() as p:
    b=await p.chromium.launch();pg=await b.new_page(viewport={'width':1080,'height':1920})
    await pg.goto('file:///home/claude/vid/story.html');await pg.evaluate('document.fonts.ready')
    for name,a,z in SC:
      n=round(z*FPS)-round(a*FPS);tmp=f'{name}.part.mp4'
      ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','image2pipe','-framerate',str(FPS),'-c:v','mjpeg','-i','-','-c:v','libx264','-crf','18','-preset','veryfast','-pix_fmt','yuv420p','-r',str(FPS),tmp],stdin=subprocess.PIPE)
      for i in range(n):
        await pg.evaluate(f'render({(round(a*FPS)+i)/FPS})')
        ff.stdin.write(await pg.screenshot(type='jpeg',quality=92))
      ff.stdin.close();rc=ff.wait()
      if rc==0: os.replace(tmp,f'{name}.mp4');print(name,n,flush=True)
      else: raise SystemExit(f'{name} failed')
    await b.close()
asyncio.run(main())
