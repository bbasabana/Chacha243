# Les gens de Kinshasa, version peinte : corps MakeHuman (CC0, fournis avec MPFB) d'un seul tenant, vêtements amples,
# peau, visages, tissus et uniformes peints en haute définition dans une image par personne.
# python3 persos.py fait <atelier> [noms…]   puis   Blender -b --python allege.py -- <atelier>   puis   python3 persos.py pose <atelier> <sortie> [noms…]
import sys,os,json,gzip,numpy as np; from collections import defaultdict; from scipy import ndimage as nd; from PIL import Image,ImageDraw,ImageFont,ImageFilter
D=os.path.expanduser("~/Library/Application Support/Blender/5.3/extensions/user_default/mpfb/data"); T=1024
v=[];vt=[];G=defaultdict(list);GU=defaultdict(list);cur=None
for l in open(D+"/3dobjs/base.obj"):
    if l.startswith("v "): v.append([float(x) for x in l.split()[1:4]])
    elif l.startswith("vt "): vt.append([float(x) for x in l.split()[1:3]])
    elif l.startswith("g "): cur=l.split()[1]
    elif l.startswith("f "): q=[x.split("/") for x in l.split()[1:]]; G[cur].append([int(x[0])-1 for x in q]); GU[cur].append([int(x[1])-1 for x in q])
B=np.array(v); VT=np.array(vt); VT[:,1]=1-VT[:,1]; NV=len(B); cube={g:np.unique(np.concatenate(f)) for g,f in G.items() if g.startswith("joint-")}
RIG=json.load(open(D+"/rigs/standard/rig.game_engine.json")); RIG=RIG.get("bones",RIG); W0=json.load(open(D+"/rigs/standard/weights.game_engine.json"))["weights"]
OS=list(RIG); IX={b:i for i,b in enumerate(OS)}; W=np.zeros((NV,len(OS)))
for b,l in W0.items():
    for i,w in l:
        if i<NV: W[i,IX[b]]=w
W/=np.maximum(W.sum(1,keepdims=True),1e-9); _c={}
def cible(f):
    if f not in _c:
        o=np.zeros((NV,3))
        for l in gzip.open(D+"/targets/"+f+".target.gz","rt"):
            p=l.split()
            if len(p)==4 and p[0]!="#": o[int(p[0])]=[float(x) for x in p[1:]]
        _c[f]=o
    return _c[f]
X_='expression/units/african/'; MINE=((X_+'mouth-corner-puller',.45),(X_+'eyebrows-left-inner-up',.25),(X_+'eyebrows-right-inner-up',.25),(X_+'eye-left-opened-up',.10),(X_+'eye-right-opened-up',.10))
DORT=((X_+'eye-left-closure',1.),(X_+'eye-right-closure',1.),(X_+'mouth-corner-puller',.1))
def corps(sexe,age,poids="averageweight",k=1.,visage=(),mine=MINE):
    m="macrodetails/"; P=B+cible(f"{m}african-{sexe}-{age}")+cible(f"{m}universal-{sexe}-{age}-averagemuscle-averageweight")*(1-k if poids!="averageweight" else 1)
    if poids!="averageweight": P=P+cible(f"{m}universal-{sexe}-{age}-averagemuscle-{poids}")*k
    for f,q in list(mine)+list(visage):
        for g in ([f] if "/?" not in f else [f.replace("/?","/l"),f.replace("/?","/r")]): P=P+cible(g)*q
    return P
def joint(P,b):
    h=RIG[b]["head"]
    if h["strategy"]=="CUBE": return P[cube[h["cube_name"]]].mean(0)
    if "vertex_indices" in h: return P[h["vertex_indices"]].mean(0)
    return P[h["vertex_index"]]
def groupe(*noms): return W[:,[IX[b] for b in OS if any(b.startswith(n) for n in noms)]].sum(1)
def normales(P,F):
    N=np.zeros_like(P); n=np.cross(P[F[:,2]]-P[F[:,0]],P[F[:,3%F.shape[1]]]-P[F[:,1]])
    for k in range(F.shape[1]): np.add.at(N,F[:,k],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
q4=lambda L: np.array([f if len(f)==4 else f+[f[-1]] for f in L])
FA=q4(G["body"]); FU=q4(GU["body"]); E=np.concatenate([FA[:,[k,(k+1)%4]] for k in range(4)]); E=np.concatenate([E,E[:,::-1]]); E=np.unique(E[E[:,0]!=E[:,1]],axis=0); DEG=np.maximum(np.bincount(E[:,0],minlength=NV),1)
def moy(Q): S=np.zeros_like(Q,dtype=float); np.add.at(S,E[:,0],Q[E[:,1]]); return S/(DEG[:,None] if Q.ndim>1 else DEG)
def lisse(P,n,m,f=.55):
    if P.ndim==1: return lisse(P[:,None],n,m,f)[:,0]
    Q=P.copy(); m=(m if m.ndim>1 else m[:,None])*f
    for _ in range(n): Q=Q*(1-m)+moy(Q)*m
    return Q
JAMBES=groupe("thigh","calf"); PIEDS=groupe("foot","ball"); TETE=groupe("head"); COU=groupe("neck"); MAIN=groupe("hand","thumb","index","middle","ring","pinky"); AVANT=groupe("lowerarm"); BRAS=groupe("upperarm"); TORSE=groupe("spine","clavicle","pelvis"); TB=BRAS+AVANT+MAIN
def zone(n): 
    d=json.load(gzip.open(f"{D}/uv_layers/{n}_solid.json.gz")); m=np.zeros(NV); BF=G["body"]
    for f in d:
        if int(f)<len(TOUTES): m[TOUTES[int(f)]]=1
    return m
TOUTES=[f for g,L in G.items() for f in L]  # l'ordre du fichier : le corps d'abord
LEVRES=zone("lips"); CRANE=zone("scalp")
for _ in range(3): a=LEVRES.copy(); np.minimum.at(a,E[:,0],LEVRES[E[:,1]]); LEVRES=a
_vu=defaultdict(set)
for a,b in zip(FA.ravel(),FU.ravel()): _vu[a].add(b)
COUTURE=np.array([len(_vu[i])>1 for i in range(NV)])  # là où l'image du corps est coupée
# ------------------------------------------------------------ l'image : à chaque point, le triangle du corps qu'il habille
def trace(tris,uv,K=None,BW=None,o=0):
    if K is None: K=np.full((T,T),-1,np.int32); BW=np.zeros((T,T,3),np.float32)
    for i,(a,b,c) in enumerate(uv*T):
        x0,y0=np.floor(np.minimum(np.minimum(a,b),c)-.5).astype(int); x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)+.5).astype(int); x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,T-1),min(y1,T-1); d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); u=((b[1]-c[1])*(gx-c[0])+(c[0]-b[0])*(gy-c[1]))/d; w=((c[1]-a[1])*(gx-c[0])+(a[0]-c[0])*(gy-c[1]))/d; z=1-u-w; m=(u>-.02)&(w>-.02)&(z>-.02); s=K[y0:y1+1,x0:x1+1]; s[m]=i+o; BW[y0:y1+1,x0:x1+1][m]=np.stack([u,w,z],-1)[m]
    return K,BW
TRI=np.concatenate([FA[:,[0,1,2]],FA[:,[0,2,3]]]); TUV=np.concatenate([VT[FU[:,[0,1,2]]],VT[FU[:,[0,2,3]]]])
FJ=q4(G["helper-skirt"]); UJ=VT[q4(GU["helper-skirt"])]; UJ=(UJ-UJ.reshape(-1,2).min(0))/np.ptp(UJ.reshape(-1,2),axis=0)
rg=np.random.default_rng(243); _n={}
def bruit(e,g=0):  # bruit lissé à l'échelle e (en points), entre -1 et 1
    if (e,g) not in _n: b=nd.gaussian_filter(np.random.default_rng(g*77+int(e*10)).normal(size=(T,T)),e); _n[e,g]=b/b.std()/2.2
    return _n[e,g]
def b3(p,e,g=0):  # bruit dans l'espace, sans couture entre les morceaux de l'image
    r=np.random.default_rng(g); s=0
    for k in range(6): d=r.normal(size=3); d/=np.linalg.norm(d); s=s+np.sin((p@d)*e*(1+.35*k)+r.uniform(0,6.3)+1.3*np.sin((p@np.roll(d,1))*e*.7+k))
    return s/3.2
