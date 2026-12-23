# De vrais nuages : une densité en volume, la lumière du soleil qui la traverse, vue de profil. R = soleil, G = ciel, B = contre-jour, A = opacité.
import numpy as np,sys
from PIL import Image
from scipy.ndimage import gaussian_filter,zoom
from concurrent.futures import ProcessPoolExecutor
W,H,D=576,288,168
def bruit(r,ech): # bruit lissé entre 0 et 1
    o=np.zeros((D,H,W),np.float32); a=1.
    for e in ech:
        s=[max(4,int(round(n/e))+3) for n in(D,H,W)]; q=r.random(s).astype(np.float32); z=zoom(q,[(n+e*1.)/((k-1)*1.)/1. if 0 else n/(k-2) for n,k in zip((D,H,W),s)],order=2,mode="nearest")[:D,:H,:W]; o[:z.shape[0],:z.shape[1],:z.shape[2]]+=a*(1-np.abs(2*z-1)); a*=.52
    return (o-o.min())/(o.max()-o.min())
def nuage(i):
    r=np.random.default_rng(243+i); z,y,x=np.meshgrid(np.arange(D,dtype=np.float32),np.arange(H,dtype=np.float32),np.arange(W,dtype=np.float32),indexing="ij"); y=H-y
    d=np.full((D,H,W),-9.,np.float32); q_=W/768; plat=i in(5,6); base=70*q_; L=[]; m=11 if not plat else 13; larg=(225 if not plat else 300)*q_*r.uniform(.85,1.05)
    for k in range(m): t=k/(m-1)*2-1; R=(r.uniform(44,60)*(1-.42*t*t) if not plat else r.uniform(30,44)*(1-.4*t*t))*q_; L.append((W/2+t*larg,base+R*.72,D/2+r.uniform(-1,1)*(D/2-R-16*q_)*.8,R))
    pic=r.uniform(-.45,.45)
    for k in range(9 if not plat else 5): t=np.clip(pic+r.normal()*.30,-.8,.8); R=r.uniform(46,78)*q_*(1-.35*abs(t-pic)) if not plat else r.uniform(28,38)*q_; L.append((W/2+t*larg*.8,base+(r.uniform(40,150) if not plat else r.uniform(20,40))*q_*(1-.8*abs(t-pic)),D/2+r.uniform(-1,1)*max(0,D/2-R-16*q_),R))
    for x0,y0,z0,R0 in list(L): # les bourgeons, sur la peau des grosses boules
        for _ in range(9): v=r.normal(size=3); v/=np.linalg.norm(v); v[1]=abs(v[1])*.9+.05; R=R0*r.uniform(.24,.46); L.append((x0+v[0]*R0*.86,y0+v[1]*R0*.86,z0+v[2]*R0*.86,R))
    for cx,cy,cz,R in L:
        sx=slice(max(0,int(cx-R*1.4)),min(W,int(cx+R*1.4)+1)); sy=slice(max(0,int(H-cy-R*1.4)),min(H,int(H-cy+R*1.4)+1)); sz=slice(max(0,int(cz-R*1.4)),min(D,int(cz+R*1.4)+1)); w=(sz,sy,sx)
        if min(d[w].shape)==0: continue
        d[w]=np.maximum(d[w],(1-np.sqrt((x[w]-cx)**2+(y[w]-cy)**2+(z[w]-cz)**2)/R)*R/(46*q_))
    d=gaussian_filter(np.maximum(d,-1),1.1); b=bruit(r,[52,25,12,6,3.4]); s=d*1.9+(b-.66)*.95; s=np.clip(s*3.4,0,1); s*=np.clip((y-base*.70)/16,0,1); s*=np.clip(np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y))/18,0,1)
    k=.075; so=np.array([-.50,-.72,.48]); so/=np.linalg.norm(so) # vers le soleil (x, y image, z vers nous)
    def trav(v,pas,dirv): # épaisseur traversée vers la lumière
        t=np.zeros_like(v); 
        for j in range(1,pas+1): o=[int(round(c*j*5.3)) for c in dirv]; q=np.roll(v,(-o[0],-o[1],-o[2]),(0,1,2)); t+=q*5.3
        return t
    P=np.pad(s,((0,0),(0,0),(0,0))); ts=trav(P,20,(so[2],so[1],so[0])); tc=trav(P,14,(.15,-1.,0.))
    sol=np.exp(-ts*k*.42)*.62+np.exp(-ts*k*.09)*.38; ciel=np.exp(-tc*k*.20)*.75+.25*np.clip((y-base*.6)/150,0,1); ab=np.exp(-np.cumsum(s[::-1],0)*k*1.35); pr=np.concatenate([np.ones((1,H,W),np.float32),ab[:-1]]); w=(pr-ab); A=1-ab[-1]; q=np.maximum(w.sum(0),1e-5); R_=(w*sol[::-1]).sum(0)/q; G_=(w*ciel[::-1]).sum(0)/q; B_=np.clip(A*(1-A)*4,0,1)
    return i,np.stack([R_,G_,B_,A],-1)
if __name__=="__main__":
    at=np.zeros((H*4,W*2,4),np.uint8)
    with ProcessPoolExecutor(4) as ex:
        for i,q in ex.map(nuage,range(8)): 
            q[...,0]=np.clip(q[...,0]/np.percentile(q[...,0][q[...,3]>.6],97),0,1); at[(i//2)*H:(i//2+1)*H,(i%2)*W:(i%2+1)*W]=np.round(np.clip(q,0,1)*255)
    # les bords gardent la couleur du nuage pour éviter les liserés
    Image.fromarray(at).save(sys.argv[1]); f=Image.new("RGB",(W*2,H*4),(70,130,200)); a=at.astype(float)/255; so,ci,al=a[...,:1],a[...,1:2],a[...,3:]; c=so*np.array([1.,.97,.9])*.80+ci*np.array([.60,.72,.92])*.50; bg=np.array([.25,.5,.8]); Image.fromarray(np.uint8(np.clip(c*al+bg*(1-al),0,1)*255)).save(sys.argv[2])
