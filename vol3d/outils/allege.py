# Blender allège chaque corps (visage et mains gardés fins) : <nom>.npz -> <nom>_fin.npz et <nom>_gros.npz
import sys,os,numpy as np,bpy
A=sys.argv[sys.argv.index("--")+1]; noms=sys.argv[sys.argv.index("--")+2:]
for f in sorted(os.listdir(A)):
    if not f.endswith("_brut.npz") or (noms and f[:-9] not in noms): continue
    d=np.load(A+"/"+f); P,F,U,W,pr=[d[k] for k in("P","F","U","W","prot")]; i,k=np.unique(F,return_inverse=True); F=k.reshape(F.shape); P=P[i]; W=W[i]; pr=pr[i]; F=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]); U=np.concatenate([U[:,[0,1,2]],U[:,[0,2,3]]]); ok=(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2]); F,U=F[ok],U[ok]
    me=bpy.data.meshes.new("m"); me.from_pydata(P.tolist(),[],F.tolist()); l=me.uv_layers.new(name="u"); l.data.foreach_set("uv",U.reshape(-1,2).ravel()); ob=bpy.data.objects.new("m",me); bpy.context.scene.collection.objects.link(ob); ut=np.where(W.max(0)>.02)[0]
    for b in ut:
        g=ob.vertex_groups.new(name=str(b))
        for v in np.where(W[:,b]>.01)[0]: g.add([int(v)],float(W[v,b]),"REPLACE")
    g=ob.vertex_groups.new(name="prot")
    for v in range(len(P)): g.add([v],float(pr[v]),"REPLACE")
    for nom,but in(("fin",int(d["fin"])),("gros",int(d["gros"]))):
        if but<=0: continue
        m=ob.modifiers.new("d","DECIMATE"); m.ratio=min(1,but/len(F)); m.use_collapse_triangulate=True; m.vertex_group="prot"; m.vertex_group_factor=1.; e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=e.to_mesh(); q.calc_loop_triangles(); n=len(q.vertices); P2=np.zeros(n*3); q.vertices.foreach_get("co",P2); nt=len(q.loop_triangles); T=np.zeros(nt*3,int); q.loop_triangles.foreach_get("vertices",T); L=np.zeros(nt*3,int); q.loop_triangles.foreach_get("loops",L); uv=np.zeros(len(q.loops)*2); q.uv_layers[0].data.foreach_get("uv",uv); W2=np.zeros((n,W.shape[1]))
        for a,x in enumerate(q.vertices):
            for g in x.groups:
                if g.group<len(ut): W2[a,ut[g.group]]=g.weight
        W2/=np.maximum(W2.sum(1,keepdims=True),1e-9); np.savez(f"{A}/{f[:-9]}_{nom}.npz",P=P2.reshape(-1,3),F=T.reshape(-1,3),U=uv.reshape(-1,2)[L].reshape(-1,3,2),W=W2); print("ALLEGE",f[:-9],nom,len(F),"->",nt,flush=True); e.to_mesh_clear(); ob.modifiers.remove(m)
    bpy.data.objects.remove(ob)
