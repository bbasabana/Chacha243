# Les objets du ciel et du sol qui manquaient : missile, médaille, étoile, arche, drone, oiseau, ballon, caisse, cadeau, camions. Nez vers -x.
import sys,os,numpy as np; ICI=os.path.dirname(os.path.abspath(__file__)); src=open(ICI+"/avions.py").read(); sys.argv=[sys.argv[0],sys.argv[1]] if len(sys.argv)>1 else [sys.argv[0],"assets/3d"]
exec(src[:src.index("def ecrit(")]); sys.path.insert(0,ICI); import vers_c3d as V; V.SOR=sys.argv[1]
O=(0.,0.)
def sort(nom,meta={},**parts):
    r={}
    for k,m in parts.items(): p,n,c,u,f=m.fini(); r[k]=(p,n,c,u,f)
    print(nom,V.ecrit(nom,r,meta),"Ko")
def tube(m,a,b,r,mat,c,n=10,r2=None):
    a=np.array(a,float); b=np.array(b,float); d=b-a; L=np.linalg.norm(d); r2=r if r2 is None else r2; m.tour(a,[(0,0),(0.0001*L,r),(L*.9999,r2),(L,0)],O,mat,c,n,axe=d/L)
def capsule(m,o,ax,L,r,mat,c,n=16,k=6,ap=1.):
    t=np.linspace(0,pi/2,k); pr=[(-L/2-r*ap*np.cos(x),r*np.sin(x)) for x in t]+[(L/2+r*ap*np.cos(x),r*np.sin(x)) for x in t[::-1]]; m.tour(o,pr,O,mat,c,n,axe=ax)
def sphere(m,o,r,mat,c,n=20,k=11,e=(1,1,1)):
    t=np.linspace(0.001,pi-.001,k); th=np.linspace(0,2*pi,n+1); N=np.stack([np.outer(np.sin(t),np.cos(th)),np.repeat(np.cos(t)[:,None],n+1,1),np.outer(np.sin(t),np.sin(th))],-1); m.grille(np.array(o)+N*r*np.array(e),O,mat,c,ferme=True,N=N/np.array(e))
def plaque(m,pts,ep,mat,c): # une ailette : polygone à 4 points et une épaisseur selon sa normale
    p=np.array(pts,float); n=np.cross(p[1]-p[0],p[2]-p[0]); n/=np.linalg.norm(n)
    for s in (1,-1): q=p+n*ep/2*s; m.grille([[q[0],q[3]],[q[1],q[2]]],O,mat,c,N=np.tile(n*s,(2,2,1)))
    for i in range(4): a,b=p[i],p[(i+1)%4]; e=np.cross(b-a,n); e/=max(np.linalg.norm(e),1e-9); m.grille([[a+n*ep/2,a-n*ep/2],[b+n*ep/2,b-n*ep/2]],O,mat,c,N=np.tile(e,(2,2,1)))
def missile():
    m=M(); g=(.80,.82,.85); s=(.42,.45,.5); m.tour((0,0,0),[(-.56,.004),(-.54,.018),(-.50,.034),(-.45,.050),(-.40,.060),(-.36,.065)],O,"verni",(.80,.05,.09),24); m.tour((0,0,0),[(-.36,.065),(.40,.065),(.46,.058)],O,"verni",g,24)
    for x,l,c in((-.355,.02,(.2,.22,.26)),(-.20,.016,(.35,.38,.42)),(-.10,.10,(.92,.74,.12)),(.12,.016,(.35,.38,.42)),(.30,.012,(.35,.38,.42))): m.tour((0,0,0),[(x,.0662),(x+l,.0662)],O,"verni",c,24)
    m.tour((0,0,0),[(.44,.0),(.44,.050),(.52,.062)],O,"metal",(.2,.2,.22),20)
    for k in range(4):
        a=pi/4+k*pi/2; d=np.array([0,np.cos(a),np.sin(a)]); X=np.array([1.,0,0])
        plaque(m,[X*.24+d*.05,X*.40+d*.20,X*.47+d*.20,X*.46+d*.05],.009,"verni",s); plaque(m,[X*-.24+d*.05,X*-.15+d*.135,X*-.11+d*.135,X*-.10+d*.05],.008,"verni",s)
    sort("missile",corps=m)
