"""Free cloud-path test: route translate() at a local SSE server and feed in real time."""
import http.server, threading, json, os, subprocess as sp, sys, time
from pathlib import Path
r=Path(sys.argv[1]).resolve()/'Contents/Resources'
engine=Path(sys.argv[2]).resolve() if len(sys.argv)>2 else r/'engine.py'
clip=sys.argv[3] if len(sys.argv)>3 else 'm1stream'
model=Path.home()/'Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1'
seen=[]
meta=[]
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def do_POST(self):
        n=int(self.headers.get('Content-Length',0));req=json.loads(self.rfile.read(n))
        text=json.loads(req['messages'][1]['content'])['current'];seen.append(text)
        meta.append((req.get('model'), 'thinking' in req))
        chunk=json.dumps({'choices':[{'delta':{'content':'【'+text+'】'}}]},ensure_ascii=False)
        self.send_response(200);self.send_header('Content-Type','text/event-stream');self.send_header('Connection','close');self.end_headers()
        self.wfile.write(('data: '+chunk+'\n\n').encode());self.wfile.write(b'data: [DONE]\n\n');self.wfile.flush();self.close_connection=True
    def log_message(self,*a):pass
srv=http.server.HTTPServer(('127.0.0.1',0),H);threading.Thread(target=srv.serve_forever,daemon=True).start()
env=dict(os.environ,M1X_MODEL=str(model),HF_HUB_OFFLINE='1',M1X_TRANSLATE_URL='http://127.0.0.1:%d/v1/chat/completions'%srv.server_address[1],M1X_TRANSLATE_MODEL='moonshot-v1-8k')
pcm=sp.check_output([r/'ffmpeg','-v','error','-i',Path(os.environ['TMPDIR'])/f'{clip}.aiff','-ac','1','-ar','16000','-f','f32le','-'])
p=sp.Popen([r/'runtime/bin/python3.12','-I','-B',engine,'auto','kimi','fast','live','stream'],stdin=sp.PIPE,stdout=sp.PIPE,env=env)
p.stdin.write(b'test-key\n');p.stdin.flush();time.sleep(4);t=time.monotonic()
def feed():
    for i in range(0,len(pcm),2048):
        time.sleep(max(0,t+(i+2048)/64000-time.monotonic()));p.stdin.write(pcm[i:i+2048]);p.stdin.flush()
    p.stdin.close()
threading.Thread(target=feed,daemon=True).start()
rows=[json.loads(l) for l in p.stdout];p.wait()
finals=[x for x in rows if not x.get('draft')]
drafts=[x for x in rows if x.get('draft')]
print('rows=%d finals=%d drafts=%d requests=%d'%(len(rows),len(finals),len(drafts),len(seen)))
for x in rows:print(round(x['start'],2),'draft' if x.get('draft') else 'FINAL',repr(x['src']),repr(x.get('zh')))
assert len(finals)>=1 and all(f['zh']=='【'+f['src']+'】' for f in finals)
cached=sum(1 for f in finals if f['src'] in seen)
print('finals served from cache:',cached,'of',len(finals))
assert cached>=1 and len(seen)<len(drafts)+len(finals), 'no cache reuse observed'
assert meta and all(m=='moonshot-v1-8k' and not t for m,t in meta), meta
print('model passthrough:',meta[:2])
print('PASS: final translation reused cache, generic model, no deepseek thinking field')
