# Les 12 avions du hangar en 3D, aux proportions réelles. Repère : 100 = la longueur, x vers le nez, y vers le haut, z vers l'aile droite.
# La peinture vient du jeu : les UV visent l'image que le jeu peint pour chaque compagnie (voir lib/trois_d/livree.dart).
import numpy as np,json,struct,sys,os
SOR=sys.argv[1]; pi=np.pi
# --- l'image de la peinture (unités du dessin 2D : 100 de large). Deux flancs, puis l'aile et la palette.
IW,IH=100.,100.; FL=40.  # hauteur d'un flanc
Y0={1:32.,-1:72.}        # l'axe du fuselage de chaque flanc dans l'image
AILE=(0.,81.,60.,99.)
PAL=dict(corps=0,ventre=1,moteur=2,metal=3,sombre=4,verre=5,bande=6,derive=7,pneu=8,clair=9,rouge=10,vert=11)
def pal(n): i=PAL[n]; return ((64+(i%6)*6)/IW,(84+(i//6)*8)/IH)
def flanc(x,y2,s): return np.stack([np.asarray(x)/IW,(Y0[s]+np.asarray(y2))/IH],-1)
MAT=dict(mat=0.,verni=.25,metal=.5,verre=.75,emis=1.)
class M:
    def __init__(s): s.p=[];s.n=[];s.c=[];s.u=[];s.f=[];s.k=0
    def grille(s,P,U,m,c=1.,ferme=False,N=None,inv=False):
        P=np.asarray(P,float); a,b=P.shape[:2]
        if N is None:
            du=np.gradient(P,axis=0); dv=np.gradient(P,axis=1)
            if ferme: dv[:,0]=dv[:,-1]=(P[:,1]-P[:,-2])/2
            N=np.cross(du,dv)
        if inv: N=-N
        N=N/np.maximum(np.linalg.norm(N,axis=-1,keepdims=True),1e-9)
        C=np.empty((a,b,4)); C[...,:3]=np.broadcast_to(np.asarray(c,float).reshape(np.shape(c)+(1,)) if np.ndim(c)==2 else c,(a,b,3)); C[...,3]=MAT[m]
        U=np.broadcast_to(np.asarray(U,float),(a,b,2)); i=np.arange(a*b).reshape(a,b)+s.k; q=np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,4)
        t=np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]])
        # sens des triangles d'après la normale
        pp=P.reshape(-1,3); nn=N.reshape(-1,3); g=np.cross(pp[t[:,1]-s.k]-pp[t[:,0]-s.k],pp[t[:,2]-s.k]-pp[t[:,0]-s.k]); ok=np.linalg.norm(g,axis=1)>1e-9; t,g=t[ok],g[ok]
        r=np.einsum("ij,ij->i",g,nn[t[:,0]-s.k]+nn[t[:,1]-s.k]+nn[t[:,2]-s.k])<0; t[r]=t[r][:,[0,2,1]]
        s.p.append(pp);s.n.append(nn);s.c.append(C.reshape(-1,4));s.u.append(U.reshape(-1,2));s.f.append(t);s.k+=a*b
    def tour(s,o,prof,U,m,c=1.,n=24,axe=(1,0,0),inv=False): # profil (le long, rayon) autour d'un axe
        ax=np.array(axe,float); ax/=np.linalg.norm(ax); h=np.array([0,1,0]) if abs(ax[1])<.9 else np.array([1,0,0]); e1=np.cross(ax,h); e1/=np.linalg.norm(e1); e2=np.cross(ax,e1); th=np.linspace(0,2*pi,n+1)
        pr=np.array(prof,float); d=np.cos(th)[:,None]*e1+np.sin(th)[:,None]*e2; P=np.array(o)+pr[:,0,None,None]*ax+pr[:,1,None,None]*d
        t=np.gradient(pr,axis=0); N=(-t[:,1])[:,None,None]*ax+t[:,0][:,None,None]*d; N=N*np.sign(t[:,0].sum() or 1)
        s.grille(P,U,m,c,ferme=True,N=N,inv=inv)
    def boite(s,c,t,U,m,k=1.):
        c=np.array(c,float); t=np.array(t,float)/2
        for a in range(3):
            for g in (1,-1):
                n=np.zeros(3); n[a]=g; u=np.zeros(3); v=np.zeros(3); u[(a+1)%3]=t[(a+1)%3]; v[(a+2)%3]=t[(a+2)%3]; o=c+n*t[a]
                s.grille([[o-u-v,o-u+v],[o+u-v,o+u+v]],U,m,k,N=np.tile(n,(2,2,1)))
    def disque(s,o,r0,r1,U,m,c=1.,n=24,g=1):
        th=np.linspace(0,2*pi,n+1); R=np.array([r0,r1]); P=np.stack([np.full((2,n+1),o[0]),o[1]+R[:,None]*np.cos(th),o[2]+R[:,None]*np.sin(th)],-1); s.grille(P,U,m,c,N=np.tile([g,0,0],(2,n+1,1)))
    def fini(s): return [np.concatenate(x) if x else np.zeros((0,3)) for x in (s.p,s.n,s.c,s.u,s.f)]