st=lambda x,a,b: np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def mel(c,d,k): k=np.asarray(k)[...,None]; return c*(1-k)+np.asarray(d,float)*k
# ------------------------------------------------------------ les pagnes et tissus
def pagne(c0,c1,c2,c3,genre,g=0):
    n=512; im=Image.new("RGB",(n,n),tuple(int(255*x) for x in c0)); d=ImageDraw.Draw(im); h=lambda c: tuple(int(255*x) for x in c); r=np.random.default_rng(g)
    def rond(x,y,R,c):
        for ox in(-n,0,n):
            for oy in(-n,0,n): d.ellipse([x+ox-R,y+oy-R,x+ox+R,y+oy+R],fill=h(c))
    if genre=="ronds":
        for i in range(2):
            for j in range(2):
                x,y=(i+.5*(j%2)+.25)*n/2,(j+.5)*n/2
                for R,c in((112,c1),(92,c0),(80,c2),(52,c3),(34,c1),(16,c0)): rond(x,y,R,c)
                for a in range(12): rond(x+100*np.cos(a*.5236),y+100*np.sin(a*.5236),7,c3)
        for i in range(60): rond(*r.uniform(0,n,2),4,c2)
    elif genre=="fleurs":
        for i in range(2):
            for j in range(2):
                x,y=(i+.5*(j%2)+.25)*n/2,(j+.5)*n/2
                for a in range(8): t=a*np.pi/4; rond(x+58*np.cos(t),y+58*np.sin(t),34,c1); rond(x+58*np.cos(t),y+58*np.sin(t),21,c2)
                rond(x,y,30,c3); rond(x,y,15,c0)
        for i in range(8):
            for j in range(8): rond((i+.5)*n/8,(j+.5)*n/8,3,c3)
    elif genre=="losanges":
        for i in range(-1,5):
            for j in range(-1,9):
                x,y=(i+.5*(j%2))*n/4,j*n/8
                for k,c in((1,c1),(.72,c0),(.5,c2),(.24,c3)): d.polygon([(x-64*k,y),(x,y-60*k),(x+64*k,y),(x,y+60*k)],fill=h(c))
    elif genre=="carreaux":
        for i in range(8): 
            if i%2: d.rectangle([i*64,0,i*64+63,n],fill=h(tuple(.5*(np.array(c0)+c1))))
        a=np.asarray(im).astype(float); a=(a+a.transpose(1,0,2))/2; im=Image.fromarray(a.astype(np.uint8)); d=ImageDraw.Draw(im)
        for i in range(4): d.rectangle([i*128+30,0,i*128+34,n],fill=h(c2)); d.rectangle([0,i*128+30,n,i*128+34],fill=h(c2))
    elif genre=="rayures":
        for i in range(16): d.rectangle([i*32,0,i*32+(9 if i%2 else 3),n],fill=h(c1 if i%2 else c2))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(.8))).astype(float)/255
def texte(l,taille,c,fond=None,w=512,h=256,f="/System/Library/Fonts/Supplemental/Arial Bold.ttf"):
    im=Image.new("RGBA",(w,h),(0,0,0,0) if fond is None else tuple(int(255*x) for x in fond)+(255,)); d=ImageDraw.Draw(im); y=h/2-len(l)*taille*.55
    for s in l: q=ImageFont.truetype(f,taille); d.text((w/2-d.textlength(s,font=q)/2,y),s,font=q,fill=tuple(int(255*x) for x in c)+(255,)); y+=taille*1.1
    return np.asarray(im).astype(float)/255
def pose_image(c,m,u,w,im):  # u, w entre 0 et 1 (w vers le bas)
    k=m&(u>=0)&(u<1)&(w>=0)&(w<1); a=im[(w[k]*im.shape[0]).astype(int),(u[k]*im.shape[1]).astype(int)]; c[k]=c[k]*(1-a[:,3:])+a[:,:3]*a[:,3:]
