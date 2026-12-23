# Textures du vol 3D : fenêtres, asphalte, boulevard, piste, latérite, herbe, eau, ciel. Usage : textures.py <sortie>
import sys,os; import numpy as np; from PIL import Image,ImageDraw,ImageFilter,ImageFont
O=sys.argv[1]; os.makedirs(O,exist_ok=True); rng=np.random.default_rng(3)
def bruit(n,m,oct=5,s=0,b=4,h=None): # bruit qui se répète sans couture
    r=np.random.default_rng(s); h=h or n; o=np.zeros((h,n)); a=1; t=0
    for k in range(oct):
        g=r.random((b*2**k*max(1,h//n) if h>=n else max(1,b*2**k*h//n),b*2**k)); im=Image.fromarray(np.tile(g,(3,3)).astype(np.float32)); im=np.asarray(im.resize((3*n,3*h),Image.BICUBIC))[h:2*h,n:2*n]; o+=a*im; t+=a; a*=m
    return o/t
def sauve(a,f,**k): Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(f"{O}/{f}",**k)
# fenêtres : 2 x 2 travées, rideaux et reflets différents ; dessinées tête en bas (v monte dans les modèles)
im=Image.new("RGB",(512,512),(168,160,148)); d=ImageDraw.Draw(im); nb=np.asarray(im).astype(float)
for i in range(2):
    for j in range(2):
        x,y=i*256,j*256; 
        for q in range(150): t=q/150; c=(int(38+70*(1-t)),int(56+86*(1-t)),int(72+104*(1-t))); d.line((x+26,y+48+q,x+230,y+48+q),fill=c)
        if (i+j)%2: [d.rectangle((x+26+k*17,y+48,x+38+k*17,y+198),fill=(150-k%3*12,138-k%3*12,118-k%3*10)) for k in range(5)]
        else: [d.line((x+26,y+52+k*9,x+128,y+52+k*9),fill=(120,130,136),width=3) for k in range(16)]
        d.rectangle((x+20,y+42,x+236,y+204),outline=(214,212,204),width=8); d.rectangle((x+124,y+42,x+132,y+204),fill=(214,212,204)); d.rectangle((x+8,y+204,x+248,y+216),fill=(196,190,178)); d.rectangle((x+8,y+216,x+248,y+224),fill=(92,86,78))
        if i!=j: d.rectangle((x+150,y+222,x+214,y+252),fill=(206,206,202),outline=(120,120,118),width=3); d.ellipse((x+168,y+225,x+194,y+250),fill=(90,92,94))
a=np.asarray(im.filter(ImageFilter.GaussianBlur(.6))).astype(float)/255; a*=(.80+.35*bruit(512,.6,5,1))[...,None]; sauve(a[::-1],"fenetres.png")
# asphalte et boulevard (une chaussée : 3 voies de 3,5 m, tuile de 12 m)
def asphalte(n,s): b=bruit(n,.75,6,s,8); g=np.random.default_rng(s).normal(0,.018,(n,n)); v=.225+.075*(b-.5)+g; return np.stack([v*1.0,v*.985,v*.955],-1)
A=asphalte(1024,5); r=A.copy(); X=np.arange(1024)/1024; usure=(np.exp(-((((X*3)%1)-.27)/.07)**2)+np.exp(-((((X*3)%1)-.73)/.07)**2)); r*=(1-.10*usure)[:,None,None]
def bande(r,y,l,x0=0,x1=1024,c=.82): r[int(y-l):int(y+l),x0:x1]=r[int(y-l):int(y+l),x0:x1]*.15+c*.85*(.86+.14*np.random.default_rng(1).random((int(y+l)-int(y-l),x1-x0)))[...,None]*np.array([1,.99,.95])
for v in(1,2): bande(r,1024*v/3,7,0,380)
bande(r,22,7); bande(r,1002,7); sauve(r,"boulevard.png")
sauve(asphalte(512,8),"asphalte.png"); 
b=bruit(512,.7,6,9,4); c=np.stack([.50+.13*(b-.5),.335+.10*(b-.5),.215+.08*(b-.5)],-1)+np.random.default_rng(2).normal(0,.022,(512,512,1)); sauve(c,"laterite.png")
b=bruit(512,.72,7,11,4); b2=bruit(512,.6,4,12,3); c=np.stack([.175+.16*(b-.5)+.10*(b2-.5),.275+.18*(b-.5)+.05*(b2-.5),.085+.07*(b-.5)],-1)+np.random.default_rng(4).normal(0,.02,(512,512,1)); sauve(c,"herbe.png")
b=bruit(512,.7,6,15,8); p=np.full((512,512),.56)+.10*(b-.5); p[::128]*=.72; p[1::128]*=.8; p[:,::128]*=.72; p[:,1::128]*=.8; sauve(np.stack([p,p*.975,p*.93],-1),"dalles.png")
# relief de l'eau
h=.6*bruit(512,.55,5,21,4)+.4*bruit(512,.6,5,22,9); gx,gy=(np.roll(h,-1,1)-np.roll(h,1,1))*26,(np.roll(h,-1,0)-np.roll(h,1,0))*26; n=np.stack([-gx,-gy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); sauve(n*.5+.5,"eau_n.png")
# ombre ronde et étincelle
y,x=np.mgrid[-1:1:128j,-1:1:128j]; q=np.clip(1-np.hypot(x,y),0,1); e=np.ones((128,128,4)); e[...,3]=q**1.5; sauve(e,"halo.png"); e[...,:3]=0; e[...,3]=np.clip(q*1.6,0,1)**1.3*.62; sauve(e,"ombre.png")
# ciel : dégradé réaliste, voile et cumulus (panorama)
W,H=4096,2048; el=np.linspace(np.pi/2,-np.pi/2,H)[:,None]; az=np.linspace(-np.pi,np.pi,W,endpoint=False)[None]; S=np.array([.62,.42,.66]); S/=np.linalg.norm(S); D=np.stack(np.broadcast_arrays(np.cos(el)*np.sin(az),np.sin(el),-np.cos(el)*np.cos(az)),-1); mu=np.clip((D*S).sum(-1),-1,1); hz=np.clip(D[...,1],0,1)
z=np.array([.13,.30,.62]); ho=np.array([.70,.80,.90]); k=(1-hz)**3.2; C=z*(1-k[...,None])+ho*k[...,None]; C+=np.array([1.,.78,.5])*(.30*np.clip(mu,0,1)**12+.55*np.clip(mu,0,1)**160)[...,None]; C=np.where(mu[...,None]>.9996,1.6,C)
def ech(t,u,v): n=t.shape[0]; u=(u*n)%n; v=(v*n)%n; i,j=u.astype(int)%n,v.astype(int)%n; fu,fv=u-np.floor(u),v-np.floor(v); i1,j1=(i+1)%n,(j+1)%n; return (t[j,i]*(1-fu)+t[j,i1]*fu)*(1-fv)+(t[j1,i]*(1-fu)+t[j1,i1]*fu)*fv
N=bruit(2048,.56,8,31,5); N2=bruit(1024,.5,6,33,3); inv=1/np.maximum(D[...,1]+.055,.03); U,Vv=D[...,0]*inv,D[...,2]*inv
def dens(du=0,dv=0): return np.clip((.72*ech(N,(U+du)*.075,(Vv+dv)*.075)+.28*ech(N2,(U+du)*.03,(Vv+dv)*.03)-.535)*7.5,0,1)
dn=dens(); om=np.clip(.55*dens(S[0]*.35,S[2]*.35)+.45*dens(S[0]*.9,S[2]*.9),0,1); lu=1.02-.42*om*dn; cl=lu[...,None]*np.array([1.,.985,.96])+np.array([.0,.012,.035])*om[...,None]+.22*(np.clip(mu,0,1)**10*(1-dn))[...,None]; f=np.clip(D[...,1]/.10,0,1)**.8; a=(dn**.8*f)[...,None]; ci=np.clip((ech(N,U*.02+.3,Vv*.055)-.5)*2.4,0,.45)*f; C=C*(1-ci[...,None])+.97*ci[...,None]; C=C*(1-a)+cl*a
bas=np.clip(-D[...,1]*9,0,1)[...,None]; C=C*(1-bas)+np.array([.50,.56,.56])*bas; Image.fromarray((np.clip(C,0,1)*255).astype(np.uint8)).save(f"{O}/ciel.jpg",quality=93)