def ecrit(nom,parts,meta):
    h=dict(parties=[],meta=meta); b=b""
    for k,m in parts.items():
        p,n,c,u,f=m.fini(); p=p-np.array([50,0,0]) if k in("corps","train") else p; f=f.astype(int); lo,hi=p.min(0),p.max(0); e=np.maximum(hi-lo,1e-6); ulo,uhi=u.min(0),u.max(0); ue=np.maximum(uhi-ulo,1e-6)
        n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); q=np.zeros(len(p),dtype=[("p","<u2",3),("n","i1",3),("c","u1",4),("z","u1"),("u","<u2",2)]); q["p"]=np.round((p-lo)/e*65535); q["n"]=np.round(n*127); q["c"]=np.round(np.clip(c,0,1)*255); q["u"]=np.round((u-ulo)/ue*65535)
        h["parties"].append(dict(nom=k,nv=len(p),ni=f.size,o=len(b),lo=lo.round(5).tolist(),e=e.round(6).tolist(),ulo=ulo.round(6).tolist(),ue=ue.round(6).tolist(),large=len(p)>65535)); b+=q.tobytes()+f.astype("<u4" if len(p)>65535 else "<u2").tobytes(); b+=b"\0"*(-len(b)%4)
    j=json.dumps(h,separators=(",",":")).encode(); j+=b" "*(-len(j)%4); open(f"{SOR}/{nom}.c3d","wb").write(b"C3D1"+struct.pack("<I",len(j))+j+b); print(nom,sum(x["ni"] for x in h["parties"])//3,"triangles",(len(j)+len(b))//1024,"Ko")
# id: longueur, envergure, diamètre(l,h), h du dessin, aile(emplanture avant x%, corde emplanture m, corde bout m, flèche bord avant °, dièdre °, hauteur), dérive(h m, corde bas, corde haut, flèche), stab(envergure,corde), moteurs
T=dict(
 dc3=dict(L=19.7,E=29.,W=2.4,H=2.6,h=6,aile=(74,4.6,1.4,14,5,-.72),der=(3.4,4.2,1.5,38),stab=(8.1,2.4,.9,18,0),mot=[(.19,"piston",1.45,3.9)],queue=1),
 dc6=dict(L=32.2,E=35.8,W=3.2,H=3.35,h=5.75,aile=(66,5.6,1.7,6,6,-.72),der=(5.2,5.0,1.9,32),stab=(14.2,3.2,1.4,14,0),mot=[(.27,"piston",1.45,5.2),(.55,"piston",1.45,4.9)]),
 b707=dict(L=46.6,E=44.4,W=3.76,H=4.2,h=4.75,aile=(68,10.6,2.7,39,7,-.6),der=(6.3,6.4,2.6,40),stab=(13.9,5.2,2.0,38,0),mot=[(.40,"reacteur",1.35,4.6),(.69,"reacteur",1.35,4.6)]),
 caravelle=dict(L=32.,E=34.3,W=3.2,H=3.3,h=5,aile=(60,7.4,2.0,23,3,-.72),der=(4.9,6.0,2.2,42),stab=(10.6,3.4,1.4,32,.36),mot=[("arriere",1.35,5.2)]),
 dc10=dict(L=55.5,E=50.4,W=6.02,H=6.02,h=7,aile=(66,13.2,3.,38,6,-.55),der=(8.2,8.2,3.2,40),stab=(21.7,6.8,2.6,38,0),mot=[(.33,"double",2.75,7.6),("dc10",2.75,9.6)]),
 b747=dict(L=70.7,E=59.6,W=6.5,H=7.0,h=7.25,aile=(70,16.4,4.,41,7,-.55),der=(10.2,11.2,4.,48),stab=(22.2,8.4,2.6,42,0),mot=[(.38,"double",2.6,6.8),(.70,"double",2.6,6.8)],bosse=1),
 b737=dict(L=39.5,E=34.3,W=3.76,H=4.01,h=5.25,aile=(64,7.4,1.6,28,6,-.62),der=(6.0,6.2,1.9,40),stab=(14.3,3.9,1.2,35,0),mot=[(.29,"double",2.0,4.3)],aillette=1),
 a320=dict(L=37.6,E=34.1,W=3.95,H=4.14,h=5.5,aile=(65,7.2,1.6,28,5,-.62),der=(5.9,5.8,2.0,40),stab=(12.45,3.9,1.3,33,0),mot=[(.335,"double",2.15,4.5)],aillette=2),
 atr72=dict(L=27.2,E=27.05,W=2.87,H=2.87,h=5,aile=(60,2.6,1.5,3,0,.92),der=(4.2,4.4,2.6,32),stab=(7.3,1.9,1.2,8,1),mot=[(.30,"turbine",1.0,4.2)],haute=1),
 l1011=dict(L=54.2,E=47.3,W=5.97,H=5.97,h=6.25,aile=(65,12.8,3.2,38,7,-.55),der=(8.6,9.,3.2,40),stab=(21.8,7.,2.4,38,0),mot=[(.35,"double",2.6,6.6),("tristar",2.6,9.)]),
 b767=dict(L=48.5,E=47.6,W=5.03,H=5.41,h=6,aile=(66,10.6,2.3,34,6,-.6),der=(8.,8.6,2.8,42),stab=(18.6,5.8,1.8,36,0),mot=[(.33,"double",2.7,5.6)]),
 b787=dict(L=56.7,E=60.1,W=5.77,H=5.94,h=6.5,aile=(66,11.6,1.2,35,7,-.6),der=(8.4,8.2,2.6,42),stab=(19.8,6.2,1.7,38,0),mot=[(.33,"double",3.1,6.2)],plume=1),
)
def profil(n=11): # aile vue en coupe : du bord de fuite, dessus, bord d'attaque, dessous
    t=(1-np.cos(np.linspace(0,pi,n)))/2; e=5*(.2969*np.sqrt(t)-.126*t-.3516*t**2+.2843*t**3-.1036*t**4); ca=.018*np.sin(pi*t)
    return np.concatenate([np.stack([t[::-1],(ca+e)[::-1]],1),np.stack([t[1:],(ca-e)[1:]],1)])
def surface(m,sections,uvf,mat,ep,vert=False,ferme=True): # sections: (x bord avant, y, z, corde, épaisseur)
    pr=profil(); P=[]; U=[]; C=[]
    for i,(x,y,z,co,e) in enumerate(sections):
        q=np.zeros((len(pr),3)); q[:,0]=x-pr[:,0]*co
        if vert: q[:,1]=y; q[:,2]=z+pr[:,1]*co*e*sum((1,))
        else: q[:,1]=y+pr[:,1]*co*e; q[:,2]=z
        P.append(q); U.append([uvf(i,t,j<len(pr)//2+1) for j,(t,_) in enumerate(pr)]); C.append(np.where(np.arange(len(pr))<=len(pr)//2,1.,.82))
    P=np.array(P); c=P.mean(1,keepdims=True); du=np.gradient(P,axis=0); dv=np.gradient(P,axis=1); N=np.cross(du,dv); s=np.sign(np.einsum("ijk,ijk->ij",N,P-c)); N*=np.where(s==0,1,s)[...,None]
    m.grille(P,np.array(U),mat,np.array(C),N=N)
    q=P[-1]; o=q.mean(0); d=P[-1].mean(0)-P[-2].mean(0); m.grille(np.stack([q,np.tile(o,(len(q),1))]),np.array(U[-1])[None],mat,1.,N=np.tile(d,(2,len(q),1)))
for nom,d in T.items():
    k=100/d["L"]; R=d["H"]/2*k; W=d["W"]/2*k; h=d["h"]; co=M(); tr=M(); he=M(); meta=dict(helices=[],soufflantes=[],R=R,W=W)
    prop=d["mot"][0][1] in("piston","turbine")
    # ---- fuselage
    nz=(1.55 if not prop else 1.35)*2*R; qu=(3.3 if not prop else 3.6)*2*R; x=np.concatenate([np.linspace(0,1,17)**1.15*qu*.98+.6,np.linspace(qu+2,100-nz-1,9),100-nz*(1-np.sin(np.linspace(0,1,18)*pi/2))])
    def forme(x):
        a=np.clip((qu-x)/qu,0,1); b=np.clip((x-(100-nz))/nz,0,1); r=(1-a**1.75*.93)*np.sqrt(np.maximum(1-b**2.15,0)); y=R*(a**1.7*.62-b**2*.20); return r,y
    r,yc=forme(x); th=np.linspace(0,2*pi,41); s_,c_=np.sin(th),np.cos(th); Y=yc[:,None]+R*r[:,None]*c_; Z=W*r[:,None]*s_; X=np.repeat(x[:,None],41,1)
    if d.get("bosse"):
        g=np.clip((x-60)/12,0,1); g=g*g*(3-2*g)*np.sqrt(np.clip((99.2-x)/6.5,0,1)); up=np.clip(c_,0,1); Y=Y+(R*.62*g)[:,None]*up**1.3; Z=Z*(1-.30*g[:,None]*up**2)
    P=np.stack([X,Y,Z],-1); v2=-(Y-yc[:,None])/np.maximum(R,1e-6)*h
    if d.get("bosse"): v2=np.where(v2<-h,-h-( -v2-h)/(.62)*.75,v2)
    # le flanc droit et le flanc gauche : chacun sa moitié d'image
    for sg,sl in((1,slice(0,21)),(-1,slice(20,41))):
        Q=P[:,sl]; yy=np.clip(v2[:,sl],-h*1.74,h*.985); U=flanc(np.clip(X[:,sl],2.2,99.6),yy,sg); ao=.72+.28*np.clip((c_[sl]+1.15)/1.2,0,1); N=np.cross(np.gradient(P,axis=0),np.gradient(P,axis=1)); N[:,0]=N[:,-1]=np.cross(np.gradient(P,axis=0)[:,0],(P[:,1]-P[:,-2])/2); oo=np.stack([0*X,Y-yc[:,None],Z],-1); N*=np.where(np.einsum("ijk,ijk->ij",N,oo)<0,-1,1)[...,None]
        co.grille(Q,U,"verni",np.broadcast_to(ao,Q.shape[:2]),N=N[:,sl])
    # ---- pare-brise : des vitres posées sur le nez
    def sur(x,a,o=.06):
        r,y=forme(np.array([x])); r,y=r[0],y[0]; g=0
        if d.get("bosse"): g=np.clip((x-60)/12,0,1); g=g*g*(3-2*g)*np.sqrt(np.clip((99.2-x)/6.5,0,1))
        up=max(0,np.cos(a)); p=np.array([x,y+R*r*np.cos(a)+R*.62*g*up**1.3,W*r*np.sin(a)*(1-.30*g*up**2)]); n=np.array([.35,np.cos(a),np.sin(a)]); return p+n/np.linalg.norm(n)*o
    b0,b1=(100-nz*.60,100-nz*.33) if not d.get("bosse") else (89.2,92.4)
    if prop: b0,b1=100-nz*.62,100-nz*.36
    for sg in(1,-1):
        for i,(a0,a1) in enumerate([(4,29),(32,56),(59,80)]):
            a=np.radians(np.linspace(a0,a1,4))*sg; e=[0,.10,.32][i]; u0,u1=b0+(b1-b0)*0,b1-(b1-b0)*e*1.2; co.grille([[sur(xx,aa) for aa in a] for xx in np.linspace(u0-(i==2)*nz*.03,u1,4)],pal("verre"),"verre",N=np.array([[ [.45,np.cos(aa),np.sin(aa)] for aa in a] for _ in range(4)]))
    # ---- ailes
    xa,ce,cb,fl,di,ya=d["aile"]; ce*=k; cb*=k; E=d["E"]/2*k; tf=np.tan(np.radians(fl)); td=np.tan(np.radians(di)); y0=ya*R; z0=W*.35 if not d.get("haute") else 0.; cassure=.36
    def aile(t): # t : 0 au centre, 1 au bout
        z=t*E; xle=xa-z*tf; full=ce+(cb-ce)*t
        if not prop: # bord de fuite cassé des avions à réaction
            te0=xa-ce; teb=xa-E*tf-cb; tk=cassure; tek=te0-(E*tk)*np.tan(np.radians(3)); te=te0+(tek-te0)*t/tk if t<tk else tek+(teb-tek)*(t-tk)/(1-tk); full=xle-te
        y=y0+z*td+(d.get("plume",0)*k*2.6*t**3); return xle,y,z,full,(.125 if not prop else .15)*(1-.35*t)
    ts=[z0/E,.12,.24,.36,.52,.7,.86,.96,1.]
    for sg in(1,-1):
        S=[(lambda q:(q[0],q[1],q[2]*sg,q[3],q[4]))(aile(t)) for t in ts]
        if d.get("aillette")!=1: S[-1]=(S[-1][0]-S[-1][3]*.25,S[-1][1],S[-1][2],S[-1][3]*.6,S[-1][4]*.6)
        if d.get("aillette")==1: # ailettes du 737
            q=S[-1]; H_=2.4*k; S+= [(q[0]-q[3]*.12,q[1]+H_*.12,q[2]+sg*H_*.16,q[3]*.86,.09),(q[0]-q[3]*.55,q[1]+H_*.55,q[2]+sg*H_*.27,q[3]*.62,.09),(q[0]-q[3]*1.05,q[1]+H_,q[2]+sg*H_*.36,q[3]*.36,.08)]
        if d.get("aillette")==2:
            q=S[-2]; S+=[(q[0]-q[3]*.5,q[1]+.75*k,q[2]+sg*.55*k,q[3]*.3,.07)]
        n=len(S); surface(co,S,lambda i,t,des:((AILE[0]+1+(AILE[2]-2)*min(1,(ts+[1.]*4)[i]))/IW,(AILE[1]+(.4+8.2*t if des else 9.4+8.2*t))/IH),"metal",0)
        # carénages des volets
        if not prop:
            for t in(.2,.48,.68):
                q=aile(t); co.tour((q[0]-q[3]*.62,q[1]-q[3]*.035,q[2]*sg),[(0,.02),(-q[3]*.12,.38),(-q[3]*.3,.42),(-q[3]*.48,.05)],pal("ventre"),"verni",.95,n=10,inv=True)
    if d.get("haute"): co.tour((xa+1,y0*1.0,0),[(-14,.3),(-11,W*.62),(-3,W*.7),(1.6,W*.5),(3.2,.2)],flanc(50,-h*.95,1),"verni",n=20)
    elif not prop: # emplanture ventrale
        co.tour((xa+3,-R*.66,0),[(-ce-8,.3),(-ce-2,W*.7),(-ce*.5,W*.92),(-2,W*.74),(3.,.3)],pal("ventre"),"verni",.9,n=26)
    # ---- dérive : UV sur la dérive du dessin 2D
    H,cbas,cht,ff=[q for q in d["der"]]; H*=k; cbas*=k; cht*=k; tff=np.tan(np.radians(ff)); tri=[m for m in d["mot"] if m[0] in("dc10","tristar")]; xq=4.2 if not prop else 3.2; xav=xq+cbas; r_,y_=forme(np.array([xq+cbas*.55])); yb=y_[0]+R*r_[0]*.72; bh=h; base=-h*1.55 if tri else -h*.9; fin=2*h*1.45; hc=base-fin
    # coins de la dérive peinte : avant-bas (26,-.98h) avant-haut (10,hc) arrière-haut (3.2,hc) arrière-bas (2.6,-.5h→-1.02h)
    A,B,C_,D_=np.array([25.4,-1.03*h]),np.array([9.9,hc+.25]),np.array([3.4,hc+.25]),np.array([3.1,-1.03*h])
    sec=[]; tt=[0,.2,.45,.7,.9,1.]
    if tri and tri[0][0]=="dc10": yb=y_[0]+R*r_[0]+2*1.4*k*1.02; H=H-1.2*k
    for t in tt: sec.append((xav-H*t*tff*.92,yb+H*t,0.,cbas+(cht-cbas)*t,.10))
    if tri and tri[0][0]=="dc10": sec=[(xav-1.5*k-H*t*tff*.7,yb+H*t,0.,(cbas-1.5*k)+(cht-(cbas-1.5*k))*t,.10) for t in tt]
    pr=profil()
    for sg in(1,-1):
        P=[];U=[]
        for i,(x_,y,z,c0,e) in enumerate(sec):
            t=np.linspace(0,1,11)**1.4; ep=np.interp(t,pr[:11,0][::-1],pr[:11,1][::-1]); ep=5*(.2969*np.sqrt(t)-.126*t-.3516*t**2+.2843*t**3-.1036*t**4); P.append(np.stack([x_-t*c0,np.full(11,y),sg*ep*c0*e],1)); q=tt[i]; av=A+(B-A)*q; ar=D_+(C_-D_)*q; w=av+(ar-av)*t[:,None]; U.append(flanc(w[:,0],w[:,1],sg))
        N=np.cross(np.gradient(np.array(P),axis=0),np.gradient(np.array(P),axis=1)); N*=np.where(N[...,2]*sg<0,-1,1)[...,None]; co.grille(P,np.array(U),"verni",N=N)
    q=sec[-1]; co.boite((q[0]-q[3]*.5,q[1],0),(q[3]*.86,.18,q[3]*.05),pal("derive"),"verni")
    if not prop: co.grille([[ [xav+cbas*.55,yb+.1*k,0],[xav-1.5,yb-.4*k,.25]],[[xav-H*.16,yb+H*.13,0],[xav-1.5,yb,.25]]],flanc(24,-1.03*h,1),"verni",N=np.tile([.1,.4,1],(2,2,1))); co.grille([[ [xav+cbas*.55,yb+.1*k,0],[xav-1.5,yb-.4*k,-.25]],[[xav-H*.16,yb+H*.13,0],[xav-1.5,yb,-.25]]],flanc(24,-1.03*h,-1),"verni",N=np.tile([.1,.4,-1],(2,2,1)))
    # ---- empennage
    es,cs,ct,fs,hs=d["stab"]; es*=k/2; cs*=k; ct*=k; q=int(hs*5); ys=(yb+H*hs*1.0 if hs else y_[0]+R*r_[0]*.25); xs=(xav-H*hs*tff*.92-(.1*k if hs<1 else -.1*k) if hs else xq+cs*1.05)
    for sg in(1,-1):
        S=[]
        for t in(0,.3,.65,.92,1.): z=t*es; S.append((xs-z*np.tan(np.radians(fs))-(.4*ct if t==1 else 0),ys+z*np.tan(np.radians(0 if hs else 6)),sg*(z+(0 if hs else W*r_[0]*.3*0)),(cs+(ct-cs)*t)*(1 if t<1 else .55),.10))
        surface(co,S,lambda i,t,des:((AILE[0]+40+18*min(1,i/4))/IW,(AILE[1]+(.4+8.2*t if des else 9.4+8.2*t))/IH),"metal",0)
    # ---- moteurs
    def nacelle(c,dm,ln,pyl=None,capot="moteur"):
        r=dm/2*k; l=ln*k; c=np.array(c,float); co.tour(c,[(-l,r*.66),(-l*.8,r*.80),(-l*.5,r*.98),(-l*.22,r*1.02),(-l*.06,r*.98)],pal(capot),"verni",n=30,inv=True)
        co.tour(c,[(-l*.06,r*.98),(-l*.012,r*.94),(0,r*.89),(-l*.012,r*.84),(-l*.05,r*.81)],pal("clair"),"metal",n=30,inv=True,)
        co.tour(c,[(-l*.05,r*.81),(-l*.2,r*.80)],pal("sombre"),"mat",.55,n=30); co.disque(c+[-l*.2,0,0],0,r*.80,pal("sombre"),"mat",.35,n=30)
        co.tour(c,[(-l*1.12,r*.42),(-l*.98,r*.55),(-l*.85,r*.6)],pal("metal"),"metal",.62,n=22,inv=True); co.disque(c+[-l*.99,0,0],r*.5,r*.67,pal("sombre"),"mat",.3,n=24,g=-1); co.tour(c,[(-l*1.3,.05),(-l*1.12,r*.26),(-l*1.0,r*.3)],pal("metal"),"metal",.5,n=14,inv=True); co.disque(c+[-l*1.11,0,0],r*.2,r*.43,pal("sombre"),"mat",.2,n=20,g=-1)
        meta["soufflantes"].append([float(c[0]-l*.17-50),float(c[1]),float(c[2]),float(r*.79)])
    for mo in d["mot"]:
        if mo[0]=="arriere":
            for sg in(1,-1): c=(38,R*.42,sg*(W+mo[1]*k*.62)); nacelle(c,mo[1],mo[2],capot="corps"); co.boite((38-mo[2]*k*.45,R*.42,sg*(W+.1*k)),(mo[2]*k*.45,.5,mo[1]*k*.6),pal("corps"),"verni")
        elif mo[0]=="dc10":
            c=(xav-.2*k+1.2*k,y_[0]+R*r_[0]+1.42*k,0); nacelle(c,mo[1],mo[2],capot="corps"); co.boite((c[0]-5*k,c[1]-1.55*k,0),(5.5*k,1.2*k,1.0*k),pal("corps"),"verni")
        elif mo[0]=="tristar":
            c=np.array((xav+3.0*k,y_[0]+R*r_[0]+1.25*k,0)); r=mo[1]/2*k; nacelle_y=c[1]; co.tour(c,[(-7.5*k,r*.35),(-5*k,r*.8),(-2.*k,r*1.02),(-.5*k,r*.98),(0,r*.89),(-.1*k,r*.83)],pal("corps"),"verni",n=28,inv=True); co.disque(c+[-1.1*k,0,0],0,r*.85,pal("sombre"),"mat",.3,n=26); co.tour(c,[(-.1*k,r*.83),(-1.2*k,r*.82)],pal("sombre"),"mat",.5,n=26); meta["soufflantes"].append([float(c[0]-1.*k-50),float(c[1]),0.,float(r*.8)]); co.boite((c[0]-2.6*k,c[1]-1.2*k,0),(4.2*k,1.2*k,1.2*k),pal("corps"),"verni"); co.disque((.6,forme(np.array([.6]))[1][0],0),0,R*.10,pal("sombre"),"mat",.2,g=-1)
        elif mo[1] in("double","reacteur"):
            for sg in(1,-1):
                q=aile(mo[0]); r=mo[2]/2*k; av=(2.9 if mo[1]=="double" else 2.6)*k*(mo[2]/2.2)**.5+mo[3]*k*.18; c=(q[0]+av,q[1]-r*1.05-.25*k,sg*q[2]); nacelle(c,mo[2],mo[3]); e=.22*k
                x0,x1=c[0]-mo[3]*k*.22,q[0]-q[3]*.5
                for zz in(1,-1): co.grille([[[x0,c[1]+r*.9,c[2]+zz*e],[x0-1.*k,q[1]+.15*k,c[2]+zz*e*.6]],[[c[0]-mo[3]*k*.95,c[1]+r*.6,c[2]+zz*e],[q[0]-.4*k,q[1]-.02*k,c[2]+zz*e]],[[x1,q[1]-q[3]*.04,c[2]+zz*e*.4],[x1,q[1]-q[3]*.01,c[2]+zz*e*.4]]],pal("ventre"),"verni",N=np.tile([0,0,zz],(3,2,1)))
        else:
            for sg in(1,-1):
                q=aile(mo[0]); r=mo[2]/2*k; l=mo[3]*k; x0=q[0]+l*.42; c=np.array((x0,q[1]+(-.12*k if not d.get("haute") else -r*.75),sg*q[2])); tur=mo[1]=="turbine"
                if tur: co.tour(c,[(-l*1.15,r*.12),(-l*.8,r*.7),(-l*.4,r*1.0),(-l*.1,r*.86),(0,r*.55)],pal("moteur"),"verni",n=22,inv=True); co.disque(c+[-.02,-r*.55,0],0,r*.3,pal("sombre"),"mat",.3,n=14)
                else: co.tour(c,[(-l*1.05,r*.1),(-l*.7,r*.72),(-l*.36,r*.95),(-l*.16,r*1.04),(-l*.02,r*1.0),(0,r*.88)],pal("moteur"),"verni",n=26,inv=True); co.disque(c+[-l*.02,0,0],0,r*.9,pal("sombre"),"mat",.45,n=26); [co.boite((c[0]+.02,c[1]+r*.6*np.cos(a),c[2]+r*.6*np.sin(a)),(.5,r*.2,r*.2),pal("metal"),"metal",.5) for a in np.linspace(0,2*pi,10)[:-1]]
                meta["helices"].append([float(c[0]+.35*k-50),float(c[1]),float(c[2]),float((3.5 if nom=="dc3" else 4.1 if nom=="dc6" else 3.93)/2*k)])
    if meta["helices"]: # une hélice, rayon 1
        n=6 if nom=="atr72" else 3; he.tour((0,0,0),[(-.06,.13),(.02,.13),(.1,.09),(.16,.01)],pal("clair" if n==3 else "sombre"),"metal",n=16,inv=True)
        for i in range(n):
            a=2*pi*i/n; e=np.array([0,np.cos(a),np.sin(a)]); f_=np.array([0,-np.sin(a),np.cos(a)]); P=[]
            for t in np.linspace(.08,1,7): w=.075*(1-.35*t)*(1 if t<.95 else .5); vr=np.radians(55-38*t); g=f_*np.cos(vr)+np.array([1,0,0])*np.sin(vr); P.append([e*t-g*w,e*t+g*w])
            for g in(1,-1): he.grille(P,pal("sombre"),"metal",.9,N=np.tile([g,0,0],(7,2,1)))
            t1=[]; 
            for t in(.90,.985): vr=np.radians(55-38*t); g=f_*np.cos(vr)+np.array([1,0,0])*np.sin(vr); t1.append([e*t-g*.05+[.008,0,0],e*t+g*.05+[.008,0,0]])
            he.grille(t1,pal("bande") if n==6 else (.0+(64+18)/IW,(84)/IH),"mat",1.,N=np.tile([1,0,0],(2,2,1)))
    if meta["soufflantes"]: # une soufflante, rayon 1
        he=M(); he.tour((0,0,0),[(0,.30),(.12,.24),(.26,.12),(.32,.01)],pal("sombre"),"verni",n=16,inv=True); he.grille([[[.2,.02,.1],[.2,.06,.14]],[[.1,.2,.16],[.1,.22,.12]]],pal("clair"),"mat",N=np.tile([1,0,0],(2,2,1)))
        for i in range(18):
            a=2*pi*i/18; P=[]
            for t in np.linspace(.28,1,4): b=a+.35*(t-.28); e=np.array([0,np.cos(b),np.sin(b)]); f_=np.array([0,-np.sin(b),np.cos(b)]); w=.075+.07*t; P.append([e*t-f_*w+[-.05,0,0],e*t+f_*w+[.05,0,0]])
            he.grille(P,pal("metal"),"metal",np.array([[.35,.85]]*4),N=np.array([[[1,*( -.5*np.array([-np.sin(a),np.cos(a)]))],[1,*(.5*np.array([-np.sin(a),np.cos(a)]))]]]*4))
    # ---- train
    # Les roues sont à part : une roue de rayon 1 et de largeur 1, posée par le jeu à chaque place, pour qu'elle tourne vraiment.
    RO=[]
    def roue(m,x,y,z,r,w): RO.append([float(x-50),float(y),float(z),float(r),float(w)])
    rw=M(); rw.tour((0,0,0),[(-.5,.6),(-.5,.90),(-.3,1.),(.3,1.),(.5,.90),(.5,.6)],pal("pneu"),"mat",n=24,axe=(0,0,1))
    for g in(1,-1):
        th=np.linspace(0,2*pi,21); rw.grille(np.stack([np.stack([q*np.cos(th),q*np.sin(th),np.full(21,g*e)],-1) for q,e in((0,.40),(.30,.42),(.60,.47))]),pal("clair"),"metal",.92,N=np.tile([0,0,g],(3,21,1)))
        for i in range(6):
            t0=i*pi/3; t=np.linspace(t0,t0+.55,4); rw.grille(np.stack([np.stack([q*np.cos(t),q*np.sin(t),np.full(4,g*.475)],-1) for q in(.24,.50)]),pal("sombre"),"mat",.9,N=np.tile([0,0,g],(2,4,1)))
    big=d["W"]>5; rr=(.74 if big else .66 if not prop else .62)*k*(.9 if nom=="atr72" else 1); sol=-R-(2.45 if big else 2.10 if not prop else 1.95)*k*(1. if not d.get("haute") else .75)
    if d.get("queue"): # DC-3 : roulette de queue
        sol=-R-1.0*k
        for sg in(1,-1): q=aile(.19); tr.tour((q[0]+1.2*k,sol+rr*1.1,sg*q[2]),[(0,.1*k),(q[1]-sol,.1*k)],pal("metal"),"metal",n=8,axe=(0,1,0)); roue(tr,q[0]+1.2*k,sol+rr*1.15,sg*q[2],rr*1.15,.35*k)
        yq=forme(np.array([9.]))[1][0]; tr.tour((9,yq-R*.9,0),[(0,.06*k),(R*.7,.06*k)],pal("metal"),"metal",n=8,axe=(0,1,0)); roue(tr,9,yq-R*.95,0,.2*k,.14*k)
    else:
        xn=100-nz*1.05; tr.tour((xn,sol+rr*.8,0),[(0,.09*k),(-sol-R*.4,.11*k)],pal("metal"),"metal",n=10,axe=(0,1,0)); [roue(tr,xn,sol+rr*.78,sg*.28*k,rr*.78,.24*k) for sg in(1,-1)]
        for zz in(1,-1): tr.grille([[[xn-.9*k,-R*.9,zz*.55*k],[xn+.9*k,-R*.9,zz*.55*k]],[[xn-.9*k,-R*.9-.8*k,zz*.7*k],[xn+.9*k,-R*.9-.8*k,zz*.7*k]]],pal("corps"),"verni",N=np.tile([0,0,zz],(2,2,1)))
        xm=xa-ce*.72 if not prop else (aile(.27)[0]-1.*k if not d.get("haute") else 47.); zm=(W*.95 if not prop else aile(d["mot"][0][0])[2]) if not d.get("haute") else W*1.25; bog=[-.72*k,.72*k] if big or nom=="b707" else [0]
        for sg in(1,-1):
            tr.tour((xm,sol+rr,sg*zm),[(0,.14*k),(y0-sol-rr if not d.get("haute") else R*1.1,.17*k)],pal("metal"),"metal",n=10,axe=(0,1,0)); tr.boite((xm,sol+rr,sg*zm),((1.5*k if len(bog)>1 else .2*k),.18*k,.7*k),pal("metal"),"metal",.8)
            for b in bog:
                for g in(1,-1): roue(tr,xm+b,sol+rr,sg*zm+g*.36*k,rr,.36*k)
    meta.update(sol=float(sol),bout=[float(aile(1)[0]-50),float(aile(1)[1]),float(E)],derive=[float(sec[-1][0]-sec[-1][3]*.5-50),float(sec[-1][1])],h=h,envergure=float(2*E),nez=float(nz))
    meta['roues']=[[round(q,4) for q in x] for x in RO]; parts=dict(corps=co,train=tr,roue=rw)
    if meta["helices"] or meta["soufflantes"]: parts["tourne"]=he
    ecrit(nom,parts,meta)