EBENE,FONCE,BRUN,CLAIR=(.40,.275,.215),(.49,.340,.255),(.60,.430,.320),(.70,.520,.395); CH=np.array((.085,.075,.070))
BL,WH,CA,EY=(.82,.06),(.82,.06),(.61,.035),(.71,.055)  # coins de l'image gardés : blanc, …, cheveux, œil
class Perso: pass
def fais(nom,P,peau,haut,bas=None,jupe=None,chauss=(.13,.12,.12),coiffe="court",cheveux=CH,barbe=0,foulard=None,gants=None,plus=(),taille=512,vieux=0,levres=None,g=0,dort=False,peins=None):
    """haut : dict(c, manche 0..2, motif, genre, ourlet) ; bas : dict(c, long 0..2, jean) ; jupe : dict(c, motif, long)"""
    s=Perso(); s.nom=nom; s.J=J={b:joint(P,b) for b in OS}; s.taille=taille; y=P[:,1]; N=normales(P,FA); peau=np.array(peau,float); an=J["foot_l"][1]; kn=J["calf_l"][1]; wa=J["spine_01"][1]+.30; yn=J["neck_01"][1]; zn=J["neck_01"][2]; sol=P[FA].reshape(-1,3)[:,1].min(); e_=(J["head"][1]-an)/12.
    # la longueur le long du bras : 0 épaule, 1 coude, 2 poignet ; et de la jambe : 0 hanche, 1 genou, 2 cheville
    def long(b,a0,a1,a2,m):
        o=np.zeros(NV); r=np.zeros((NV,3)); R=np.zeros((NV,3))
        for c in "lr":
            a,k,d=J[a0+"_"+c],J[a1+"_"+c],J[a2+"_"+c]; q=(P[:,0]>0)==(a[0]>0); p=P[q]; t1=((p-a)@(k-a))/((k-a)@(k-a)); t2=((p-k)@(d-k))/((d-k)@(d-k)); t=np.where((t1<1)|(t2<0),np.minimum(t1,1),1+np.clip(t2,0,9)); o[q]=t; ax=np.where(t[:,None]<1,a+(k-a)*t[:,None],k+(d-k)*(t[:,None]-1)); r[q]=ax
        return o,r
    lb,axb=long(0,"upperarm","lowerarm","hand",0); lj,axj=long(0,"thigh","calf","foot",0); L1=np.linalg.norm(J["lowerarm_l"]-J["upperarm_l"]); mch=haut.get("manche",.5)
    estbras=TB>.5; tors=~estbras
    # le haut : s_haut > 0 sous le tissu
    ourlet=wa-haut.get("ourlet",.9)*e_; av=N[:,2]>0; enc=haut.get("col",.10); dec=haut.get("decollete",.0); rn=np.hypot(P[:,0],P[:,2]-zn)
    fcol=lambda p,nz: (yn+enc-dec*st(p[:,2]-zn,.1,1.0)*st(-np.abs(p[:,0]),-1.1,0))-p[:,1]
    sh=np.where(estbras,(mch-lb)*L1,np.minimum(y-ourlet,np.where((rn<1.6)|(y>yn+.8),fcol(P,N[:,2]),9)))
    sh=np.where(TETE>.3,-1,sh)
    if jupe is None: lg=bas.get("long",2); yb=(kn+(J["thigh_l"][1]-kn)*(1-lg) if lg<=1 else kn+(an-kn)*(lg-1))-(.18 if lg==2 else 0); sb=np.where(estbras,-1,np.minimum(y-yb,wa+.1-y)); sb=np.where(TORSE+JAMBES+PIEDS>.4,sb,-1)
    else: yb=wa; sb=np.full(NV,-1.)
    Q=P.copy(); th=st(sh,0,.12); tb=st(sb,0,.12)*(1-th)
    # les pieds deviennent des chaussures : orteils fondus, semelle
    if chauss is not None:
        mp=st(-(y-(an+.15)),0,.3)*(PIEDS+groupe("calf")>.3); Q=lisse(Q,8,mp)
        for c in(1,-1):  # l'enveloppe du pied : plus d'orteils, une vraie chaussure
            f=(P[:,0]*c>0)&(mp>.02)&(PIEDS+groupe("calf")>.3); ff=np.where(f)[0]; q=Q[ff]; z0,z1=q[:,2].min(),q[:,2].max(); u=(q[:,2]-z0)/(z1-z0); xc=np.polyval(np.polyfit(q[:,2],q[:,0],1),q[:,2]); yc=sol+.38*e_; an2=np.arctan2(q[:,1]-yc,q[:,0]-xc); r_=np.hypot(q[:,0]-xc,q[:,1]-yc); nz,na=14,20; R=np.zeros((nz,na)); iz=np.clip((u*nz).astype(int),0,nz-1); ia=((an2+np.pi)/(2*np.pi)*na).astype(int)%na; np.maximum.at(R,(iz,ia),r_)
            for k in range(nz): 
                if (R[k]==0).any(): R[k]=np.where(R[k]==0,R[k][R[k]>0].mean() if (R[k]>0).any() else .2,R[k])
            R[-1]=np.maximum(R[-1],.62*R[-2]); R=nd.gaussian_filter(R,(.8,1.),mode=("nearest","wrap"))+.07; rr=nd.map_coordinates(R,[u*nz-.5,(an2+np.pi)/(2*np.pi)*na-.5],order=1,mode="nearest"); k=np.maximum(rr,r_); av_=st(u,.0,.1); k=r_+(k-r_)*mp[ff]*av_; Q[ff,0]=xc+(q[:,0]-xc)*k/np.maximum(r_,1e-6); Q[ff,1]=np.maximum(yc+(q[:,1]-yc)*k/np.maximum(r_,1e-6),sol-.06)
        Q=lisse(Q,3,mp*.8)
    else: mp=np.zeros(NV)
    ample=haut.get("ample",1.); epb=.16
    n0=normales(lisse(P,6,np.ones(NV)),FA); Q=Q+n0*((.14+.05*ample)*th+epb*tb)[:,None]
    # les tissus tombent droit : manches et jambes de pantalon ne collent plus à la peau
    def tombe(Q,ax,m,R): r=Q-ax; l=np.linalg.norm(r,axis=1,keepdims=True); c=np.maximum(l,R[:,None]); return Q+(r/np.maximum(l,1e-6)*(c-l))*m[:,None]
    rb=np.linalg.norm(P-axb,axis=1); rc=np.median(rb[estbras&(lb>.8)&(lb<1.1)]); Rm=np.where(lb<1,rc*(1.32+.10*ample),rc*(1.36-.34*np.clip(lb-1,0,1))); Q=tombe(Q,axb,(th*st(lb,.25,.6))*estbras,Rm)
    if jupe is None:
        rj=np.linalg.norm(P-axj,axis=1); g_=np.median(rj[(JAMBES>.6)&(lj>.85)&(lj<1.1)]); w_=bas.get("ample",1.); Rj=g_*np.where(lj<1,1.18+.06*w_,1.20+.06*w_-.10*np.clip(lj-1,0,1)); Q=tombe(Q,axj,tb*st(lj,.35,.75),Rj)
    if haut.get("droit",True):  # la chemise pend depuis la poitrine
        o=J["spine_03"]; an_=lambda p: np.arctan2(p[:,0],p[:,2]-o[2]); c=tors&(np.abs(y-o[1]+.2)<.35)&(TORSE>.5); bi=((an_(P)+np.pi)/(2*np.pi)*24).astype(int)%24; rr=np.hypot(P[:,0],P[:,2]-o[2]); RC=np.array([rr[c&(bi==k)].max() if (c&(bi==k)).any() else 0 for k in range(24)]); RC=nd.gaussian_filter1d(np.where(RC==0,RC[RC>0].mean(),RC),1.2,mode="wrap"); f=(an_(Q)+np.pi)/(2*np.pi)*24-.5; i=np.floor(f).astype(int); f=f-i; R=RC[i%24]*(1-f)+RC[(i+1)%24]*f; r=np.hypot(Q[:,0],Q[:,2]-o[2]); k=np.maximum(r,R*haut.get("tombe",.96)); m=th*tors*st(o[1]-y,-.2,1.); q=1+(k/np.maximum(r,1e-6)-1)*m; Q[:,0]*=q; Q[:,2]=o[2]+(Q[:,2]-o[2])*q
    Q=lisse(Q,2,(np.maximum(th,tb)>.9)*1.); 
    ey0=(P[np.unique(np.concatenate(G["helper-l-eye"]))].mean(0)+P[np.unique(np.concatenate(G["helper-r-eye"]))].mean(0))/2; hau=P[TETE>.9][:,1].max()-ey0[1]
    ch=np.clip(lisse(CRANE,3,np.ones(NV)),0,1); ch=ch*st((y-ey0[1])/hau-(.40 if coiffe!='chauve' else 9)*st(P[:,2],ey0[2]-1.25,ey0[2]-.55)+.10*np.clip(.5-np.abs(P[:,0]),0,1),-.02,.07)
    if foulard: ch=np.maximum(ch,st(y,J["head"][1]+1.62*e_,J["head"][1]+1.75*e_)*(TETE>.8))
    vol=dict(court=.07,ras=.03,afro=.46,tresses=.12,chignon=.10,chauve=0,nattes=.12).get(coiffe,.07) if not foulard else .22
    if vol>.2: Q=lisse(Q,14 if foulard else 8,ch)
    Q=Q+normales(Q,FA)*(vol*ch*(1+(.10*b3(P,9,3) if coiffe=="afro" else 0)))[:,None]
    N=normales(Q,FA); cav=np.einsum("ij,ij->i",moy(P)-P,normales(P,FA)); cav=lisse(cav,1,np.ones(NV))
    # -------------------------------------------------- la peinture
    faces=FA; garde=np.ones(len(FA),bool)
    if jupe is not None: garde=~((y[FA]<wa-.25).all(1)&(y[FA]>(an+.75 if jupe["long"]==2 else kn+.35)).all(1)&(JAMBES+TORSE)[FA].min(1).astype(bool)&~estbras[FA].any(1))
    K,BW=_corps_uv(); K=K.copy(); BW=BW.copy(); tri=TRI; gt=np.concatenate([garde,garde]); K[(K>=0)&~gt[np.maximum(K,0)]]=-1
    if jupe is not None:
        lgj=jupe["long"]; bj=an+.55 if lgj==2 else kn-.25; fj=(P[FJ][:,:,1].mean(1)>bj); FJ_=FJ[fj]; ec=(.50,.29) if lgj==2 else (.44,.15); uj=UJ[fj]; uj=(uj-uj.reshape(-1,2).min(0))/np.ptp(uj.reshape(-1,2),axis=0); uj=uj*ec+(.13,.555); tj=np.concatenate([FJ_[:,[0,1,2]],FJ_[:,[0,2,3]]]); tuj=np.concatenate([uj[:,[0,1,2]],uj[:,[0,2,3]]]); K,BW=trace(tj,tuj,K,BW,len(TRI)); tri=np.concatenate([TRI,tj])
        c0=J["pelvis"]; t=np.clip((c0[1]-y)/(c0[1]-an),0,1); f=jupe.get("evase",1.0)-.16*t; ij=np.unique(FJ_); Q[ij,0]*=f[ij]; Q[ij,2]=c0[2]+(P[ij,2]-c0[2])*f[ij]; NJ=normales(Q,FJ_); N[ij]=NJ[ij]; Q[ij]+=N[ij]*.05
    m=K>=0; t=tri[K[m]]; bw=BW[m][:,:,None]; I=lambda a: (a[t]*(bw if a.ndim>1 else bw[:,:,0])).sum(1); p=I(P); n=I(N); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); est_j=K[m]>=len(TRI); x,yy,z=p.T; xx=np.abs(x)
    tb_,te,lbt,ljt,cavt,cht,lv,mpt=[I(a) for a in(TB,TETE,lb,lj,cav,ch,LEVRES,mp)]; br=tb_>.5; mainp=I(MAIN)
    c=np.tile(peau,(len(p),1)); fin=bruit(1.1,g)[m]; moyn=bruit(7,g+1)[m]; c*=(1+.045*fin+.05*moyn+.04*b3(p,1.7,g))[:,None]
    ro=np.array([1.10,.93,.88]); c=mel(c,peau*ro*1.02,.35*st(b3(p,2.3,g+4),.2,1)*(te>.5))
    # le visage
    ey=[Q[np.unique(np.concatenate(G["helper-%s-eye"%q]))] for q in "lr"]; eo=[(q.max(0)+q.min(0))/2 for q in ey]; er=np.ptp(ey[0],axis=0)/2; er=er.mean(); hx=abs(eo[0][0]); hy=(eo[0][1]+eo[1][1])/2; hz=eo[0][2]; face=(te>.6)&(z>hz-.35)
    dl=np.minimum(*[np.linalg.norm(p-q,axis=1) for q in eo]); oeil=face&(dl<er*2.3)
    c=mel(c,peau*np.array([.74,.68,.68]),.42*st(-dl,-er*1.75,-er*1.1)*face); u_=(xx-hx)/er; w_=(yy-hy)/er
    c=mel(c,(.045,.035,.035),(.92 if not dort else .75)*st(-dl,-er*1.12,-er*1.02)*face*st(w_,-.55,.10))
    c=mel(c,peau*.55,.5*st(-dl,-er*1.10,-er*1.02)*face*(w_<-.1))
    fem=coiffe in("tresses","chignon","nattes") or foulard is not None; by=1.86+.10*np.clip(u_+.3,-1,.9)-.34*np.clip(u_-.6,0,2)**1.2; ep=(.20 if fem else .30)*st(-u_,-1.75,.4)*st(u_,-1.35,-.9); poil=.72+.45*bruit(.9,5)[m]
    c=mel(c,cheveux*(1+1.6*vieux),np.clip(st(ep-np.abs(w_-by),-.10,.12)*poil,0,.95)*(ep>.01)*face)
    lc=np.array(levres) if levres is not None else peau*np.array([.98,.72,.72]); c=mel(c,lc,.62*st(lv,.15,.7)); ly=yy[lv>.6].mean() if (lv>.6).any() else 0; c=mel(c,peau*.28,.9*st(-np.abs(yy-ly-.0),-.05,-.0)*(lv>.6)*0)
    if barbe: 
        nzb=hz; bm=st(-yy,-(hy-1.05),-(hy-1.75))*(te>.35)*st(z,hz-1.35,hz-.8)*(1-st(lv,.1,.5)); mo=st(-np.abs(yy-(ly+.24)),-.17,-.05)*st(-xx,-.62,-.45)*face*(1-st(lv,.1,.5)); c=mel(c,cheveux*(1+7*vieux),np.clip(np.maximum(bm,mo)*barbe*(.75+.5*bruit(.8,8)[m]),0,.95))
    if vieux: c*=(1-.13*vieux*st(np.sin(yy*22+1.2*np.sin(x*5)),.6,1)*face*(yy>hy+er*2.4))[:,None]; c=mel(c,peau*.62,.45*vieux*st(-np.abs(xx-.52-.30*(ly+.9-yy)),-.06,0)*face*(yy<ly+.95)*(yy>ly-.1))
    # paumes et ongles plus clairs
    pau=st(-n[:,1],.15,.7)*st(mainp,.6,.95); c=mel(c,np.minimum(peau*np.array([1.42,1.36,1.34]),.86),.62*pau)
    # creux et plis : l'ombre s'y pose
    ao=np.clip(cavt/.05,-1,1); c*=(1-.38*np.clip(ao,0,1)+.05*np.clip(-ao,0,1))[:,None]
    # la chevelure
    if not foulard and coiffe!="chauve":
        cc=np.tile(np.asarray(cheveux,float),(len(p),1)); gr=1+.55*bruit(1.0,9)[m]+.25*bruit(2.2,10)[m]; cc*=np.clip(gr,.35,2.2)[:,None]
        if vieux: cc=mel(cc,(.55,.54,.52),vieux*st(bruit(1.2,11)[m],-.4,.6))
        a=st(cht+.16*bruit(1.3,12)[m],.38,.62) if coiffe not in("tresses","nattes") else st(cht,.35,.55)
        if coiffe in("tresses","nattes"): q=np.arctan2(x,yy-hy+.6)*7.5 if coiffe=="nattes" else x*6.2; ra=st(-np.abs(((q/np.pi)%1)-.5),-.09,-.03); br_=.70+.5*np.abs(np.sin(z*13+np.pi*np.floor(q/np.pi))); cc*=br_[:,None]; cc=mel(cc,peau*.80,.75*ra)
        if coiffe=="ras": a*=.80
        c=mel(c,cc,a)
    if foulard:
        tis=foulard; uu=np.arctan2(x,z-hz+1)*1.35; c=np.where((cht>.45)[:,None],tissu(tis,uu,yy+.35*xx),c); pl=.80+.24*np.abs(np.sin((yy*1.0+.9*xx*np.sign(z-hz+.9))*4.2+b3(p,2,2))); c=np.where((cht>.45)[:,None],c*pl[:,None],c); c*=(1-.55*st(-np.abs(cht-.42),-.10,0))[:,None]
    # les habits
    sht=np.where(br,(mch-lbt)*L1,np.minimum(yy-ourlet,np.where((np.hypot(x,z-zn)<1.6)|(yy>yn+.8),fcol(p,n[:,2]),9))); sht=np.where(te>.3,-1,sht); sht=np.where(est_j,-1,sht)
    if jupe is None: sbt=np.where(br|(te>.2)|est_j,-1,np.minimum(yy-yb,wa+.1-yy)); 
    else: sbt=np.where(est_j,1,-1)
    F=dict(x=x,y=yy,z=z,xx=xx,n=n,p=p,br=br,lb=lbt,lj=ljt,av=n[:,2]>0,wa=wa,yn=yn,zn=zn,ourlet=ourlet,kn=kn,an=an,J=J,e=e_,sh=sht,sb=sbt,m=m,L1=L1,mch=mch,main=mainp,pied=I(PIEDS),te=te,sol=sol,hy=hy,hz=hz,estj=est_j,mp=mpt,chest=yn-1.65*e_)
    uu=np.where(br,p@np.array([0,0,1.])*1.0+7*np.sign(x),np.arctan2(x,z-J["spine_03"][2])*1.55); vv=np.where(br,lbt*L1,yy)
    plis=lambda e,k: 1+k*(.6*b3(p*np.array([1.,.55,1.]),e,21)+.4*b3(p*np.array([.6,1.4,.6]),e*1.7,22))
    if jupe is None: cb=habille_bas(bas,F,uu,vv); cb*=plis(3.0,.085)[:,None]; gen=st(-np.abs(ljt-1),-.22,0); cb*=(1-.13*gen*np.abs(np.sin(yy*9+x*3)))[:,None]; bo=st(ljt,1.72,1.95); cb*=(1-.16*bo*np.abs(np.sin(yy*11+2*x)))[:,None]
    else: a_=np.arctan2(x,z-J["pelvis"][2]); cb=tissu(jupe,a_*1.75,yy); cb*=(1+.10*np.sin(a_*9+1.5*np.sin(yy*.8)))[:,None]*plis(2.2,.06)[:,None]; cb*=(1-.25*st(-(yy-bj),-.16,-.06))[:,None]
    c=np.where((sbt>0)[:,None],cb,c); omb=lambda s_,l=.30,k=.42: 1-k*st(s_,-l,0)*(s_<=0)
    if jupe is None: c*=np.where((sht<=0)&(sbt<=0),omb(sbt,.35),1)[:,None]
    cH=habille_haut(haut,F,uu,vv); cH*=plis(2.7,.075*haut.get("plis",1))[:,None]; cd=st(-np.abs(lbt-1),-.28,0)*br; cH*=(1-.13*cd*np.abs(np.sin(lbt*26+z*3)))[:,None]; ai=st(yy,wa+1.2,yn-1.2)*0; cH*=(1-.10*st(-(yy-wa),-.9,.4)*~br*np.abs(np.sin(yy*6+2.2*np.sin(x*1.6))))[:,None]
    c=np.where((sht>0)[:,None],cH,c); c*=np.where(sht<=0,omb(sht),1)[:,None]; c*=(1-.28*st(-np.abs(sht-.05),-.045,0))[:,None]
    if chauss is not None:
        sm=np.array(chauss,float); cs=np.tile(sm,(len(p),1))*(1+.08*moyn)[:,None]; qs=I(Q)[:,1]-sol; cs=mel(cs,(.07,.07,.07) if sum(chauss)<1.6 else (.86,.86,.84),st(-qs,-.20,-.16)); cs=mel(cs,sm*.45,st(-np.abs(qs-.20),-.05,0)); c=np.where((mpt>.5)[:,None],cs,c)
        if bas and bas.get("sandale"): pass
    if gants is not None: c=np.where((st(mainp,.45,.5)*(lbt>1.86)>.5)[:,None],np.array(gants)*(1+.05*moyn)[:,None]*(1-.3*np.clip(ao,0,1))[:,None],c)
    if peins: c=peins(c,F) 
    im=np.zeros((T,T,3)); im[m]=np.clip(c,0,1)
    # les coins gardés : l'œil, les cheveux, le blanc
    pl_=lambda q,l: (slice(int((q[1]-l)*T),int((q[1]+l)*T)),slice(int((q[0]-l)*T),int((q[0]+l)*T)))
    gy,gx=np.mgrid[-1:1:complex(int(.10*T)),-1:1:complex(int(.10*T))]; r=np.hypot(gx,gy)*1.25; o=np.ones(r.shape+(3,))*np.array([.80,.765,.735]); o=mel(o,(.62,.42,.36),.5*st(np.abs(gx),.55,.95)); o=mel(o,(.10,.055,.04),st(-r,-.60,-.54)); o=mel(o,(.20,.115,.075),st(-r,-.50,-.36)*st(gy,-.3,.5)); o=mel(o,(.015,.012,.012),st(-r,-.27,-.23)); o=mel(o,(1,1,1),st(-np.hypot(gx+.17,gy+.20),-.12,-.07)); o*=(1-.42*st(-gy,.15,.75))[...,None]
    a=int((EY[1]-.05)*T); b=int((EY[0]-.05)*T); im[a:a+o.shape[0],b:b+o.shape[1]]=o; msk=m.copy(); msk[a:a+o.shape[0],b:b+o.shape[1]]=True
    q=pl_(CA,.025); im[q]=np.asarray(cheveux)*np.clip(1+.6*bruit(1.0,9)[q]+.35*np.sin(np.mgrid[q][0]*.9)[:,:],.4,2)[...,None]; msk[q]=True; q=pl_(BL,.028); im[q]=1; msk[q]=True
    if foulard: q=pl_((.94,.06),.045); gy,gx=np.mgrid[q]; im[q]=tissu(foulard,gx.ravel()/T*22,gy.ravel()/T*22).reshape(gy.shape+(3,)); msk[q]=True
    ii=nd.distance_transform_edt(~msk,return_distances=False,return_indices=True); im=im[tuple(ii)]
    s.im=Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).resize((taille,taille),Image.LANCZOS)
    # -------------------------------------------------- le maillage
    ps=[(FA[garde],VT[FU[garde]])]
    if jupe is not None: ps.append((FJ_,uj))
    s.F=np.concatenate([a for a,_ in ps]); s.U=np.concatenate([b for _,b in ps]); s.P=Q; s.W=W
    s.prot=np.where(COUTURE,.12,1)*np.clip(1-.90*np.clip(TETE*(1-.75*ch*(z_bas(P,hz)))+.55*MAIN,0,1),.08,1); s.rig=[]; s.H=dict(hy=hy,hz=hz,hx=hx,er=er,top=Q[TETE>.9][:,1].max(),e=e_,larg=np.abs(P[TETE>.9][:,0]).max()+.04,yn=yn)
    for q,o in zip("lr",eo): Fe=q4(G["helper-%s-eye"%q]); i,k=np.unique(Fe,return_inverse=True); Pe=P[i]; ajoute(s,o+(Pe-o)*.985,k.reshape(Fe.shape),"head",(1,1,1),0,uv=np.array(EY)+np.stack([(Pe[:,0]-o[0]),-(Pe[:,1]-o[1])],1)/er*.040)
    if foulard:
        for dx,dy,dz,r in((0,.22,-.62,(.50,.34,.40)),(.26,.30,-.52,(.26,.34,.18)),(-.26,.30,-.52,(.26,.34,.18))): boule(s,(dx*e_,s.H["top"]+(dy-.30)*e_,hz-1.0+(dz+.3)),np.array(r)*e_,"head",(1,1,1),uv=(.94,.06,.035))
    if coiffe=="chignon": boule(s,(0,s.H["top"]-.28,hz-1.80),(.42*e_,.40*e_,.42*e_),"head",(1,1,1),uv=CA+(.018,))
    if coiffe in("tresses",):
        for k in range(15):
            a=(k/14-.5)*4.3; R=.86*s.H["larg"]; x0,z0=R*np.sin(a),hz-1.02-R*1.08*np.cos(a); h0=hy+.15+.35*np.cos(a); L=2.1+.5*np.cos(a)+.2*np.sin(k*5); tube(s,[(x0*(1+.10*t),h0-L*t*e_,z0-.12*t+.06*np.sin(t*5+k)) for t in np.linspace(0,1,6)],[.115,.125,.12,.115,.10,.06],"head",(1,1,1),uv=CA+(.018,))
    for f in plus: f(s)
    return s
