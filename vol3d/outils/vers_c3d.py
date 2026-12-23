# Passe les modèles .glb au format du jeu (.c3d) : une partie par texture, les sommets colorés avec leur matière.
import sys,json,struct,os,io; import numpy as np
try: from PIL import Image
except ImportError: Image=None
SOR=sys.argv[1]; CODE=dict(mat=0.,verni=.25,metal=.5,verre=.75,emis=1.); TY={5120:"i1",5121:"u1",5122:"<i2",5123:"<u2",5125:"<u4",5126:"<f4"}; NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
def lis(f):
    b=open(f,"rb").read(); n=struct.unpack_from("<I",b,12)[0]; j=json.loads(b[20:20+n]); d=b[28+n:]
    def acc(i):
        a=j["accessors"][i]; v=j["bufferViews"][a["bufferView"]]; t=np.dtype(TY[a["componentType"]]); c=NC[a["type"]]; o=v.get("byteOffset",0)+a.get("byteOffset",0); st=v.get("byteStride",0)
        if st and st!=t.itemsize*c: x=np.stack([np.frombuffer(d,t,c,o+st*k) for k in range(a["count"])])
        else: x=np.frombuffer(d,t,c*a["count"],o).reshape(-1,c)
        return x.astype(np.float32)/np.iinfo(t).max if a.get("normalized") else x
    return j,d,acc
def ecrit(nom,parts,meta={}):
    h=dict(parties=[],meta=meta); b=b""
    for k,(p,n,c,u,f) in parts.items():
        f=f.astype(int).ravel(); lo,hi=p.min(0),p.max(0); e=np.maximum(hi-lo,1e-6); ulo,uhi=u.min(0),u.max(0); ue=np.maximum(uhi-ulo,1e-6); q=np.zeros(len(p),dtype=[("p","<u2",3),("n","i1",3),("c","u1",4),("z","u1"),("u","<u2",2)]); q["p"]=np.round((p-lo)/e*65535); q["n"]=np.round(n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)*127); q["c"]=np.round(np.clip(c,0,1)*255); q["u"]=np.round((u-ulo)/ue*65535); L=len(p)>65535
        h["parties"].append(dict(nom=k,nv=len(p),ni=f.size,o=len(b),lo=[float(x) for x in lo],e=[float(x) for x in e],ulo=[float(x) for x in ulo],ue=[float(x) for x in ue],large=L)); b+=q.tobytes()+f.astype("<u4" if L else "<u2").tobytes(); b+=b"\0"*(-len(b)%4)
    j=json.dumps(h,separators=(",",":")).encode(); j+=b" "*(-len(j)%4); open(f"{SOR}/{nom}.c3d","wb").write(b"C3D1"+struct.pack("<I",len(j))+j+b); return (len(j)+len(b))//1024
if __name__=="__main__":
    for f in sys.argv[2:]:
        nom=os.path.basename(f)[:-4]; j,d,acc=lis(f); g={}; meta=dict(images={})
        for m in j["meshes"]:
            for p in m["primitives"]:
                a=p["attributes"]; mt=j["materials"][p["material"]] if "material" in p else {}; mn=mt.get("name","mat"); P=acc(a["POSITION"]).astype(float); N=acc(a["NORMAL"]).astype(float); C=acc(a["COLOR_0"]).astype(float) if "COLOR_0" in a else np.ones((len(P),4)); U=acc(a["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in a else np.zeros((len(P),2)); I=acc(p["indices"]).ravel(); tex=mt.get("pbrMetallicRoughness",{}).get("baseColorTexture")
                C=np.concatenate([np.clip(C[:,:3],0,1)**(1/2.2),np.full((len(P),1),CODE.get(mn,.25 if tex and not mn.endswith("k9") else 0.))],1); k="corps"
                if mn=="fenetres": k="fenetres"
                elif mn.endswith("k9"): k="feuille"
                elif tex:
                    k=mn; im=j["images"][j["textures"][tex["index"]]["source"]]; v=j["bufferViews"][im["bufferView"]]; i=Image.open(io.BytesIO(d[v.get("byteOffset",0):v.get("byteOffset",0)+v["byteLength"]])).convert("RGB"); 
                    if max(i.size)>1024: i.thumbnail((1024,1024),Image.LANCZOS)
                    i.save(f"{SOR}/{mn}.jpg",quality=88); meta["images"][k]=mn+".jpg"
                g.setdefault(k,[]).append((P,N,C,U,I))
        parts={}
        for k,l in g.items():
            o=0; F=[]
            for x in l: F.append(x[4].astype(int)+o); o+=len(x[0])
            parts[k]=[np.concatenate([x[i] for x in l]) for i in range(4)]+[np.concatenate(F)]
        print(nom,{k:len(v[4])//3 for k,v in parts.items()},ecrit(nom,parts,meta),"Ko",list(meta["images"].values()))
