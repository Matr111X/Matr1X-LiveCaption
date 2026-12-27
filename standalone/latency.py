"""Replay synthetic speech in real time. Local ASR only, no API requests."""
import json, os, subprocess as sp, sys, threading, time
from pathlib import Path
r=Path(sys.argv[1]).resolve()/'Contents/Resources'
model=Path.home()/'Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1'
engine=r/'engine.py'
mode=sys.argv[2] if len(sys.argv)>2 else 'fast'
env=dict(os.environ,M1X_MODEL=str(model),HF_HUB_OFFLINE='1')
p=sp.Popen([r/'runtime/bin/python3.12','-I','-B',engine,'auto','local',mode,'live','stream'],stdin=sp.PIPE,stdout=sp.PIPE,env=env)
clips=[]; pcm=bytearray()
for lang in ['ru','ja','de']:
    audio=sp.check_output([r/'ffmpeg','-v','error','-i',Path(os.environ['TMPDIR'])/f'm1{lang}.aiff','-ac','1','-ar','16000','-f','f32le','-'])
    clips.append((lang,len(pcm)/64000));pcm.extend(audio+bytes(64000))
time.sleep(4);t=time.monotonic()
def feed():
    for i in range(0,len(pcm),2048):
        time.sleep(max(0,t+(i+2048)/64000-time.monotonic()));p.stdin.write(pcm[i:i+2048]);p.stdin.flush()
    p.stdin.close()
thread=threading.Thread(target=feed);thread.start();events=[]
for line in p.stdout:
    x=json.loads(line);events.append((time.monotonic()-t,x))
thread.join();assert p.wait()==0
for i,(lang,start) in enumerate(clips):
    stop=clips[i+1][1] if i+1<len(clips) else len(pcm)/64000
    rows=[(round(s-start,3),e['lang'],e['src'],e.get('draft',False),round(e['end']-start,3)) for s,e in events if start<e['end']<=stop]
    print(lang,rows,flush=True)
    assert rows and rows[0][1]==lang and sum(l==lang and not draft for _,l,_,draft,_ in rows)==2
    if mode=='fast': assert rows[0][3] and rows[0][-1]<0.73, 'late first preview'