def z_bas(P,hz): return st(-(P[:,2]-hz),.2,.9)
_uv=None
def _corps_uv():
    global _uv
    if _uv is None:
        f=ATELIER+"/uv.npz"
        if os.path.exists(f): d=np.load(f); _uv=(d["K"],d["B"])
        else: _uv=trace(TRI,TUV); np.savez(f,K=_uv[0],B=_uv[1])
    return _uv
_pg={}
def tissu(d,u,w):
    c=np.tile(np.array(d["c"],float),(len(u),1)); mo=d.get("motif")
    if mo is None: return c
    k=repr(mo)
    if k not in _pg: _pg[k]=pagne(d["c"],*mo[:3],mo[3],7)
    im=_pg[k]; e=mo[4] if len(mo)>4 else 1.6; return im[((w/e)%1*511).astype(int),((u/e)%1*511).astype(int)].copy()
def habille_haut(h,F,u,w):
    c=tissu(h,u,w); x,y,xx,n=F["x"],F["y"],F["xx"],F["n"]; g=h.get("genre","tshirt"); dev=(n[:,2]>.05)&~F["br"]; ch,wa,yn=F["chest"],F["wa"],F["yn"]; base=np.array(h["c"],float); so=base*.72
    def ligne(d,l=.022,k=.5): return 1-k*st(-np.abs(d),-l*2,-l*.5)
    if g in("chemise","pilote","abacost","costume","uniforme"):
        pat=dev&(xx<.30); c*=np.where(dev,np.minimum(ligne(x-.17),ligne(x+.17)*.2+.8),1)[:,None]
        if g!="costume":
            for k in range(8): yb=yn-.55-k*.62*F["e"]; b=dev&(np.hypot(x,y-yb)<.055); c[b]=np.array([.93,.93,.90]) if base.mean()<.6 else np.array([.72,.72,.70])
        for sx in((-1,1) if g!="chemise" else (1,)):   # les poches de poitrine
            px=x*sx; po=dev&(px>.42)&(px<1.12)&(y<ch+.25)&(y>ch-.62); bd=np.minimum(np.minimum(px-.42,1.12-px),np.minimum(ch+.25-y,y-ch+.62)); c*=np.where(po,1-.38*st(-bd,-.05,-.01),1)[:,None]; c*=np.where(po,1-.30*st(-np.abs(y-ch-.02),-.035,0),1)[:,None]
        # le col rabattu, deux pointes nettes
        dy=yn+h.get("col",.10)-y; co=dev&(dy<.62-.0*xx)&(xx>.02)&(dy>-.4)&(xx<.95)&(dy<.10+.95*(xx+.02))&(dy<1.05-.75*xx); c=np.where(co[:,None],base*1.04 if base.mean()<.9 else base,c); bo=np.minimum(.10+.95*(xx+.02)-dy,1.05-.75*xx-dy); c*=np.where(dev&(np.abs(bo)<.05)&(dy<.75)&(dy>-.2)&(xx<.95),.62,1)[:,None]
    if g=="polo": pat=dev&(xx<.15)&(y>yn-1.1); c*=np.where(dev&(y>yn-1.1),ligne(xx-.15),1)[:,None]; c=np.where(((F["sh"]<.22)&~F["br"]&(y>ch))[:,None],so,c)
    if g=="tshirt": c*=np.where(~F["br"]&(y>ch),ligne(F["sh"]-.17,.02,.35),1)[:,None]
    if h.get("ourlet_c") is not None: c=np.where((F["sh"]<.17)[:,None],np.array(h["ourlet_c"]),c)
    if g=="costume":   # veste ouverte sur chemise blanche et cravate, revers
        v_=dev&(y>wa+.75)&(xx<.62*st(y,wa+.75,yn+.1)+.02); c=np.where(v_[:,None],np.array([.93,.93,.95]),c); rv=dev&~v_&(xx<.62*st(y,wa+.75,yn+.1)+.40*st(y,wa+.9,ch+.5))&(y>wa+.85); c=np.where(rv[:,None],base*1.18,c); e1=.62*st(y,wa+.75,yn+.1)+.02; c*=np.where(dev&(y>wa+.7),1-.45*st(-np.abs(xx-e1),-.05,-.01),1)[:,None]; c*=np.where(dev&(y<=wa+.75),ligne(x-.05),1)[:,None]
        cr=v_&(xx<.10+.06*st(-y,-yn,-wa)); c=np.where(cr[:,None],np.array(h.get("cravate",(.60,.10,.12)))*(1+.18*np.sign(np.sin((x+y)*18)))[:,None],c)
        for k in(0,1): b=dev&(np.hypot(x-.10,y-(wa+.35-.55*k))<.07); c[b]=.06
    elif h.get("cravate") is not None: a=yn-.10-y; l=np.where(a<.28,.17-.18*a/.28*.6,.075+.085*st(a,.28,3.2)); cr=dev&(xx<l)&(a>-.12)&(y>wa+.15); c=np.where(cr[:,None],np.array(h["cravate"],float),c); c*=np.where(dev&(y>wa)&(a>-.1),1-.40*st(-np.abs(xx-l),-.05,-.01),1)[:,None]
    if h.get("epaulettes"):   # la patte d'épaule noire et ses galons d'or
        J=F["J"]; a=J["upperarm_l"]; t=(xx-.95*F["e"])/(a[0]*1.10-.95*F["e"]); dz=F["z"]-a[2]-.02; ep=(n[:,1]>.35)&(t>0)&(t<1)&(np.abs(dz)<.34)&(F["te"]<.2); c=np.where(ep[:,None],np.array([.055,.06,.10]),c)
        for k in range(h["epaulettes"]): g_=ep&(np.abs(t-(.90-.155*k))<.048); c=np.where(g_[:,None],np.array([.95,.76,.28]),c)
    if h.get("ailes"):  # l'insigne du pilote, les ailes d'or
        px,py=x-.78,y-(ch+.42); a=dev&((np.hypot(px,py)<.085)|((np.abs(px)<.36)&(np.abs(py-.03*np.cos(px*4))<.055*(1-np.abs(px)/.42)))); c=np.where(a[:,None],np.array([.93,.74,.26]),c)
    if g!="robe" and h.get("ceinture") is not None: b=~F["br"]&(np.abs(y-F["ourlet"]-.10)<.13); c=np.where(b[:,None],np.array(h["ceinture"],float),c); q=b&dev&(xx<.17); c=np.where(q[:,None],np.array([.86,.80,.55]),c)
    return c