def piece():
    m=M(); o=(1.,.74,.16); t=[(-.14,0.001),(-.14,.76),(-.10,.80),(-.10,.84),(-.16,.88),(-.165,.94),(-.13,.985),(-.06,1.0),(.06,1.0),(.13,.985),(.165,.94),(.16,.88),(.10,.84),(.10,.80),(.14,.76),(.14,0.001)]; m.tour((0,0,0),t,O,"metal",o,56,axe=(0,0,1))
    n=48
    for i in range(n): a=i/n*2*pi; m.boite((.90*np.cos(a),.90*np.sin(a),.165),(.035,.035,.03),O,"metal",(1.,.85,.35))
    sort("piece",corps=m)
def etoile():
    m=M(); q=[]
    for i in range(10): a=pi/2+i*pi/5; r=1. if i%2==0 else .45; q.append((r*np.cos(a),r*np.sin(a)))
    for s in (1,-1):
        C=np.array([0,0,.34*s])
        for i in range(10):
            a=np.array([*q[i],.10*s]); b=np.array([*q[(i+1)%10],.10*s]); n=np.cross(b-a,C-a); n*=np.sign(n[2]*s); m.grille([[a,C],[b,C]],O,"metal",(1.,.80,.10),N=np.tile(n,(2,2,1)))
    for i in range(10): a,b=q[i],q[(i+1)%10]; n=np.array([b[1]-a[1],a[0]-b[0],0]); m.grille([[(*a,.10),(*a,-.10)],[(*b,.10),(*b,-.10)]],O,"metal",(.95,.62,.05),N=np.tile(n,(2,2,1)))
    sort("etoile",corps=m)
def anneau(): # une arche dans le plan (z,y), rayon 1 : deux moitiés pour passer dedans
    m=M(); b=M()
    for a0,a1 in((0,2*pi),):
        t=np.linspace(a0,a1,73); p=np.linspace(0,2*pi,17); R,r=1.,.085; N=np.stack([np.outer(np.ones(73),np.sin(p)),np.outer(np.sin(t),np.cos(p)),np.outer(np.cos(t),np.cos(p))],-1); P=np.stack([np.outer(np.ones(73),r*np.sin(p)),np.outer(np.sin(t),R+r*np.cos(p)),np.outer(np.cos(t),R+r*np.cos(p))],-1); m.grille(P,O,"verni",1.,ferme=True,N=N)
        r=.022
        for x in(-.082,.082): P=np.stack([x+np.outer(np.ones(73),r*np.sin(p)),np.outer(np.sin(t),R-.03+r*np.cos(p)),np.outer(np.cos(t),R-.03+r*np.cos(p))],-1); b.grille(P,O,"metal",1.,ferme=True,N=N)
    for i in range(20): a=i/20*2*pi; sphere(b,(0,np.sin(a)*1.085,np.cos(a)*1.085),.022,"emis",(1.,.95,.7),8,5)
    sort("anneau",corps=m,bord=b)
def drone():
    m=M(); g=(.16,.18,.21); capsule(m,(0,0,0),(1,0,0),.42,.17,"verni",(.30,.33,.38),20,6,.9); m.boite((0,.13,0),(.40,.05,.20),O,"verni",(.46,.50,.56)); m.boite((-.02,-.17,0),(.34,.06,.22),O,"mat",(.08,.08,.09))
    for sx in(-1,1):
        for sz in(-1,1): tube(m,(sx*.16,.02,sz*.08),(sx*.62,.10,sz*.62),.035,"verni",g,8,.026); tube(m,(sx*.62,.02,sz*.62),(sx*.62,.20,sz*.62),.062,"metal",(.35,.37,.4),12); sphere(m,(sx*.66,.03,sz*.62),.028,"emis",(1.,.12,.1) if sx<0 else (.1,1.,.35),8,5)
        tube(m,(-.18*0-.02+sx*.17,-.16,-.22),(sx*.26,-.36,-.26),.017,"mat",g,6); tube(m,(sx*.17,-.16,.22),(sx*.26,-.36,.26),.017,"mat",g,6)
    for z in(-.26,.26): tube(m,(-.36,-.36,z),(.36,-.36,z),.02,"mat",g,6)
    sphere(m,(-.24,-.21,0),.10,"verni",(.07,.08,.09),16,9); m.tour((-.36,-.21,0),[(-.01,.0),(-.01,.05),(.04,.058)],O,"verre",(.12,.28,.6),14)
    h=M()
    for s in(1,-1): h.grille([[(0,.0,-.03),(0,.0,.03)],[(s*.18,.012,-.045),(s*.18,-.004,.045)],[(s*.44,.006,-.018),(s*.44,.0,.022)]],O,"mat",(.12,.12,.13))
    sort("drone",dict(helices=[[sx*.62,.21,sz*.62] for sx in(-1,1) for sz in(-1,1)]),corps=m,helice=h)
