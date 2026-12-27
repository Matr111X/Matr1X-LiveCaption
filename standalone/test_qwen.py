"""Free local-translation test: run engine in qwen/hybrid mode and check Chinese output."""
import json, os, subprocess as sp, sys, threading, time
from pathlib import Path
app = Path(sys.argv[1]).resolve()/'Contents/Resources'
py = app/'runtime/bin/python3.12'; engine = app/'engine.py'; ff = app/'ffmpeg'
model = Path.home()/'Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1'
qwen = Path.home()/'Library/Application Support/Matr1X LiveCaption/Qwen2.5-1.5B-4bit'
mode = sys.argv[2] if len(sys.argv) > 2 else 'qwen'
env = dict(os.environ, M1X_MODEL=str(model), M1X_QWEN_MODEL=str(qwen), HF_HUB_OFFLINE='1')
p = sp.Popen([str(py), '-I', '-B', str(engine), 'auto', mode, 'fast', 'live', 'stream'],
             stdin=sp.PIPE, stdout=sp.PIPE, env=env)
pcm = sp.check_output([str(ff), '-v', 'error', '-i', os.environ['TMPDIR']+'/m1ja.aiff',
                       '-ac', '1', '-ar', '16000', '-f', 'f32le', '-'])
time.sleep(2); t = time.monotonic()
def feed():
    for i in range(0, len(pcm), 2048):
        time.sleep(max(0, t+(i+2048)/64000 - time.monotonic()))
        p.stdin.write(pcm[i:i+2048]); p.stdin.flush()
    p.stdin.close()
threading.Thread(target=feed, daemon=True).start()
rows = [json.loads(l) for l in p.stdout]; p.wait()
finals = [x for x in rows if not x.get('draft')]
for x in finals:
    print('FINAL', repr(x['src']), '->', repr(x.get('zh')), x.get('error', ''))
assert finals and all(x.get('zh') for x in finals), 'finals missing local translation'
print('PASS: local translation works, %d finals' % len(finals))