def habille_bas(b,F,u,w):
    c=tissu(b,u,w); x,y,z,xx,n=F["x"],F["y"],F["z"],F["xx"],F["n"]; J=F["J"]
    if b.get("jean"): c*=(1+.10*np.sin((x+y)*60)*.6)[:,None]; de=st(-np.abs(xx-J["calf_l"][0]),-.6,0)*st(n[:,2],.2,.9)*st(-np.abs(F["lj"]-.72),-.6,0); c=mel(c,np.minimum(np.array(b["c"])*1.6+.08,.85),.45*de); c*=np.where(np.abs(n[:,2])<.10,.80,1)[:,None]
    elif b.get("pli",True): c*=(1+.10*st(-np.abs(xx-np.interp(y,[F["an"],F["kn"],J["thigh_l"][1]],[J["foot_l"][0],J["calf_l"][0],J["thigh_l"][0]])),-.09,-.01)*(n[:,2]>.2))[:,None]
    c*=np.where((n[:,2]>.1)&(y>J["thigh_l"][1]-.3),1-.35*st(-np.abs(xx-.03),-.05,-.01),1)[:,None]
    if b.get("poches"): po=(np.abs(n[:,0])>.55)&(np.abs(y-F["kn"]-1.3)<.62); c*=np.where(po,1-.3*st(np.abs(y-F["kn"]-1.3),.52,.60),1)[:,None]
    ce=b.get("ceinture",(.10,.08,.07)); 
    if ce is not None: k=(y>F["wa"]-.22); c=np.where(k[:,None],np.array(ce,float),c); c=np.where((k&(n[:,2]>.2)&(xx<.15))[:,None],np.array([.80,.76,.62]),c)
    return c