def oiseau(): # un milan : corps, et une aile à battre
    m=M(); b=(.25,.18,.12); capsule(m,(0,0,0),(1,0,0),.42,.12,"mat",b,14,6,1.4); sphere(m,(-.42,.05,0),.095,"mat",(.33,.25,.18),14,9); tube(m,(-.50,.05,0),(-.60,.015,0),.032,"verni",(.95,.72,.15),8,.004)
    plaque(m,[(.30,.02,-.05),(.72,.03,-.17),(.72,.03,.17),(.30,.02,.05)],.02,"mat",(.20,.14,.10)); a=M()
    z=np.array([.08,.35,.65,.95,1.25]); c0=np.array([-.16,-.24,-.20,-.06,.12]); c1=np.array([.18,.24,.26,.28,.26]); y=np.array([.02,.07,.09,.07,.02])
    for s in(1,-1): P=np.stack([np.stack([c0,y+.012*s,z],-1),np.stack([(c0*2+c1)/3,y+.03+.012*s,z],-1),np.stack([c1,y+.012*s,z],-1)]); a.grille(P,O,"mat",np.array([.28,.20,.13]),N=np.tile([0,s,0],(3,5,1)))
    for i in range(5): zz=.95+i*.075; plaque(a,[(-.04+i*.05,.07-.011*i,zz),(.02+i*.06,.05-.012*i,zz+.32),(.07+i*.06,.05-.012*i,zz+.32),(.06+i*.05,.07-.011*i,zz)],.012,"mat",(.12,.09,.07))
    sort("oiseau",corps=m,aile=a)
def ballon():
    m=M(); n,k=48,25; t=np.linspace(0.001,pi-.001,k); th=np.linspace(0,2*pi,n+1); N=np.stack([np.outer(np.sin(t),np.cos(th)),np.repeat(np.cos(t)[:,None],n+1,1),np.outer(np.sin(t),np.sin(th))],-1); f=(1+5**.5)/2; I=np.array([(0,a,b*f) for a in(1,-1) for b in(1,-1)]+[(a,b*f,0) for a in(1,-1) for b in(1,-1)]+[(b*f,0,a) for a in(1,-1) for b in(1,-1)],float); I/=np.linalg.norm(I,axis=1,keepdims=True); d=(N[...,None,:]*I).sum(-1).max(-1); C=np.where((d>.935)[...,None],.05,np.where((d>.915)[...,None],.45,.95))*np.ones(3); m.k=0; a,b=N.shape[:2]; m.grille(N,O,"verni",1.,ferme=True,N=N); m.c[-1][:,:3]=C.reshape(-1,3); sort("ballon",corps=m)
def caisse(): # la caisse à outils
    m=M(); r=(.80,.08,.08); m.boite((0,-.18,0),(1.7,.80,.80),O,"verni",r); m.boite((0,.28,0),(1.78,.16,.88),O,"verni",(.92,.14,.12)); m.boite((0,.16,0),(1.74,.05,.84),O,"metal",(.75,.77,.8))
    for x in(-.55,.55): m.boite((x,.16,.44),(.18,.24,.06),O,"metal",(.85,.86,.9)); tube(m,(x*.75,.34,0),(x*.75,.62,0),.06,"metal",(.3,.3,.33))
    tube(m,(-.46,.62,0),(.46,.62,0),.085,"mat",(.08,.08,.09),14); m.boite((0,-.20,.405),(.62,.18,.02),O,"mat",1.); m.boite((0,-.20,.405),(.18,.62,.022),O,"mat",1.); sort("caisse",corps=m)
