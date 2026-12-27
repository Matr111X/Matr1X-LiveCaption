from PIL import Image,ImageDraw,ImageFilter
import numpy as np, tempfile,subprocess,os,re,xml.etree.ElementTree as ET
from pathlib import Path
master=ET.parse(Path.home()/'M1X-5-final.svg').getroot()
S=2;N=1024*S
y,x=np.ogrid[:N,:N];x=x.astype('f')/S;y=y.astype('f')/S
def mask():return Image.new('L',(N,N))
def tile(i):
 m=mask();d=ImageDraw.Draw(m);p=[]
 for a in np.linspace(0,np.pi*2,1600):
  u,v=np.cos(a),np.sin(a);r=(412-i)/(abs(u)**5+abs(v)**5)**.2;p.append(((512+u*r)*S,(512+v*r)*S))
 d.polygon(p,255);return m
def grad(t,colors):
 return Image.fromarray(np.stack([np.interp(t,np.linspace(0,1,len(colors)),c).astype('uint8') for c in zip(*colors)],-1))
def glow(cx,cy,r):return np.exp(-((x-cx)**2+(y-cy)**2)/r**2)
base=Image.new('RGBA',(N,N));sil=tile(0)
def paint(img,m):base.paste(img,(0,0,N,N),m)
paint((0,0,0,100),sil.filter(ImageFilter.GaussianBlur(15*S)).transform((N,N),Image.Transform.AFFINE,(1,0,0,0,1,-15*S)))
paint(grad((y+x*.2-120)/900,[(170,163,147),(64,62,59),(15,15,15),(52,50,49)]),sil)
background=grad(.76*glow(288,62,420)+.24*glow(848,788,400),[(11,12,15),(34,34,36),(79,77,75)])
paint(background,tile(5))
metal=grad((y+.32*(x-512)-165)/650,[(208,157,90),(255,234,184),(231,191,122),(255,224,160),(188,134,67)])
for small in [False,True]:
 canvas=base.copy();m=mask();d=ImageDraw.Draw(m)
 for path in master:
  for segment in path.attrib['d'].split('M')[1:]:
   nums=list(map(float,re.findall(r'[\d.]+',segment)));points=[((a-71.5)*6.15*S+512*S,(b-56.5)*6.15*S+424*S) for a,b in zip(nums[::2],nums[1::2])]
   if 'Z' in segment:d.polygon(points,255)
   else:d.line(points,255,width=S*(41 if small else 27),joint='curve')
 for a,b,cy in [(251,451,715),(479,773,715),(317,574,786),(602,707,786)]:
  r=21 if small else 16;d.rounded_rectangle((a*S,(cy-r)*S,b*S,(cy+r)*S),r*S,255)
 canvas.paste((0,0,0,190),(0,0,N,N),m.filter(ImageFilter.GaussianBlur(6*S)).transform((N,N),Image.Transform.AFFINE,(1,0,0,0,1,-6*S)))
 canvas.paste(metal,(0,0,N,N),m)
 if small:mini=canvas
 else:big=canvas;canvas.resize((1024,1024),Image.Resampling.LANCZOS).save('LiveCaption.png');canvas.resize((384,384),Image.Resampling.LANCZOS).save('IconPreview.png')
with tempfile.TemporaryDirectory(dir=os.environ['TMPDIR']) as t:
 folder=Path(t)/'LiveCaption.iconset';folder.mkdir()
 # macOS masks full-bleed artwork; transparent padding adds a second white tile.
 def full(im):
  rgb=background.copy();rgb.paste(im,mask=tile(40))
  return rgb.crop((110*S,110*S,914*S,914*S))
 mini,big=full(mini),full(big)
 for n in (16,32,128,256,512):
  for scale in (1,2):
   k=n*scale;im=(mini if k<=64 else big).resize((k,k),Image.Resampling.LANCZOS);im.save(folder/f'icon_{n}x{n}{"@2x" if scale==2 else ""}.png')
 subprocess.run(['iconutil','-c','icns',str(folder),'-o','LiveCaption.icns'],check=True)
assert Image.open('LiveCaption.icns').size==(1024,1024)