# ------------------------------------------------------------ les accessoires, fixés à un os
def ajoute(s,P,F,os_,c,mat=0.,uv=None):
    P=np.asarray(P,float); s.rig.append((P,np.asarray(F),os_,np.tile(np.array(tuple(c)+(mat,),float),(len(P),1)),np.tile(np.array(BL),(len(P),1)) if uv is None else np.asarray(uv,float)))
def boule(s,o,r,os_,c,mat=0.,n=16,k=9,bas=np.pi,uv=None):
    t=np.linspace(0,bas,k); h=np.linspace(0,2*np.pi,n+1); P=np.stack([np.outer(np.sin(t),np.cos(h)),np.repeat(np.cos(t)[:,None],n+1,1),np.outer(np.sin(t),np.sin(h))],-1).reshape(-1,3)
    U=None if uv is None else np.array(uv[:2])+np.stack([np.tile(np.linspace(-1,1,n+1),k),np.repeat(np.linspace(-1,1,k),n+1)],1)*uv[2]
    ajoute(s,P*np.array(r)+np.array(o),[[a*(n+1)+b,a*(n+1)+b+1,(a+1)*(n+1)+b+1,(a+1)*(n+1)+b] for a in range(k-1) for b in range(n)],os_,c,mat,U)
def tube(s,pts,r,os_,c,mat=0.,n=7,uv=None):
    pts=np.array(pts,float); r=np.broadcast_to(r,(len(pts),)); P=[];U=[]
    for i,q in enumerate(pts):
        d=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]; d/=np.linalg.norm(d); a=np.cross(d,[.13,.2,.97]); a/=np.linalg.norm(a); b=np.cross(d,a)
        for k in range(n+1): t=k/n*2*np.pi; P.append(q+(a*np.cos(t)+b*np.sin(t))*r[i]); U.append((2*k/n-1,2*i/(len(pts)-1)-1))
    ajoute(s,P,[[i*(n+1)+k,i*(n+1)+k+1,(i+1)*(n+1)+k+1,(i+1)*(n+1)+k] for i in range(len(pts)-1) for k in range(n)],os_,c,mat,None if uv is None else np.array(uv[:2])+np.array(U)*uv[2])
def boite(s,o,d,os_,c,mat=0.,R=None):
    q=np.array([[x,y,z] for x in(-.5,.5) for y in(-.5,.5) for z in(-.5,.5)])*d; f=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]; P=np.concatenate([q[k] for k in f]); P=P if R is None else P@np.asarray(R).T; ajoute(s,P+np.array(o),np.arange(24).reshape(6,4),os_,c,mat)
def lunettes(c=(.06,.06,.07)):
    def f(s):
        h=s.H; z=h["hz"]+h["er"]*1.75
        for x in(-1,1):
            t=np.linspace(0,2*np.pi,15); tube(s,[(x*h["hx"]+h["er"]*1.55*np.cos(a),h["hy"]-.03+h["er"]*1.20*np.sin(a),z-.10*abs(np.cos(a)+x*0)) for a in t],.035,"head",c,.25,5); tube(s,[(x*(h["hx"]+h["er"]*1.5),h["hy"]+.05,z-.1),(x*(h["larg"]*.93),h["hy"]+.08,h["hz"]-.5),(x*(h["larg"]*.92),h["hy"]-.02,h["hz"]-1.25)],.03,"head",c,.25,5)
        tube(s,[(-h["hx"]+h["er"]*1.5,h["hy"]+.05,z),(h["hx"]-h["er"]*1.5,h["hy"]+.05,z)],.03,"head",c,.25,5)
    return f
