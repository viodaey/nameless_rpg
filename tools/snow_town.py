"""The town below as it was in the endless winter: the same square under snow, and houses with snow on the roof.
  python tools/snow_town.py <game folder>
Draws the square again without its glow, in a folder that is thrown away. Doesn't touch any scene."""
import os, shutil, sys, tempfile, numpy as np
from PIL import Image
from scipy import ndimage as nd
R=sys.argv[1]+'/textures/story/'
sys.path.insert(0,sys.argv[1]+'/tools/story_maps')
import build
T=tempfile.mkdtemp(); shutil.copytree(R,T+'/tex'); build.TEX=T+'/tex'; build.SCN=T
build.Canvas.glow=lambda *a,**k: None
build.undertown()
def ramp(l,cols):
    c=np.array([[int(h[i:i+2],16) for i in(0,2,4)] for h in cols.split()],float); x=np.clip(l,0,1)*(len(c)-1); i=np.minimum(x.astype(int),len(c)-2); f=(x-i)[...,None]
    return c[i]*(1-f)+c[i+1]*f
a=np.array(Image.open(T+'/tex/undertown.png').convert('RGB')).astype(float); l=np.minimum(a.mean(2),a[...,2]*1.06)
void=nd.binary_opening(l<24,iterations=3); wall=(a[...,0]-a[...,2]>14)&(a[...,0]>1.22*a[...,2])&~void
yy,xx=np.mgrid[:a.shape[0],:a.shape[1]]; floor=~void&~wall
out=np.where(void[...,None],ramp(l/40,'1a2138 28324e'),ramp((l-30)/62,'8695b4 a9b7d0 c6d2e4 dde6f2'))
out=np.where(wall[...,None],ramp((l-30)/110,'39435f 5a6885 8b9ab6 dfe8f4'),out)
Image.fromarray(np.clip(out,0,255).astype('uint8')).quantize(48,dither=0).convert('RGB').save(R+'undertown_then.png',optimize=True)
for n,roof in(('house',.55),('shack',.5)):
    h=np.array(Image.open(R+'town_then_%s.png'%n).convert('RGBA')); H,W=h.shape[:2]; al=h[...,3]>0; f=h[...,:3].astype(float); L=f.mean(2)/255
    top=np.array([np.argmax(al[:,x]) if al[:,x].any() else H for x in range(W)]); y=np.arange(H)[:,None]
    depth=(y-top[None])/(H*roof); rng=np.random.RandomState(3); w=np.interp(np.arange(W),np.arange(0,W+6,6),rng.uniform(-.12,.12,len(np.arange(0,W+6,6))))
    m=al&(depth<.8+w[None])&(depth>=.03)&(L>.16)
    f=np.where(m[...,None],ramp(L*1.5,'8fa0c0 c3d0e6 eef4fc'),f*np.array([.82,.88,1.05])); h[...,:3]=np.clip(f,0,255); Image.fromarray(h).save(R+'town_snow_%s.png'%n,optimize=True)
shutil.rmtree(T)
