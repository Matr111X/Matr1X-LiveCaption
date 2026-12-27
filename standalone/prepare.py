from pathlib import Path
import imageio_ffmpeg,shutil,subprocess as sp,os
os.chdir(Path(__file__).resolve().parent)
a=Path('Matr1X LiveCaption.app/Contents');r=a/'Resources';v=Path.home()/'.hermes/matr1xvoice';m=Path((v/'model.path').read_text().strip())
(a/'MacOS').mkdir(exist_ok=True,parents=True);(r/'model').mkdir(exist_ok=True,parents=True)
for n in ['config.json','weights.safetensors','README.md']:shutil.copyfile(m/n,r/'model'/n)
shutil.copyfile(v/'silero_vad.onnx',r/'silero_vad.onnx')
shutil.copy(imageio_ffmpeg.get_ffmpeg_exe(),r/'ffmpeg')
rt=r/'runtime';(rt/'bin').mkdir(exist_ok=True,parents=True)
shutil.copy('runtime/bin/python3.12',rt/'bin/python3.12')
shutil.copytree('runtime/lib',rt/'lib',dirs_exist_ok=True,symlinks=True,ignore=shutil.ignore_patterns('__pycache__','*.pyc','pip','pip-*.dist-info','*.a','.DS_Store','pkgconfig','*.tbd.in'))
lib=rt/'lib/libpython3.12.dylib'
sp.run(['install_name_tool','-id','@rpath/libpython3.12.dylib',lib],check=True)
cfg=next((rt/'lib/python3.12').glob('_sysconfigdata*.py'))
import re
cfg.write_text(re.sub(r'/Users/[^/]+/Matr1xLiveCaption/\.pack/py/[^/\"\s]+','/runtime',cfg.read_text()))
for path in [r/'ffmpeg',rt/'bin/python3.12',lib]:
 sp.run(['codesign','-f','--sign',Path('../signer.sha1').read_text().strip(),'--timestamp=none',path],check=True)
