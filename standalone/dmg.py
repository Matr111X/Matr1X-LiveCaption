from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import dmgbuild,os,math,random,subprocess
os.chdir(Path(__file__).resolve().parent)
name='Matr1X LiveCaption.app';out=Path.home()/'Downloads/Matr1X-LiveCaption-2.0-Standalone-arm64-R5.dmg'
W,H=720,604
positions={name:(174,239),'Applications':(546,239),'说明.txt':(617,385)}
k=3
im=Image.new('RGB',(W*k,H*k));p=im.load();rng=random.Random(5)
for y in range(im.height):
 for x in range(im.width):
  u=x/k;v=y/k;noise=rng.gauss(0,1.4)
  if v<142:
   t=math.exp(-((u-563)**2+(v-99)**2)/17600);rgb=(18+40*t,19+25*t,22+7*t)
  else:
   t=.62*(v-142)/(H-142)+.38*abs(u-360)/360;rgb=(254-14*t,250-21*t,240-33*t)
  p[x,y]=tuple(round(c+noise) for c in rgb)
d=ImageDraw.Draw(im);gold='#EAC88D';ink='#242121';fontdir='/System/Library/Fonts/'
def line(points,w=1,c=gold):d.line([(round(a*k),round(b*k)) for a,b in points],c,round(w*k),joint='curve')
def txt(x,y,s,n,c,style=0):
 f=ImageFont.truetype(fontdir+'HelveticaNeue.ttc',round(n*k),index=style);d.text((x*k,y*k),s,font=f,fill=c,anchor='lm')
# Fine gold strands converge like a voice waveform.
for i in range(42):
 a=i/41;pts=[]
 for u in range(305,723):
  t=(u-305)/415
  h=math.exp(-((t-.69)/.31)**2)
  v=77+h*(43*math.sin(t*12.8+3.7*a)+16*math.sin(t*20-3*a))+(a-.5)*11*min(1,t*5)
  pts.append((u,v))
 level=.25+.75*(1-a)**1.5
 line(pts,.48,tuple(round(b+(c-b)*level) for b,c in zip((26,23,23),(255,219,150))))
txt(40,33,'Matr1X',16,gold,1);txt(40,78,'LiveCaption',42,'#FFFAEF',1);txt(42,116,'2.0    /    Apple Silicon    /    macOS 26+',13,'#DDD5C9')
line([(0,142),(720,142)],1.4,'#D7AF72')
line([(306,239),(414,239)],2.5,'#876433');line([(400,225),(414,239),(400,253)],2.5,'#876433')
line([(40,331),(680,331)],.75,'#CBBDA7')
for scale in [1,2]:
 art=im.resize((W*scale,H*scale),Image.Resampling.LANCZOS)
 for x,y in positions.values():
  assert min(min(art.getpixel(((x+j)*scale,(y+55)*scale))) for j in range(-85,86))>170
 art.save('Install'+('@2x' if scale==2 else '')+'.png')
subprocess.run(['swift','Labels.swift'],check=True)
if os.getenv('ART_ONLY'):quit()
assert not out.exists()
dmgbuild.build_dmg(str(out),'Matr1X LiveCaption 2.0 R5',settings=dict(format='ULFO',size='3000000000',files=[name,'说明.txt'],symlinks={'Applications':'/Applications'},icon_locations=positions,background=str(Path('Install.png').resolve()),icon='src/LiveCaption.icns',window_rect=((180,120),(W,H)),icon_size=86,text_size=13))
