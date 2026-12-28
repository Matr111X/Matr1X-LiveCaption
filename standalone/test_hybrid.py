"""Free hybrid-mode test: local Qwen draft + fake cloud final."""
import http.server, threading, json, os, subprocess as sp, sys, time
from pathlib import Path
app = Path(sys.argv[1]).resolve()/'Contents/Resources'
py = app/'runtime/bin/python3.12'; engine = app/'engine.py'; ff = app/'ffmpeg'
model = Path.home()/'Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1'
qwen = Path.home()/'Library/Application Support/Matr1X LiveCaption/Qwen2.5-1.5B-4bit'

class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def do_POST(self):
        n = int(self.headers.get('Content-Length', 0)); req = json.loads(self.rfile.read(n))
        text = json.loads(req['messages'][1]['content'])['current']
        chunk = json.dumps({'choices':[{'delta':{'content':'【云:'+text+'】'}}]}, ensure_ascii=False)
        self.send_response(200); self.send_header('Content-Type','text/event-stream'); self.send_header('Connection','close'); self.end_headers()
        self.wfile.write(('data: '+chunk+'\n\n').encode()); self.wfile.write(b'data: [DONE]\n\n'); self.wfile.flush(); self.close_connection=True
    def log_message(self,*a): pass

srv = http.server.HTTPServer(('127.0.0.1', 0), H)
threading.Thread(target=srv.serve_forever, daemon=True).start()
env = dict(os.environ, M1X_MODEL=str(model), M1X_QWEN_MODEL=str(qwen), HF_HUB_OFFLINE='1',
           M1X_TRANSLATE_URL='http://127.0.0.1:%d/v1/chat/completions'%srv.server_address[1],
           M1X_TRANSLATE_MODEL='deepseek-v4-flash')
p = sp.Popen([str(py),'-I','-B',str(engine),'auto','hybrid','fast','live','stream'], stdin=sp.PIPE, stdout=sp.PIPE, env=env)
p.stdin.write(b'test-key\n'); p.stdin.flush()
pcm = sp.check_output([str(ff),'-v','error','-i',os.environ['TMPDIR']+'/m1ja.aiff','-ac','1','-ar','16000','-f','f32le','-'])
time.sleep(2); t = time.monotonic()
def feed():
    for i in range(0, len(pcm), 2048):
        time.sleep(max(0, t+(i+2048)/64000 - time.monotonic()))
        p.stdin.write(pcm[i:i+2048]); p.stdin.flush()
    p.stdin.close()
threading.Thread(target=feed, daemon=True).start()
rows = [json.loads(l) for l in p.stdout]; p.wait()
print('rows=%d' % len(rows))
for x in rows:
    print(round(x['start'],2), 'draft' if x.get('draft') else 'FINAL', repr(x['src']), '->', repr(x.get('zh')), x.get('error',''))
finals = [x for x in rows if not x.get('draft')]
assert finals and all(x.get('zh') for x in finals), 'finals missing zh'
print('PASS: hybrid mode emits subtitles, %d finals' % len(finals))