def ecouteurs(c=(.08,.08,.09),micro=False,bord=(.75,.12,.14)):
    def f(s):
        h=s.H; R=h["larg"]*1.02; y0=h["hy"]-.12; H=h["top"]-y0+.10; z=h["hz"]-1.02; tube(s,[(R*np.cos(a),y0+H*np.sin(a),z) for a in np.linspace(0,np.pi,15)],.085,"head",c,.25,8)
        for x in(-1,1): 
            for r,d,co in((.40,.0,c),(.33,.10,bord)): boule(s,(x*(R+d*.9),y0,z),(.17,r*1.02,r),"head",co,.25,12,8)
        if micro: tube(s,[(R,y0-.2,z+.1),(R*.95,y0-.75,z+.75),(R*.45,y0-.98,z+1.28)],.032,"head",c,.0,5); boule(s,(R*.40,y0-.98,z+1.32),(.09,.08,.08),"head",(.05,.05,.05))
    return f
def telephone(s):
    a,b=s.J["hand_r"],s.J["middle_01_r"]; d=u_(b-a); n=paume(s,"r")[1]; R=repere(d,n); boite(s,b+d*.12+n*.26,(1.45,.08,.72),"hand_r",(.05,.05,.06),.25,R); boite(s,b+d*.12+n*.305,(1.32,.02,.62),"hand_r",(.35,.62,.95),1.,R)
