"""Cuts sheets of new monsters into what the game needs: four painted poses for battle, and a small walk for the map.
  python tools/new_monsters.py [names]        (needs numpy, pillow, scipy and matplotlib)
The sheets are in tools/monster_sheets. Battle: rows of four poses (idle, windup, strike, hurt), facing left.
Map: rows of four walk phases, facing left. The far legs are painted bright cyan, so that they can be made dark here."""
import os, sys, tempfile
import numpy as np
import matplotlib.colors as mc
from PIL import Image
from scipy import ndimage as nd

R=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))+os.sep
SHEETS=os.path.join(R,'tools','monster_sheets','')
SF=os.path.join(R,'enemy_spriteframes','')
TX=os.path.join(R,'enemy_resources','enemy_texturefiles','')

def res(p): return 'res://'+os.path.relpath(p,R).replace(os.sep,'/')

def frames_tres(png,out,cw,ch,anims):
    cells=[];
    for _,fs,_,_ in anims:
        for c in fs:
            if c not in cells: cells.append(c)
    s='[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="%s" id="1"]\n'%res(png)
    for i,(x,y) in enumerate(cells): s+='\n[sub_resource type="AtlasTexture" id="f%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, %d, %d, %d)\n'%(i,x*cw,y*ch,cw,ch)
    s+='\n[resource]\nanimations = ['+', '.join('{\n"frames": ['+', '.join('{\n"duration": 1.0,\n"texture": SubResource("f%d")\n}'%cells.index(c) for c in fs)+'],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'%('true' if lp else 'false',n,sp) for n,fs,sp,lp in anims)+']\n'
    open(out,'w').write(s)

def cut_big(spec,n=4):
    path,row,rows=spec; im=np.array(Image.open(path).convert('RGBA')); al=im[...,3]
    lab,k=nd.label(al>100); sz=nd.sum(al>100,lab,range(1,k+1)); big=np.argsort(sz)[::-1][:n*rows]+1
    c={b:nd.center_of_mass(lab==b) for b in big}; big=sorted(big,key=lambda b:c[b][0])[row*n:row*n+n]; big=sorted(big,key=lambda b:c[b][1]); out=[]
    rest=(al>100)&~np.isin(lab,big); d0=nd.distance_transform_edt(~rest)
    for b in big:
        m=lab==b; d=nd.distance_transform_edt(~m); q=im.copy(); q[(d>2.5)|(al<10)|((d0<d)&~m)]=0; out.append(q)
    return out

def painted2(src,png,tres,mode='feet',base=False):
    ps=cut_big(src); info=[]
    G=max(np.where(q[...,3]>100)[0].max()+1 for q in ps)
    for q in ps:
        ys,xs=np.where(q[...,3]>100); y1=ys.max()+1
        if mode=='feet': f=xs[ys>y1-(y1-ys.min())*.09]; cx=(f.min()+f.max())/2
        else: cx=(xs.min()+xs.max())/2
        info.append((xs.min(),ys.min(),xs.max()+1,G if base else y1,cx))
    half=int(max(max(a[4]-a[0],a[2]-a[4]) for a in info))+6; h=max(a[3]-a[1] for a in info)+10
    S=Image.new('RGBA',(half*8,h))
    for i,(q,a) in enumerate(zip(ps,info)):
        x0=int(a[4])-half; S.paste(Image.fromarray(q).crop((x0,a[3]-h+4,x0+half*2,a[3]+4)),(i*half*2,0))
    S.save(png); frames_tres(png,tres,half*2,h,[('idle',[(0,0)],5,True),('windup',[(1,0)],5,False),('strike',[(2,0)],5,False),('hurt',[(3,0)],5,False)])
    print(png.split('/')[-1],S.size)

def runs(v,g):
    ix=np.where(v)[0]; s=np.split(ix,np.where(np.diff(ix)>g)[0]+1); return [(q[0],q[-1]+1) for q in s if len(q)>12]

def hsv(p): return mc.rgb_to_hsv(p[...,:3]/255.)

