# Sort les modèles du film en version légère (un .npz par modèle) pour Blender. Usage : extrait.py <dossier de sortie>
import sys,os,json; import numpy as np
F3=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../../design/film-3d"); sys.path.insert(0,F3); os.chdir(F3); OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
import forme
_g,_r,_t,_c=forme.Gr.__init__,forme.rev,forme.tube,forme.cyl
def box(sx,sy,sz,r=0,x=0,y=0,z=0): # boîte à 12 triangles, arêtes vives
    P=[];N=[];U=[];Fa=[]
    for ax in range(3):
        for s in(1,-1):
            n=np.zeros(3); n[ax]=s; u=np.zeros(3); v=np.zeros(3); u[(ax+1)%3]=1; v[(ax+2)%3]=1; h=np.array([sx,sy,sz])/2
            q=[(n+a*u+b*v)*h for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]; i=len(P); P+=q; N+=[n]*4; U+=[(0,1),(1,1),(1,0),(0,0)]; Fa+=[[i,i+1,i+2],[i,i+2,i+3]] if s>0 else [[i,i+2,i+1],[i,i+3,i+2]]
    return forme.M(np.array(P)+[x,y,z],Fa,np.array(N),np.array(U))
Q=dict(rev=20,tube=5,cyl=10,v=1.7,boite=True)
forme_box=forme.box
forme.box=lambda *a,**k:(box if Q["boite"] else forme_box)(*a,**k)
forme.rev=lambda p,n=48,a0=0,a1=360:_r(p,min(n,Q["rev"]),a0,a1); forme.tube=lambda p,r,n=10:_t(p,r,min(n,Q["tube"])); forme.cyl=lambda r,h,n=24,*a,**k:_c(r,h,min(n,Q["cyl"]),*a,**k)
def gi(s,lo,hi,v): _g(s,lo,hi,v*Q["v"])
forme.Gr.__init__=gi
class Sc_(forme.Scene):
    def __init__(s): super().__init__(); s.d=[]; s.parts=[]
    def mat(s,c=(.5,.5,.5),rough=.5,metal=0,coat=0,kind=0,emis=(0,0,0),ek=1,tex=-1,etex=-1,bump=0,p=(0,0,0,0),tint=False,w=0):
        s.d.append(dict(c=[float(x) for x in c],rough=float(rough),metal=float(metal),coat=float(coat),kind=kind,emis=[float(x) for x in emis],tex=tex,etex=etex,p=[float(x) for x in p])); return len(s.d)-1
    def model(s,*parts): s.parts.append(parts); return len(s.parts)-1
forme.Scene=Sc_
def ecrire(sc,i,nom,mv=None):
    a=[];k=0
    d={}
    for m,mt in sc.parts[i]: d.setdefault(mt,[]).append(m if mv is None else m.t(mv))
    o={}; info=[]
    for j,(mt,ms) in enumerate(d.items()):
        m=forme.cat(*ms) if len(ms)>1 else ms[0]; o[f"p{j}"]=np.asarray(m.p,np.float32); o[f"n{j}"]=np.asarray(m.n,np.float32); o[f"u{j}"]=np.asarray(m.uv,np.float32); o[f"f{j}"]=np.asarray(m.f,np.int32); k+=len(m.f); x=dict(sc.d[mt])
        for q in("tex","etex"):
            if x[q]>=0:
                from PIL import Image
                f=f"{nom}-{q}{x[q]}.png"; Image.fromarray(sc.tex[x[q]]).save(f"{OUT}/{f}"); x[q]=f
            else: x[q]=None
        info.append(x)
    np.savez_compressed(f"{OUT}/{nom}.npz",info=json.dumps(info),**o); print(f"{nom:22s} {k:7d} triangles  {len(info)} matières",flush=True)