def casquette(c,visiere=None,or_=False,pilote=False):
    def f(s):
        h=s.H; o=(0,h["hy"]+.62,h["hz"]-.98); L=h["larg"]*1.0
        if pilote:  # la casquette du commandant : plateau blanc, bandeau noir, feuilles d'or
            pr=[(0.,0),(.10,1.06),(.42,1.07),(.60,1.30),(.86,1.42),(1.0,1.30),(1.10,.6),(1.12,.001)]; n=22; t=np.linspace(0,2*np.pi,n+1); 
            P=np.array([[L*r*np.cos(a),o[1]+(.28*r*np.sin(a) if q>.5 else 0)+q*.95,o[2]+L*r*1.20*np.sin(a)] for q,r in pr for a in t]); F=[[i*(n+1)+k,i*(n+1)+k+1,(i+1)*(n+1)+k+1,(i+1)*(n+1)+k] for i in range(len(pr)-1) for k in range(n)]
            for i0,i1,co,ma in((0,3,(.05,.055,.09),0.),(3,7,(.95,.95,.96),0.)): ajoute(s,P,[q for j,q in enumerate(F) if i0<=j//n<i1],"head",co,ma)
            tube(s,[(L*1.09*np.sin(a),o[1]+.42,o[2]+L*1.30*np.cos(a)) for a in np.linspace(-1.2,1.2,11)],.045,"head",(.93,.74,.26),.5,5); boule(s,(0,o[1]+.72,o[2]+L*1.62),(.20,.22,.07),"head",(.95,.77,.30),.5,10,7)
        else: boule(s,o,(L*1.05,h["top"]-o[1]+.12,L*1.27),"head",c,0,18,8,np.pi*.52)
        v=visiere or c; n=11; a=np.linspace(-1.05,1.05,n); P=[];  r0=L*(1.24 if pilote else 1.22)
        for e in(0,1): P+=[(L*1.02*np.sin(k),o[1]+(.04 if pilote else -.02),o[2]+r0*np.cos(k)) if e==0 else (L*1.0*np.sin(k)*1.02,o[1]-(.30 if pilote else .14)*np.cos(k)-.02,o[2]+r0*np.cos(k)+.80*np.cos(k)**.7) for k in a]
        P=np.array(P); ajoute(s,np.concatenate([P,P-[0,.05,0]]),[[i,i+1,n+i+1,n+i] for i in range(n-1)]+[[2*n+i,3*n+i,3*n+i+1,2*n+i+1] for i in range(n-1)]+[[n+i,n+i+1,3*n+i+1,3*n+i] for i in range(n-1)],"head",v if not pilote else (.03,.03,.04),.25 if pilote else 0)
    return f
def casque(c,bande=None,bord=None):
    def f(s):
        h=s.H; o=(0,h["hy"]+.55,h["hz"]-.98); L=h["larg"]; H=h["top"]-o[1]+.32; boule(s,o,(L*1.24,H,L*1.45),"head",c,.25,24,11,np.pi*.52); tube(s,[(L*1.27*np.sin(a),o[1]-.03,o[2]+L*1.49*np.cos(a)) for a in np.linspace(0,2*np.pi,25)],.07,"head",bord or c,.25,6)
        if bande: 
            for q,co in zip((.30,.44),bande): tube(s,[(L*1.245*np.cos(np.arcsin(q))*np.sin(a),o[1]+H*q,o[2]+L*1.46*np.cos(np.arcsin(q))*np.cos(a)) for a in np.linspace(0,2*np.pi,25)],.06,"head",co,.25,6)
        for x in(-1,1): tube(s,[(x*L*1.10,o[1]-.02,o[2]+.2),(x*L*.86,h["hy"]-1.2,o[2]+.35),(0,h["hy"]-2.02,o[2]+.75)],.04,"head",(.12,.12,.12),0,5)
    return f
def beret(c=(.05,.05,.07)):
    def f(s): h=s.H; L=h["larg"]; o=(0,h["hy"]+.72,h["hz"]-.98); tube(s,[(L*1.06*np.sin(a),o[1],o[2]+L*1.27*np.cos(a)) for a in np.linspace(0,2*np.pi,23)],.10,"head",c,0,7); boule(s,(-.16,o[1]+.22,o[2]-.05),(L*1.24,.62,L*1.38),"head",c,0,20,10); boule(s,(.50,o[1]+.26,o[2]+L*1.22),(.12,.14,.05),"head",(.93,.74,.26),.5,8,6)
    return f
# ------------------------------------------------------------ les poses
def Rx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def Rz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def Ry(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def tourne_(a,t): a=a/np.linalg.norm(a); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
u_=lambda a: np.asarray(a,float)/np.linalg.norm(a)
def vers(a,b): a,b=u_(a),u_(b); c=np.cross(a,b); s=np.linalg.norm(c); return np.eye(3) if s<1e-6 else tourne_(c,np.arctan2(s,a@b))
def repere(d,n): d=u_(d); n=np.asarray(n,float); n=u_(n-d*(n@d)); return np.stack([d,n,np.cross(d,n)],1)
def paume(s,c): m=s.J["middle_01_"+c]-s.J["hand_"+c]; lu=s.J["pinky_01_"+c]-s.J["index_01_"+c]; p=np.cross(m,lu); return u_(m),u_(p*(1 if p[1]<0 else -1))
def doigt(s,b,t):
    n,c=b.rsplit("_",2)[0],b[-1]; f=u_(s.J[f"{n}_02_{c}"]-s.J[f"{n}_01_{c}"]); pa=paume(s,c)[1]
    if n=="thumb": pa=pa+u_(s.J["middle_01_"+c]-s.J["thumb_01_"+c]); t*=.45
    return tourne_(np.cross(f,pa),t)
def cadre(s,rot):
    M={};T_={}
    def f(b):
        if b in M: return
        p=RIG[b].get("parent")
        if p: f(p); fl=rot.get("poing_"+b[-1],rot.get("poing",.28)); M[b]=rot.get(b,M[p]@doigt(s,b,fl) if b[:-5] in("index","middle","ring","pinky","thumb") else M[p]); T_[b]=T_[p]+M[p]@(s.J[b]-s.J[p])
        else: M[b]=rot.get(b,np.eye(3)); T_[b]=s.J[b].copy()
    for b in OS: f(b)
    return M,T_
def main(s,rot,c,ou,dir_=None,pal=None,coude=(0,-1,0)):  # la main va se poser à l'endroit voulu (repère : bassin), le coude plie vers « coude »
    M,T_=cadre(s,rot); a=T_["upperarm_"+c]; h=T_["pelvis"]+np.asarray(ou,float); l1=np.linalg.norm(s.J["lowerarm_"+c]-s.J["upperarm_"+c]); l2=np.linalg.norm(s.J["hand_"+c]-s.J["lowerarm_"+c]); d=h-a; L=min(np.linalg.norm(d),(l1+l2)*.995); d=u_(d); x=(l1*l1-l2*l2+L*L)/(2*L); k=np.asarray(coude,float)*np.array([1 if c=="l" else -1,1,1]); k=u_(k-d*(k@d)); e=a+d*x+k*np.sqrt(max(l1*l1-x*x,0)); h=a+d*L
    r=dict(rot); r["upperarm_"+c]=vers(s.J["lowerarm_"+c]-s.J["upperarm_"+c],e-a); r["lowerarm_"+c]=vers(s.J["hand_"+c]-s.J["lowerarm_"+c],h-e)
    if dir_ is not None: g=np.array([1 if c=="l" else -1,1,1]); r["hand_"+c]=repere(np.asarray(dir_)*g,np.asarray(pal)*g)@repere(*paume(s,c)).T
    return r
def bras(s,c,av,ec=.12,coude=.25,tourne=0.): a,b=s.J["upperarm_"+c],s.J["lowerarm_"+c]; d=b-a; g=1 if d[0]>0 else -1; ang=np.arctan2(abs(d[0]),-d[1]); z=Rz(-g*(ang-ec)); y=Ry(-g*tourne); return {"upperarm_"+c:Rx(-av)@z,"lowerarm_"+c:y@Rx(-av-coude)@z}
def jambe(c,av,genou,pied=None,ec=0.): g=1 if c=="l" else -1; z=Rz(g*ec); return {"thigh_"+c:z@Rx(-av),"calf_"+c:z@Rx(-av+genou),"foot_"+c:z@Rx(0 if pied is None else pied)}
def marche(s,f,ampl=1.,porte=None):
    r={}
    for c,ph in(("l",0),("r",.5)):
        x=(f+ph)%1; a=.44*ampl*np.cos(2*np.pi*x)+.03; k=.10+.95*ampl*max(0,np.sin(2*np.pi*(x-.52)))**1.5*(x>.5)+.18*max(0,np.sin(4*np.pi*x))*(x<.25); r.update(jambe(c,a,k,(.55*max(0,-np.cos(2*np.pi*x))-.22*max(0,np.cos(2*np.pi*x))*(x>.8 or x<.1))*ampl)); r.update(bras(s,c,-.42*ampl*np.cos(2*np.pi*x),.10,.32) if porte!=c else bras(s,c,-.12,.12,.08))
    r["pelvis"]=Ry(.07*np.cos(2*np.pi*f)); r["spine_03"]=Ry(-.09*np.cos(2*np.pi*f))@Rx(.04); r["head"]=np.eye(3); return r
def debout(s,k=0.): return {**bras(s,"l",.05+.05*k,.10,.22),**bras(s,"r",.02,.10,.18),**jambe("l",.04,.05,0,.04),**jambe("r",-.03,.03,0,.04)}
def assis(s,cuisse=1.42,genou=1.50,ec=.07,dos=-.10,tete=.05): return {"pelvis":Rx(dos*.6),"spine_01":Rx(dos),"spine_02":Rx(dos),"spine_03":Rx(dos*.6),"neck_01":Rx(tete*.5),"head":Rx(tete),**jambe("l",cuisse,genou,.0,ec),**jambe("r",cuisse,genou,.0,ec)}
def siege(s,genre="cuisses",tete=.05,cote=0.):  # assis dans l'avion, chacun à sa façon
    r=assis(s,tete=tete); r["head"]=Ry(cote)@Rx(tete); e=s.H["e"]; M,T_=cadre(s,r); hi=T_["thigh_l"]-T_["pelvis"]; kn=T_["calf_l"]-T_["pelvis"]; h=.98*e
    cu=lambda k,dx=0.,dy=0.: hi*(1-k)+kn*k+np.array([dx,h+dy,0]); mi=lambda v,c: v*np.array([1 if c=="l" else -1,1,1])
    if genre=="cuisses":
        for c in "lr": r=main(s,r,c,mi(cu(.52 if c=="l" else .60,-.05),c),(-.25,-.12,1),(0,-1,-.1),(.9,-.5,-.6))
    elif genre=="jointes":
        r=main(s,r,"l",(.42*e,1.12*e,2.35*e),(-1,-.10,.45),(0,-.75,-.6),(.9,-.5,-.5)); r=main(s,r,"r",(-.46*e,1.36*e,2.40*e),(-1,-.10,.45),(0,-.75,-.6),(.9,-.5,-.5)); r["poing"]=.55
    elif genre=="accoudoir":
        for c in "lr": r=main(s,r,c,mi(np.array([2.05*e,1.95*e,2.25*e]),c),(0,-.05,1),(0,-1,0),(.7,-.7,-.7)); 
        r["poing"]=.45
    elif genre=="telephone":
        r=main(s,r,"r",(-.25*e,2.35*e,2.95*e),(.35,.75,.55),(.0,.55,-.85),(.7,-.9,-.3)); r=main(s,r,"l",cu(.50,-.05),(-.25,-.12,1),(0,-1,-.1),(.9,-.5,-.6)); r["poing_r"]=.85; r["head"]=Rx(.36)@Ry(-.10)
    elif genre=="croises":
        r=main(s,r,"l",(-.95*e,3.0*e,1.75*e),(-1,.10,-.2),(.1,-.2,-1),(1,-.6,.35)); r=main(s,r,"r",(.80*e,2.65*e,1.95*e),(-1,-.05,-.3),(.1,-.2,-1),(1,-.6,.45)); r["poing"]=.35
    elif genre=="crie":
        for c in "lr": r=main(s,r,c,mi(np.array([1.35*e,6.6*e,1.9*e]),c),(-.45,.8,.0),(-.4,-.3,-.85),(1,-.4,.4))
        r["poing"]=.4; r["head"]=Rx(.22)
    return r
def tete_mains(s): 
    r={**jambe("l",.03,.04,0,.05),**jambe("r",.03,.04,0,.05)}; h=s.H; e=h["e"]; o=np.array([h["larg"]*1.25,h["hy"]+.5,h["hz"]-.75])-s.J["pelvis"]
    for c in "lr": r=main(s,r,c,o*np.array([1 if c=="l" else -1,1,1]),(-.55,.75,-.1),(-1,-.4,0),(1,-.1,.35))
    return r
def ecrit_poses(s,poses):  # poses : nom -> (rotations, posé au sol ?)
    out={}
    for k,(r,pied,fin) in poses.items():
        m=s.fin if fin else s.gros; M,T_=cadre(s,r); A=np.array([M[b] for b in OS]); t=np.array([T_[b]-M[b]@s.J[b] for b in OS]); w=m["W"]; q=np.einsum("vb,bij,vj->vi",w,A,m["P"],optimize=True)+w@t; n=normales(q,m["F"]); co,i=np.unique(np.concatenate([m["F"].reshape(-1,1),np.round(m["U"].reshape(-1,2)*8192)],1),axis=0,return_inverse=True); vi=co[:,0].astype(int); PP=[q[vi]];NN=[n[vi]];CC=[np.tile([1,1,1,0.],(len(vi),1))];UU=[co[:,1:]/8192];FF=[i.reshape(-1,3)]; o=len(vi)
        for P,F,b,c,uv in s.rig: b=IX[b]; q2=P@A[b].T+t[b]; F=F if F.shape[1]==3 else np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]); PP.append(q2); NN.append(normales(q2,F)); CC.append(c); UU.append(uv); FF.append(F+o); o+=len(P)
        P=np.concatenate(PP); P=P-[0,P[:,1].min() if pied else T_["pelvis"][1],T_["pelvis"][2]]; N=np.concatenate(NN); tr=lambda q: np.stack([q[:,2],q[:,1],-q[:,0]],1); out[k]=(tr(P)*.1,tr(N),np.concatenate(CC),np.concatenate(UU),np.concatenate(FF))
    return out
if __name__=="__main__":
    quoi,ATELIER=sys.argv[1:3]; os.makedirs(ATELIER,exist_ok=True); exec(open(os.path.dirname(os.path.abspath(__file__))+"/gens_kin.py").read())