def walk(src,hh,nc,far,mark='cyan',order=range(8),leg=.45,idle=None,ref_i=2,low=False):
    # idle: None = a walk frame as it is, 'side' = drop the lifted far leg, 'front' = copy the standing leg to the other side
    a=np.array(Image.open(src).convert('RGBA')); m=a[...,3]>127
    # clean tiny specks
    lab,k=nd.label(m); sz=nd.sum(m,lab,range(1,k+1)); m=np.isin(lab,np.where(sz>400)[0]+1)
    boxes=[]
    for y0,y1 in runs(m.any(1),3):
        c=runs(m[y0:y1].any(0),3); assert len(c)==4,(src,c); boxes+=[(x0,y0,x1,y1) for x0,x1 in c]
    fr=[]
    ks=np.median([np.where(m[y0:y1,x0:x1].any(1))[0].size for x0,y0,x1,y1 in boxes]); K=hh/ks
    for bi,(x0,y0,x1,y1) in enumerate(boxes+[boxes[ref_i]]):
        p=a[y0:y1,x0:x1].astype(float); mm=m[y0:y1,x0:x1]; p[...,3]*=mm
        if far is not None:
            h=hsv(p); H=h[...,0]*360; yy=np.arange(y1-y0)[:,None]/(y1-y0)
            sel=((H>180)&(H<212)&(h[...,1]>.6)&(h[...,2]>.28)) if mark=='cyan' else ((H>300)&(H<345)&(h[...,1]>.6)&(h[...,2]>.28))
            sel&=(yy>leg)
            sel|=nd.binary_dilation(sel,iterations=2)&(((H>170)&(H<215)) if mark=='cyan' else ((H>290)&(H<350)))&(h[...,1]>.35)&(yy>leg)
            if bi==len(boxes) and idle:
                p[nd.binary_dilation(sel,iterations=9 if idle=='side' else 5)&(yy>(.72 if idle=='side' else .80)),3]=0
                p[sel,3]=0
                if idle=='side':
                    t=int((y1-y0)*.80); sh=int((x1-x0)*.09); q=p[t:].copy()
                    e=(p[t:,sh:,3]<128)&(q[:,:-sh,3]>127); n=q[:,:-sh].copy(); n[...,:3]*=.7; p[t:,sh:][e]=n[e]
                if idle=='front':
                    o=p[...,3]>127; t=int((y1-y0)*.82); xs=np.where(o[t-8])[0]; X=np.where(o[t:].any(0))[0]
                    c=(xs[0]+xs[-1])/2; q=p[t:].copy(); w=p.shape[1]
                    for x in range(w):
                        k=int(round(2*c-x))
                        if 0<=k<w:
                            e=(p[t:,x,3]<128)&(q[:,k,3]>127); p[t:,x][e]=q[:,k][e]
            v=h[...,2][sel]; p[sel,:3]=np.array(far)[None]*(.55+.5*v[:,None])
        al=p[...,3]/255; H_=y1-y0; W_=x1-x0; sz2=(round(W_*K),round(H_*K))
        A=np.asarray(Image.fromarray((al*255).astype('uint8')).resize(sz2,Image.BOX))/255.
        C=np.stack([np.asarray(Image.fromarray((p[...,i]*al).astype('uint8')).resize(sz2,Image.BOX)) for i in range(3)],-1)/np.maximum(A,.05)[...,None]
        fr.append([np.clip(C,0,255),A>.5])
    fr=[fr[i] for i in order]+[fr[-1]]
    # align every frame on the upper body of the first
    W=max(f[1].shape[1] for f in fr)+24; Hh=max(f[1].shape[0] for f in fr); 
    def put(f,x):
        g=np.zeros((Hh,W,3)); mm=np.zeros((Hh,W),bool); h,w=f[1].shape; g[Hh-h:,x:x+w]=f[0]*f[1][...,None]; mm[Hh-h:,x:x+w]=f[1]; return g,mm
    ref=put(fr[0],12); top=slice(int(Hh*.55),None) if low else slice(0,int(Hh*.55)); out=[ref]   # low: whoever flaps is lined up on the body
    for f in fr[1:]:
        best=min(range(0,W-f[1].shape[1]+1),key=lambda x:np.abs(put(f,x)[0][top]-ref[0][top]).sum()); out.append(put(f,best))
    allp=np.concatenate([g[mm] for g,mm in out]).astype('uint8')
    PAL=np.array(Image.fromarray(allp.reshape(1,-1,3)).quantize(nc,method=0,kmeans=3).getpalette()[:nc*3]).reshape(-1,3)
    out=[(PAL[((g.reshape(-1,1,3)-PAL[None])**2).sum(2).argmin(1)].reshape(g.shape),mm) for g,mm in out]
    return out

