# Dans Blender : allège chaque modèle, cuit l'ombre de contact dans les sommets et l'exporte en .glb
# blender -b --factory-startup -P vers_glb.py -- <npz> <sortie> nom:triangles[:ombre] ...
import bpy,sys,json,os,re; import numpy as np
a=sys.argv[sys.argv.index("--")+1:]; ENT,SOR=a[:2]
def img(f):
    i=bpy.data.images.load(os.path.join(ENT,f)); 
    if max(i.size)>2048: r=2048/max(i.size); i.scale(int(i.size[0]*r),int(i.size[1]*r))
    i.pack(); return i
def classe(d):
    c=d["c"]
    if d["tex"]: return "tex"
    if d["kind"]==2: return "fenetres"
    if max(d["emis"])>.5: return "emis"
    if max(c)<.05 and d["rough"]<.12: return "verre"
    if d["metal"]>.5: return "metal"
    if d["coat"]>.3 or d["kind"]==11: return "verni"
    return "mat"
RU=dict(fenetres=.45,emis=.5,verre=.06,metal=.32,verni=.26,mat=.86)
def matiere(n,d):
    k=classe(d); nom_=n if k=="tex" else k
    if nom_ in bpy.data.materials: return bpy.data.materials[nom_]
    m=bpy.data.materials.new(nom_); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(1,1,1,1); b.inputs["Roughness"].default_value=RU.get(k,min(.9,d["rough"])); b.inputs["Metallic"].default_value=.7 if k=="metal" else 0
    if k=="emis": b.inputs["Emission Color"].default_value=(1,1,1,1)
    if k=="tex":
        t=m.node_tree.nodes.new("ShaderNodeTexImage"); t.image=img(d["tex"]); m.node_tree.links.new(t.outputs["Color"],b.inputs["Base Color"])
        if d["kind"]==1 or min(d["c"])<.999:
            i=t.image; p=np.array(i.pixels[:]).reshape(-1,4); al=p[:,3:]; base=np.array([.86,.87,.88])
            if d["kind"]==1: p[:,:3]=p[:,:3]*al+base*(1-al)
            p[:,3]=1; i.pixels=p.ravel(); i.update(); i.pack()
    return m
def teinte(d):
    k=classe(d); c=np.array(d["c"],float)
    if k=="tex": return np.ones(3)
    if k=="emis": e=np.array(d["emis"]); return np.clip(e/max(e),.03,1)
    if NOM=="helico" and min(c)>.9: return np.array([.115,.125,.062])
    if NOM=="echangeur" and max(c)<.45: return np.clip(c*np.array([1.45,1.62,1.85])+.05,0,1)
    if k=="fenetres": return np.clip(c*1.9,.42,1)
    return np.clip(c,0,1)
for q in a[2:]:
    nom,bud,*r=q.split(":"); NOM=nom; bud=int(bud); bpy.ops.wm.read_factory_settings(use_empty=True); z=np.load(f"{ENT}/{nom}.npz",allow_pickle=False); info=json.loads(str(z["info"])); obs=[]; tot=sum(len(z[f"f{j}"]) for j in range(len(info)))
    for j,d in enumerate(info):
        p,f,n,u=z[f"p{j}"],z[f"f{j}"],z[f"n{j}"],z[f"u{j}"]; me=bpy.data.meshes.new(f"{nom}{j}"); me.from_pydata(np.stack([p[:,0],-p[:,2],p[:,1]],1).tolist(),[],f.tolist()); u=u/np.array([2*d['p'][0],2*d['p'][1]]) if d['kind']==2 else u; uv=me.uv_layers.new(name="UV"); li=np.empty(len(me.loops),np.int32); me.loops.foreach_get("vertex_index",li); w=u[li].copy(); w[:,1]=1-w[:,1]; uv.data.foreach_set("uv",w.ravel().astype(np.float32))
        me.materials.append(matiere(f"{nom}_{j}_k{d['kind']}",d)); o=bpy.data.objects.new(me.name,me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
        k=len(f); fin=max(12,int(bud*(k/tot)**.75/sum((len(z[f"f{i}"])/tot)**.75 for i in range(len(info)))))
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.object.mode_set(mode="OBJECT")
        if tot>bud and k>fin:
            md=o.modifiers.new("D","DECIMATE"); md.ratio=fin/k; bpy.ops.object.modifier_apply(modifier="D")
        for pl in o.data.polygons: pl.use_smooth=True
        bpy.ops.object.shade_auto_smooth(angle=np.radians(38)) if hasattr(bpy.ops.object,"shade_auto_smooth") else None
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
        ca=o.data.color_attributes.new('Teinte','FLOAT_COLOR','CORNER'); ca.data.foreach_set('color',np.tile(np.append(teinte(d),1),len(o.data.loops)).astype(np.float32)); o.select_set(False); obs.append(o)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); o=bpy.context.object; o.name=nom; n=sum(len(p.vertices)-2 for p in o.data.polygons)
    t=o.data.color_attributes["Teinte"]; T_=np.empty(len(t.data)*4,np.float32); t.data.foreach_get("color",T_)
    if r: # ombre de contact dans les sommets
        c=o.data.color_attributes.new("Ombre","FLOAT_COLOR","CORNER"); o.data.color_attributes.active_color=c; o.data.color_attributes.render_color_index=o.data.color_attributes.find("Ombre"); sn=bpy.context.scene; sn.render.engine="CYCLES"; sn.cycles.samples=32; sn.world=bpy.data.worlds.new("W"); sn.world.light_settings.distance=float(r[0]); sn.render.bake.target="VERTEX_COLORS"; bpy.ops.object.bake(type="AO")
        v=np.empty(len(c.data)*4,np.float32); c.data.foreach_get("color",v); v=v.reshape(-1,4)[:,:1]; T_=T_.reshape(-1,4); T_[:,:3]*=.42+.58*np.clip(v,0,1)**.9; T_=T_.ravel(); o.data.color_attributes.remove(o.data.color_attributes["Ombre"]); t=o.data.color_attributes["Teinte"]
    t.data.foreach_set("color",T_); o.data.color_attributes.active_color=t; o.data.color_attributes.render_color_index=0
    bpy.ops.export_scene.gltf(filepath=f"{SOR}/{nom}.glb",export_format="GLB",use_selection=True,export_yup=True,export_image_format="AUTO",export_materials="EXPORT",export_vertex_color="ACTIVE",export_all_vertex_colors=False)
    print("GLB",nom,n,"triangles",os.path.getsize(f"{SOR}/{nom}.glb")//1024,"Ko",flush=True)