def cadeau():
    m=M(); m.boite((0,-.12,0),(1.5,1.2,1.5),O,"verni",1.); m.boite((0,.52,0),(1.62,.26,1.62),O,"verni",1.); r=M(); j=(1.,.80,.12); r.boite((0,-.12,0),(.30,1.22,1.53),O,"verni",j); r.boite((0,-.12,0),(1.53,1.22,.30),O,"verni",j); r.boite((0,.52,0),(.32,.28,1.65),O,"verni",j); r.boite((0,.52,0),(1.65,.28,.32),O,"verni",j)
    for s in(1,-1):
        t=np.linspace(0,2*pi,17); P=np.stack([s*(.32-.32*np.cos(t)),.66+.17*np.sin(t)+.06,np.zeros(17)],-1); Q=np.stack([P+[0,0,-.13],P+[0,0,.13]],1); r.grille(Q,O,"verni",j)
    sphere(r,(0,.74,0),.13,"verni",j,12,7); sort("cadeau",corps=m,ruban=r)
def roue(m,x,z,r,l=.26): m.tour((x,r,z-l/2),[(0,.001),(0,r*.62),(.02,r*.94),(.05,r),(l-.05,r),(l-.02,r*.94),(l,r*.62),(l,.001)],O,"mat",(.06,.06,.065),20,axe=(0,0,1)); [m.tour((x,r,z+s*l/2),[(-.012,r*.55),(.012,r*.5),(.012,.001)] if s>0 else [(-.012,.001),(-.012,r*.5),(.012,r*.55)],O,"metal",(.75,.77,.8),16,axe=(0,0,1)) for s in(1,-1)]
def citerne(): # le camion de kérosène, en mètres, cabine vers -x
    m=M(); r=(.78,.06,.09); b=(.93,.94,.95); m.boite((.9,.78,0),(7.6,.22,1.1),O,"mat",(.12,.13,.15))
    capsule(m,(1.55,1.92,0),(1,0,0),4.9,1.02,"verni",b,28,7,.35); [m.tour((x,1.92,0),[(-.04,1.03),(.04,1.03)],O,"metal",(.7,.72,.75),28) for x in(-.6,1.5,3.6)]; m.tour((-.35,1.92,0),[(0,1.026),(.52,1.026)],O,"verni",r,28); m.boite((1.55,2.98,0),(4.2,.05,.62),O,"metal",(.55,.57,.6)); [m.tour((x,2.95,0),[(0,.24),(.12,.24),(.13,.001)],O,"metal",(.6,.62,.65),14,axe=(0,1,0)) for x in(.4,1.6,2.8)]
    m.boite((-2.55,1.55,0),(1.75,1.55,2.25),O,"verni",r); m.boite((-2.45,2.55,0),(1.5,.5,2.15),O,"verni",r); m.boite((-3.33,2.02,0),(.22,.82,1.98),O,"verre",(.08,.13,.18)); [m.boite((-2.72,2.05,s*1.13),(.85,.68,.03),O,"verre",(.08,.13,.18)) for s in(1,-1)]
    m.boite((-3.5,.82,0),(.28,.36,2.3),O,"mat",(.2,.21,.24)); [sphere(m,(-3.46,1.18,s*.86),.17,"emis",(1.,.95,.8),12,7,(.4,1,1)) for s in(1,-1)]; m.boite((-2.4,2.92,0),(.36,.2,.9),O,"emis",(1.,.55,.05))
    for s in(1,-1): tube(m,(-1.5,1.02,s*1.13),(3.9,1.02,s*1.13),.035,'metal',(.75,.77,.8),6); [m.boite((x,.98,s*1.02),(1.35,.10,.40),O,'mat',(.10,.10,.11)) for x in(-2.6,2.6,3.75)]; [m.boite((x,1.92+dy,s*(1.03-.06*abs(dy)*2)),(l,.05,.02),O,'verni',r) for x,dy,l in((1.55,.0,2.6),)]
    m.boite((-3.50,1.45,0),(.05,.34,1.5),O,'mat',(.08,.08,.09)); [m.boite((-3.53,1.35+.09*q,0),(.04,.03,1.45),O,'metal',(.72,.74,.78)) for q in range(3)]; [tube(m,(-3.1,2.0,s*1.15),(-3.25,2.35,s*1.32),.02,'metal',(.2,.2,.22),5) for s in(1,-1)]; [m.boite((-3.27,2.30,s*1.36),(.07,.42,.20),O,'mat',(.09,.09,.10)) for s in(1,-1)]; [m.boite((5.35 if False else 4.72,1.0,s*.8),(.06,.16,.30),O,'emis',(1.,.12,.08)) for s in(1,-1)]
    m.boite((.0,1.0,1.02),(1.2,.7,.2),O,"verni",r); tube(m,(.0,1.0,1.14),(.0,1.0,1.3),.26,"mat",(.08,.08,.09),16); sort("citerne",dict(roues=[[x,.52,s*.96] for x in(-2.6,2.6,3.75) for s in(1,-1)]),corps=m)
