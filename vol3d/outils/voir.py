# Planche de contrôle : dessine des modèles .c3d (une partie chacun) avec un petit peintre à profondeur. voir.py sortie.jpg cap dossier nom:partie ...
import sys,json,struct,numpy as np; from PIL import Image
def lis(f):
    b=open(f,"rb").read(); n=struct.unpack_from("<I",b,4)[0]; h=json.loads(b[8:8+n]); d=b[8+n:]; r={}
    for p in h["parties"]:
        q=np.frombuffer(d,[("p","<u2",3),("n","i1",3),("c","u1",4),("z","u1"),("u","<u2",2)],p["nv"],p["o"]); r[p["nom"]]=(q["p"]/65535*np.array(p["e"])+p["lo"],q["n"]/127,q["c"][:,:3]/255,np.frombuffer(d,"<u4" if p["large"] else "<u2",p["ni"],p["o"]+18*p["nv"]).reshape(-1,3))
    return r
def rend(P,N,C,F,cap,W=300,H=420,haut=2.0,site=.12,cx=0,cy=None):
    c,s=np.cos(cap),np.sin(cap); R=np.array([[c,0,s],[0,1,0],[-s,0,c]]); t=site; X=np.array([[1,0,0],[0,np.cos(t),-np.sin(t)],[0,np.sin(t),np.cos(t)]]); A=X@R; p=P@A.T; n=N@A.T; k=H*.92/haut; x=W/2+(p[:,0]-cx)*k; y=H*.96-(p[:,1]-(0 if cy is None else cy))*k; L=np.array([.4,.7,.6]); L/=np.linalg.norm(L); col=C*(np.clip(n@L,0,1)*.85+.38)[:,None]; I=np.full((H,W,3),(.80,.86,.92)); Z=np.full((H,W),-1e9)
    for a,b,d in F:
        x0,x1=int(max(0,min(x[a],x[b],x[d]))),int(min(W-1,max(x[a],x[b],x[d])))+1; y0,y1=int(max(0,min(y[a],y[b],y[d]))),int(min(H-1,max(y[a],y[b],y[d])))+1
        if x0>=x1 or y0>=y1: continue
        D=(y[b]-y[d])*(x[a]-x[d])+(x[d]-x[b])*(y[a]-y[d])
        if abs(D)<1e-9: continue
        gx,gy=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); u=((y[b]-y[d])*(gx-x[d])+(x[d]-x[b])*(gy-y[d]))/D; v=((y[d]-y[a])*(gx-x[d])+(x[a]-x[d])*(gy-y[d]))/D; w=1-u-v; z=u*p[a,2]+v*p[b,2]+w*p[d,2]; m=(u>=0)&(v>=0)&(w>=0)&(z>Z[y0:y1,x0:x1]); Z[y0:y1,x0:x1][m]=z[m]; I[y0:y1,x0:x1][m]=(u[...,None]*col[a]+v[...,None]*col[b]+w[...,None]*col[d])[m]
    return (np.clip(I,0,1)*255).astype(np.uint8)
if __name__=="__main__":
    im=[]
    for a in sys.argv[4:]:
        n,p=a.split(":"); P,N,C,F=lis(f"{sys.argv[3]}/{n}.c3d")[p]; b=P[:,1].min(); im.append(rend(P-[0,b,0],N,C,F,float(sys.argv[2])))
    c=min(9,len(im)); r=(len(im)+c-1)//c; o=Image.new("RGB",(300*c,420*r))
    for i,x in enumerate(im): o.paste(Image.fromarray(x),(300*(i%c),420*(i//c)))
    o.save(sys.argv[1],quality=90)
