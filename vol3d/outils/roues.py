# Remplace les roues abîmées des véhicules par de vraies roues rondes : pneu, jante claire, moyeu. Garde l'original dans une copie .avant une seule fois.
import sys,os,json,struct,numpy as np; ICI=os.path.dirname(os.path.abspath(__file__)); R,SRC=sys.argv[1:3]; sys.argv=[sys.argv[0],R]; s_=open(ICI+"/objets.py").read(); exec(s_[:s_.index("def missile(")].replace("sys.argv=[sys.argv[0],sys.argv[1]] if len(sys.argv)>1 else [sys.argv[0],\"assets/3d\"]","sys.argv=[sys.argv[0],R]"))
def lis(f):
    b=open(f,"rb").read(); n=struct.unpack_from("<I",b,4)[0]; h=json.loads(b[8:8+n]); d=b[8+n:]; r={}
    for p in h["parties"]:
        q=np.frombuffer(d,[("p","<u2",3),("n","i1",3),("c","u1",4),("z","u1"),("u","<u2",2)],p["nv"],p["o"]); r[p["nom"]]=[q["p"]/65535*np.array(p["e"])+p["lo"],q["n"]/127.,q["c"]/255.,q["u"]/65535*np.array(p["ue"])+p["ulo"],np.frombuffer(d,"<u4" if p["large"] else "<u2",p["ni"],p["o"]+18*p["nv"]).reshape(-1,3).astype(int)]
    return r,h["meta"]
C=dict(taxi=(-1.33,1.33,.30,.80),b207=(-1.58,1.62,.35,.98),ber=(-1.42,1.42,.32,.84),suv=(-1.45,1.45,.36,.93),ford=(-1.55,1.62,.36,.94))
for f in sorted(os.listdir(SRC)):
    if not f.startswith("v_"): continue
    nom=f[:-4]; x0,x1,r,z=next(v for k,v in C.items() if k in nom); g,meta=lis(SRC+"/"+f); P,N,c,U,F=g["corps"]
    m=c[:,:3].max(1)<.24; tri=P[F]; cx=tri.mean(1); sombre=m[F].all(1); gris=(c[F][:,:,:3].std(2).max(1)<.04)
    pres=np.minimum(np.hypot(cx[:,0]-x0,cx[:,1]-r),np.hypot(cx[:,0]-x1,cx[:,1]-r))<r*2.0
    bas=(cx[:,1]<r*1.75); suvn="suvn" in nom
    ote=(sombre|gris)&pres&bas&((tri[:,:,1].max(1)<r*2.15)) if not suvn else pres&bas&(tri[:,:,1].min(1)<.22)
    ote|=(tri[:,:,1].min(1)<(.12 if "207" not in nom else .20))&(sombre|suvn)&(cx[:,1]<.4)
    F=F[~ote]; w=M()
    for x in(x0,x1):
        for s in(1,-1):
            tube_=[(0,.001),(0,r*.62),(.03,r*.95),(.06,r),(.17,r),(.20,r*.95),(.23,r*.62),(.23,.001)]; w.tour((x,r,s*z-(.115)),tube_,O,"mat",(.065,.065,.07),22,axe=(0,0,1))
            w.tour((x,r,s*(z+.117)),[(-.02,r*.66),(.0,r*.62),(.0,.001)] if s>0 else [(-.0,.001),(-.0,r*.62),(.02,r*.66)],O,"metal",(.74,.76,.79),18,axe=(0,0,1))
            w.tour((x,r,s*(z+.122)),[(-.01,r*.2),(.01,.001)] if s>0 else [(-.01,.001),(.01,r*.2)],O,"metal",(.35,.36,.38),10,axe=(0,0,1))
            for k in range(5): a=k/5*2*pi+.3; w.boite((x+np.cos(a)*r*.42,r+np.sin(a)*r*.42,s*(z+.121)),(r*.17,r*.17,.006),O,"mat",(.10,.10,.11))
        w.boite((x,r*1.12,0),(r*2.1,r*1.5,2*z-.30),O,"mat",(.05,.05,.055))
    p,n,cc,u,fi=w.fini(); cc=np.asarray(cc); g["corps"]=[np.concatenate([P,p]),np.concatenate([N,n]),np.concatenate([c,cc]),np.concatenate([U,u]),np.concatenate([F,np.asarray(fi).reshape(-1,3)+len(P)])]
    print(nom,int(ote.sum()),"triangles retirés",V.ecrit(nom,g,meta),"Ko")