def finish(sets,ch=None,center=None,lift=0,legrow=.70):
    """sets: list of frame lists -> same-size cells with outline, plus a breathing frame"""
    rows=[]
    ext=[]
    for fs in sets:
        u=np.any([mm for _,mm in fs],0); xs=np.where(u.any(0))[0]; ys=np.where(u.any(1))[0]; ext.append((xs[0],xs[-1]+1,ys[0],u.shape[0]))
    if center is None: center=lambda fs,e:(e[0]+e[1])/2
    half=max(max(center(fs,e)-e[0],e[1]-center(fs,e)) for fs,e in zip(sets,ext)); cw=int(np.ceil(half))*2+4; H=max(e[3]-e[2] for e in ext)+3+lift
    ch=ch or H+H%2; assert H<=ch,(H,ch)
    for fs,e in zip(sets,ext):
        cs=[]
        def cell(q,mm,dy=0):
            g=np.zeros((ch,cw,4),'uint8'); c=center(fs,e); ox=int(round(cw/2-c)); hh=mm.shape[0]
            for y,x in zip(*np.where(mm)): g[ch-1-lift-hh+y+dy,x+ox]=(*q[y,x],255)
            kk=g[...,3]>0; o=np.zeros_like(kk); o[1:]|=kk[:-1]; o[:-1]|=kk[1:]; o[:,1:]|=kk[:,:-1]; o[:,:-1]|=kk[:,1:]; g[o&~kk]=(22,20,34,255); return Image.fromarray(g)
        for q,mm in fs: cs.append(cell(q,mm))
        q,mm=fs[-1]; r=int(mm.shape[0]*legrow); q2,m2=q.copy(),mm.copy(); q2[1:r+1]=q[:r]; m2[1:r+1]=mm[:r]; q2[0]=0; m2[0]=False
        cs.append(cell(q2,m2)); rows.append(cs)
    return rows,cw,ch

def save(rows,png):
    w,h=rows[0][0].size; S=Image.new('RGBA',(w*len(rows[0]),h*len(rows)))
    for y,r in enumerate(rows):
        for x,c in enumerate(r): S.paste(c,(x*w,y*h))
    S.save(png); print(os.path.basename(png),S.size)

def P(i,sub):
    d=TX+NEW[i]['folder']+os.sep+sub; os.makedirs(d,exist_ok=True); return d+os.sep+i+'.png'

def row(sheet,r):
    """one row of a walk sheet as a picture of its own"""
    im=Image.open(SHEETS+sheet+'.png').convert('RGBA'); m=np.asarray(im)[...,3]>127
    lab,k=nd.label(m); sz=nd.sum(m,lab,range(1,k+1)); m=np.isin(lab,np.where(sz>400)[0]+1)
    y0,y1=runs(m.any(1),2)[r]; a=np.asarray(im).copy(); a[~m]=0
    o=os.path.join(tempfile.gettempdir(),'%s_%d.png'%(sheet,r)); Image.fromarray(a[max(0,y0-4):y1+4]).save(o); return o

