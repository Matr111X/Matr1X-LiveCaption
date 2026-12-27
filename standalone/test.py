from pathlib import Path
import os,sys,json,subprocess as sp,tempfile,plistlib
p=Path(sys.argv[1]).resolve()/'Contents';r=p/'Resources';py=r/'runtime/bin/python3.12';ff=r/'ffmpeg'
assert py.is_file() and ff.is_file() and not (r/'model').exists()
model=Path.home()/'Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1'
assert json.loads((model/'config.json').read_text())['quantization']['bits']==8
assert sum(f.stat().st_size for f in p.rglob('*') if f.is_file()) < 700_000_000
for f in [r/'engine.py',p/'MacOS/LiveCaption']:
 data=f.read_bytes()
 for token in [b'.hermes/',b'auth.json',b'/opt/homebrew/',str(Path.home()).encode()+b'/']:assert token not in data,(f,token)
for f in p.rglob('*'):
 if f.is_symlink():assert f.resolve().is_relative_to(p) and f.exists(),f
 assert f.name not in {'auth.json','signer.sha1','.env','.DS_Store','model.path','pyvenv.cfg'}
with tempfile.TemporaryDirectory(dir=os.environ['TMPDIR']) as d:
 env=dict(M1X_MODEL=str(model),HOME=d,PATH='/usr/bin:/bin',TMPDIR=d,HF_HUB_OFFLINE='1',LANG='en_US.UTF-8')
 def run(cmd,data=b''):return sp.check_output(cmd,env=env,cwd=d,input=data,timeout=120)
 raw=bytes(64000)
 for lang in ['ja','ru','de']:
  raw+=run([ff,'-v','error','-i',Path(os.environ['TMPDIR'])/f'm1{lang}.aiff','-ac','1','-ar','16000','-f','f32le','-'])+bytes(80000)
 for kind in ['file','live']:
  rows=[json.loads(x) for x in run([py,'-I','-B',r/'engine.py','auto','local','normal',kind,'stream'],raw).splitlines()]
  langs=list(dict.fromkeys(x['lang'] for x in rows if not x.get('draft')));print(kind,langs);assert langs==['ja','ru','de']
 assert not (Path(d)/'.hermes').exists()
print('PASS: portable runtime, offline inference, multilingual input')
