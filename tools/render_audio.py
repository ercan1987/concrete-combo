"""Rendert die 10 Jukebox-Tracks und alle Sounds aus der Synth-Engine (tools/synth/audio.js) als Audiodateien für Godot."""
import asyncio, base64, subprocess, sys, os, json
import numpy as np
from playwright.async_api import async_playwright
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUS=os.path.join(ROOT,'godot/assets/music'); SFX=os.path.join(ROOT,'godot/assets/sfx')
SFXLIST=[('pop',None),('land',1),('flick',None),('trick',None),('bail',None),('bump',None),('collect',None),('goal',None),('cash',None),('special',None),('splash',None),('ui',None),('buy',None),('deny',None)]+[('bank',(n-1)*2) for n in range(1,6)]
def pcm(b64): return np.frombuffer(base64.b64decode(b64),dtype=np.int16)
def wav(path,a):
    import wave
    with wave.open(path,'wb') as w: w.setnchannels(1);w.setsampwidth(2);w.setframerate(44100);w.writeframes(a.tobytes())
def trim(a):
    nz=np.nonzero(np.abs(a)>40)[0]
    return a[:min(len(a),nz[-1]+800)] if len(nz) else a[:2000]
async def main():
    import functools; globals()['print']=functools.partial(print,flush=True)
    only=sys.argv[1:]
    async with async_playwright() as pw:
        b=await pw.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--allow-file-access-from-files'])
        pg=await b.new_page(); errs=[]; pg.on('pageerror',lambda e:errs.append(str(e)))
        await pg.goto('file://'+os.path.join(ROOT,'tools/render_audio.html')); await pg.wait_for_timeout(500)
        tracks=await pg.evaluate("TRACKS.map(t=>({title:t.title,artist:t.artist,genre:t.genre,bpm:t.bpm}))")
        if not only or 'sfx' in only:
            for name,arg in SFXLIST:
                a=trim(pcm(await pg.evaluate(f"renderSfx('{name}',{json.dumps(arg)})")))
                fn=name if name!='bank' else f"bank{1+min(4,arg//2)}"
                wav(os.path.join(SFX,fn+'.wav'),a); print('sfx',fn,len(a))
            for k in ['roll','grind']:
                a=pcm(await pg.evaluate(f"renderLoop('{k}')")); wav(os.path.join(SFX,k+'_loop.wav'),a); print('loop',k)
        if not only or 'music' in only:
            first=int(os.environ.get('FIRST','0'))
            for i,t in enumerate(tracks):
                if i<first: continue
                f=np.frombuffer(base64.b64decode(await pg.evaluate(f"renderTrack({i})")),dtype=np.float32)
                tmp=f'/tmp/track{i}.f32'; f.tofile(tmp)
                out=os.path.join(MUS,f"{i+1:02d}_{t['title'].lower().replace(' ','_').replace('-','_')}.ogg")
                # gleicher Kompressor wie im Browser (Schwelle -14 dB, Ratio 3.5)
                subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar','44100','-ac','1','-i',tmp,'-af','acompressor=threshold=-14dB:ratio=3.5:attack=3:release=250:knee=6,alimiter=limit=0.97','-c:a','libvorbis','-q:a','2',out],check=True)
                a=f
                print('track',i,t['title'],round(len(a)/44100,1),'s',os.path.getsize(out)//1024,'KB')
        print('errors',errs); await b.close()
asyncio.run(main())
