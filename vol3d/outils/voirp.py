# Planche de contrôle des personnes, avec leur image et la même lumière que le jeu : voirp.py sortie.jpg cap dossier zoom(corps|tete) nom:partie…
import sys,json,struct,numpy as np; from PIL import Image
def lis(f):
    b=open(f,"rb").read(); n=struct.unpack_from("<I",b,4)[0]; h=json.loads(b[8:8+n]); d=b[8+n:]; r={}
    for p in h["parties"]: q=np.frombuffer(d,[("p","<u2",3),("n","i1",3),("c","u1",4),("z","u1"),("u","<u2",2)],p["nv"],p["o"]); r[p["nom"]]=(q["p"]/65535*np.array(p["e"])+p["lo"],q["n"]/127,q["c"]/255,np.frombuffer(d,"<u4" if p["large"] else "<u2",p["ni"],p["o"]+18*p["nv"]).reshape(-1,3),q["u"]/65535*np.array(p["ue"])+p["ulo"])
    return r,h["meta"]
def rend(P,N,C,F,U,tex,cap,W,H,cx,cy,haut):
    c,s=np.cos(cap),np.sin(cap); R=np.array([[c,0,s],[0,1,0],[-s,0,c]]); t=.10; X=np.array([[1,0,0],[0,np.cos(t),-np.sin(t)],[0,np.sin(t),np.cos(t)]]); A=X@R; p=(P-[0,cy,0])@A.T; n=N@A.T; k=H/haut; x=W/2+(p[:,0]-cx)*k; y=H/2-p[:,1]*k; I=np.full((H,W,3),(.70,.80,.90)); Z=np.full((H,W),-1e9); L=np.array([.45,.62,.64]); L/=np.linalg.norm(L); h,w=tex.shape[:2]
    for a,b,d in F:
        x0,x1=int(max(0,min(x[a],x[b],x[d]))),int(min(W-1,max(x[a],x[b],x[d])))+1; y0,y1=int(max(0,min(y[a],y[b],y[d]))),int(min(H-1,max(y[a],y[b],y[d])))+1
        if x0>=x1 or y0>=y1: continue
        D=(y[b]-y[d])*(x[a]-x[d])+(x[d]-x[b])*(y[a]-y[d])
        if abs(D)<1e-9: continue
        gx,gy=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); u=((y[b]-y[d])*(gx-x[d])+(x[d]-x[b])*(gy-y[d]))/D; v=((y[d]-y[a])*(gx-x[d])+(x[a]-x[d])*(gy-y[d]))/D; q=1-u-v; z=u*p[a,2]+v*p[b,2]+q*p[d,2]; m=(u>=0)&(v>=0)&(q>=0)&(z>Z[y0:y1,x0:x1])
        if not m.any(): continue
        Z[y0:y1,x0:x1][m]=z[m]; B=np.stack([u[m],v[m],q[m]],1); nn=B@n[[a,b,d]]; nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9); nn*=np.where(nn[:,2:]<0,-1,1); uv=B@U[[a,b,d]]; t_=tex[np.clip((uv[:,1]*h).astype(int),0,h-1),np.clip((uv[:,0]*w).astype(int),0,w-1)]*(B@C[[a,b,d]][:,:3]); c_=t_*t_*(.35+.65*t_); l=nn@L; e=np.clip(l,0,1)*.88+np.clip(l*.5+.5,0,1)*.12; am=.36+.30*(nn[:,1:2]*.5+.5); col=c_*(e[:,None]*np.array([1.05,1.0,.92])+am*np.array([.95,1.0,1.1])); I[y0:y1,x0:x1][m]=np.clip(col,0,1)**.4545
    return (np.clip(I,0,1)*255).astype(np.uint8)
if __name__=="__main__":
    im=[]; tete=sys.argv[4]=="tete"
    for a in sys.argv[5:]:
        n,q=a.split(":"); r,meta=lis(f"{sys.argv[3]}/{n}.c3d"); P,N,C,F,U=r[q]; tex=np.asarray(Image.open(f"{sys.argv[3]}/{meta['images'][q]}"))/255.; top=P[:,1].max(); cap=float(sys.argv[2]); 
        if tete: h=P[P[:,1]>top-.24]; cx=(h@np.array([np.cos(cap),0,np.sin(cap)])).mean(); im.append(rend(P,N,C,F,U,tex,cap,300,360,cx,top-.17,.44))
        else: im.append(rend(P,N,C,F,U,tex,cap,300,460,0,(top+P[:,1].min())/2,2.05 if top-P[:,1].min()>1.45 else 1.7))
    c=min(6,len(im)); r=(len(im)+c-1)//c; h,w=im[0].shape[:2]; o=Image.new("RGB",(w*c,h*r))
    for i,x in enumerate(im): o.paste(Image.fromarray(x),(w*(i%c),h*(i//c)))
    o.save(sys.argv[1],quality=92)
