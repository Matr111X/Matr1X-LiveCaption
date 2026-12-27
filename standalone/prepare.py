from pathlib import Path
import imageio_ffmpeg,shutil,subprocess as sp,os
os.chdir(Path(__file__).resolve().parent)
a=Path('out/Matr1X LiveCaption.app/Contents');r=a/'Resources';v=Path.home()/'.hermes/matr1xvoice'
(a/'MacOS').mkdir(exist_ok=True,parents=True);r.mkdir(exist_ok=True,parents=True)
assert not (r/'model').exists()
shutil.copyfile(v/'silero_vad.onnx',r/'silero_vad.onnx')
shutil.copy(imageio_ffmpeg.get_ffmpeg_exe(),r/'ffmpeg')
rt=r/'runtime';(rt/'bin').mkdir(exist_ok=True,parents=True)
shutil.copy('runtime/bin/python3.12',rt/'bin/python3.12')
shutil.copytree('runtime/lib',rt/'lib',dirs_exist_ok=True,symlinks=True,ignore=shutil.ignore_patterns('__pycache__','*.pyc','pip','pip-*.dist-info','*.a','.DS_Store','pkgconfig','*.tbd.in','numba','llvmlite','scipy','numba-*.dist-info','llvmlite-*.dist-info','scipy-*.dist-info','libonnxruntime.*.dylib'))
# Segment timestamps come from Silero. Word alignment alone needs SciPy/Numba.
t=rt/'lib/python3.12/site-packages/mlx_whisper/transcribe.py'
s=t.read_text();line='from .timing import add_word_timestamps'
assert s.count(line)==1 and s.count('                    add_word_timestamps(')==1
t.write_text(s.replace(line,'').replace('                    add_word_timestamps(', '                    '+line+'\n                    add_word_timestamps('))
lib=rt/'lib/libpython3.12.dylib'
sp.run(['/usr/bin/install_name_tool','-id','@rpath/libpython3.12.dylib',lib],check=True)
cfg=next((rt/'lib/python3.12').glob('_sysconfigdata*.py'))
import re
cfg.write_text(re.sub(r'/Users/[^/]+/Matr1xLiveCaption/\.pack/py/[^/\"\s]+','/runtime',cfg.read_text()))
for path in [r/'ffmpeg',rt/'bin/python3.12',lib]:
 sp.run(['codesign','-f','--sign',Path('../signer.sha1').read_text().strip(),'--timestamp=none',path],check=True)