def step(i,frames,fps=7.5,fly=False,**k):
    rows,cw,ch=finish([frames],**k); save(rows,P(i,'map')); n=len(frames)-1
    frames_tres(P(i,'map'),SF+i+'_map.tres',cw,ch,[('idle',[(x,0) for x in range(n)] if fly else [(n,0),(n+1,0)],fps*.7 if fly else 1.6,True),('run',[(x,0) for x in range(n)],fps,True)])

# battle: (sheet, row, rows on the sheet). map: (sheet, row). high: on the map, in pixels. far: colour of the far legs
NEW={
 'mole':{'folder':'beasts','battle':('mole_turtle',0,2),'map':('walk_1',0),'high':26,'colors':16,'far':(44,28,24),'idle':'side','fps':8},
 'turtle':{'folder':'beasts','battle':('mole_turtle',1,2),'map':('walk_1',1),'high':30,'colors':20,'far':(52,58,28),'fps':5,'mid':True},
 'salamander':{'folder':'beasts','battle':('salamander_moth',0,2),'map':('walk_1',2),'high':25,'colors':18,'far':(34,26,28),'fps':9,'mid':True},
 'cloudsheep':{'folder':'beasts','battle':('sheep_ray',0,2),'map':('walk_2',0),'high':26,'colors':16,'far':(34,38,58),'fps':6,'mid':True},
 'skyray':{'folder':'beasts','battle':('sheep_ray',1,2),'map':('walk_2',1),'high':24,'colors':16,'far':None,'fps':6,'mid':True,'fly':True},
 'moth':{'folder':'beasts','battle':('salamander_moth',1,2),'map':('walk_1',3),'high':30,'colors':18,'far':None,'fps':9,'mid':True,'fly':True},
}

def make(i):
    n=NEW[i]; s,r,rows=n['battle']; mid=n.get('mid',False)
    painted2((SHEETS+s+'.png',r,rows),P(i,'painted'),SF+i+'_battle.tres','mid' if mid else 'feet',mid)
    frames=walk(row(*n['map']),n['high'],n['colors'],n['far'],order=range(4),ref_i=1,idle=n.get('idle'),low=n.get('fly',False))
    step(i,frames,n['fps'],n.get('fly',False),**({'lift':5} if n.get('fly') else {}))

def weathercock():
    """The boss of the last city: painted like the others, and it only stands still on the map"""
    os.makedirs(TX+'beasts'+os.sep+'painted',exist_ok=True)
    painted2((SHEETS+'weathercock.png',0,1),TX+'beasts'+os.sep+'painted'+os.sep+'weathercock.png',SF+'weathercock_battle.tres')
    qs=cut_big((SHEETS+'weathercock.png',0,1))
    def small(q,h,dark=1.):
        im=Image.fromarray(q); im=im.crop(im.getchannel('A').point(lambda v:255 if v>100 else 0).getbbox())
        w=round(im.width*h/im.height); a=np.asarray(im).astype(float); a[...,:3]*=a[...,3:]/255
        a=np.stack([np.asarray(Image.fromarray(a[...,i].astype('f')).resize((w,h),Image.BOX)) for i in range(4)],-1); s=a[...,3]>120
        c=np.clip(a[...,:3]/np.maximum(a[...,3:],1)*255*dark,0,255).astype('uint8'); c=np.asarray(Image.fromarray(c).quantize(28,dither=0).convert('RGB'))
        return Image.fromarray(np.dstack([c*s[...,None],s*np.uint8(255)]))
    h=92; im=small(qs[0],h); w=im.width; o=TX+'beasts'+os.sep+'map'+os.sep+'weathercock.png'; im.save(o)
    # afterwards: with its head down, and the light out of it
    small(qs[2],66,.78).save(R+'textures'+os.sep+'story'+os.sep+'sky_cock_asleep.png')
    frames_tres(o,SF+'weathercock_map.tres',w,h,[('idle',[(0,0)],2,True),('run',[(0,0)],2,True)])

if __name__=='__main__':
    if sys.argv[1:]==['weathercock']: weathercock(); sys.exit()
    for i in sys.argv[1:] or NEW: make(i)