def pompier():
    m=M(); r=(.82,.05,.06); m.boite((.7,.8,0),(8.,.24,1.2),O,"mat",(.12,.13,.15)); m.boite((1.5,1.95,0),(5.2,1.9,2.4),O,"verni",r); m.boite((1.5,1.55,0),(5.24,.16,2.44),O,"emis",(.95,.95,.9)); m.boite((-2.5,1.75,0),(2.4,1.9,2.4),O,"verni",r); m.boite((-3.64,2.15,0),(.2,.9,2.1),O,"verre",(.08,.13,.18)); [m.boite((-2.6,2.2,s*1.21),(1.2,.7,.03),O,"verre",(.08,.13,.18)) for s in(1,-1)]; m.boite((-2.4,2.8,0),(.4,.24,1.5),O,"emis",(.1,.3,1.))
    [tube(m,(-.8,3.1,s*.35),(4.2,3.1,s*.35),.05,"metal",.8) for s in(1,-1)]; [tube(m,(x,3.1,-.35),(x,3.1,.35),.035,"metal",.8) for x in np.arange(-.6,4.2,.42)]; tube(m,(-1.2,3.0,0),(-2.5,3.5,0),.13,"metal",(.6,.62,.65),14)
    sort("pompier",dict(roues=[[x,.6,s*1.0] for x in(-2.5,2.2,3.5) for s in(1,-1)]),corps=m)
for f in(missile,piece,etoile,anneau,drone,oiseau,ballon,caisse,cadeau,citerne,pompier): f()
# le grain des sols et des feuillages, qui se répète sans couture
from scipy.ndimage import gaussian_filter as G; from PIL import Image; r=np.random.default_rng(5); n=512
def b(s): x=G(r.normal(size=(n,n)),s,mode="wrap"); x-=x.mean(); return np.clip(x/x.std()*.20+.5,0,1)
def bosses(nb,R): # des couronnes d'arbres vues de haut
    h=np.zeros((n,n)); y,x=np.mgrid[:n,:n]
    for _ in range(nb): cx,cy=r.uniform(0,n,2); q=R*r.uniform(.6,1.3); dx=(x-cx+n/2)%n-n/2; dy=(y-cy+n/2)%n-n/2; h=np.maximum(h,np.sqrt(np.maximum(0,1-(dx*dx+dy*dy)/q**2))*r.uniform(.6,1))
    return h
h=bosses(900,20); L=np.clip((np.roll(h,2,0)-np.roll(h,-2,0))*.9+(np.roll(h,2,1)-np.roll(h,-2,1))*.5+h*.75,0,1)
Image.fromarray((np.stack([b(1.2)*.5+b(4)*.5,b(24),L,b(9)*.6+b(2.5)*.4],-1)*255).astype(np.uint8),"RGBA").save(sys.argv[1]+"/grain.png")
