# Kinshasa vue d'avion et de la rue : stade des Martyrs, aréna en chantier, N'djili, quartiers, boulevard, saut-de-mouton, wewa, valises.
import sys,os,numpy as np; ICI=os.path.dirname(os.path.abspath(__file__)); s_=open(ICI+"/objets.py").read(); exec(s_[:s_.index("def missile(")])
rg=np.random.default_rng(243); BE=(.78,.76,.71); GR=(.60,.61,.62)
def quad(m,a,b,c,d,mat,co): P=np.array([[a,d],[b,c]],float); n=np.cross(P[1,0]-P[0,0],P[0,1]-P[0,0]); n=-n/max(np.linalg.norm(n),1e-9); n=-n if n[1]<-.05 else n; m.grille(P,O,mat,co,N=np.tile(n,(2,2,1)))
def sol(m,x0,x1,z0,z1,y,co,mat="mat"): m.grille(np.array([[[x0,y,z0],[x0,y,z1]],[[x1,y,z0],[x1,y,z1]]],float),O,mat,co,N=np.tile([0,1.,0],(2,2,1)))
def anneau_(m,a0,b0,y0,a1,b1,y1,mat,co,n=72,t0=0,t1=2*pi,vers=1):  # une bande d'ellipse entre deux bords
    t=np.linspace(t0,t1,n+1); p=lambda a,b,y: np.stack([a*np.cos(t),np.full(n+1,y),b*np.sin(t)],1); P=np.stack([p(a0,b0,y0),p(a1,b1,y1)],1); d0=np.gradient(P[:,0],axis=0); N=np.cross(P[:,1]-P[:,0],d0); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); N*=vers*np.sign((N*(np.stack([np.cos(t),0*t+.6,np.sin(t)],1))).sum(1).mean() or 1); m.grille(P,O,mat,co,N=np.stack([N,N],1))
def disque(m,a,b,y,co,n=48,mat="mat"): t=np.linspace(0,2*pi,n+1); P=np.stack([np.zeros((n+1,3))+[0,y,0],np.stack([a*np.cos(t),np.full(n+1,y),b*np.sin(t)],1)],1); m.grille(P,O,mat,co,N=np.tile([0,1.,0],(n+1,2,1)))
def drapeau_(m,x,y,z,h=9): tube(m,(x,y,z),(x,y+h,z),.18,"metal",(.8,.8,.8),6); quad(m,(x,y+h,z),(x+5,y+h-.4,z),(x+5,y+h-3.6,z),(x,y+h-3.3,z),"mat",(.0,.45,.85)); quad(m,(x,y+h-3.0,z+.05),(x+4.6,y+h-.4,z+.05),(x+5,y+h-1.2,z+.05),(x+.6,y+h-3.3,z+.05),"mat",(.85,.1,.15))
def stade():
    m=M(); disque(m,150,118,.05,(.66,.62,.54)); disque(m,92,60,.3,(.72,.30,.22)); disque(m,78,46,.4,(.24,.52,.22))
    for i in range(6): sol(m,-52+i*17.4,-52+i*17.4+8.7,-32,32,.55,(.30,.60,.27))
    for x0,x1,z0,z1 in((-52,52,-32.3,-31.7),(-52,52,31.7,32.3),(-52.3,-51.7,-32,32),(51.7,52.3,-32,32),(-.3,.3,-32,32)): sol(m,x0,x1,z0,z1,.7,(.95,.95,.92))
    # les gradins, par secteurs de couleur, avec la foule en marches
    cs=[(.80,.16,.17),(.14,.36,.72),(.93,.55,.12)]
    for k in range(24):
        a,b=k/24*2*pi,(k+1)/24*2*pi
        for r in range(6):
            q=r/6; w=(r+1)/6; c=np.array(cs[(k//2)%3])*(.82+.18*((r+k)%2)); anneau_(m,94+38*q,62+36*q,1.5+19*q,94+38*w,62+36*w,1.5+19*w,"mat",tuple(c),4,a+.012,b-.012)
    anneau_(m,126,92,28,150,118,30.5,"mat",(.90,.89,.85)); anneau_(m,126,92,27.2,126,92,28,"mat",BE); anneau_(m,150,118,27.4,150,118,30.5,"mat",(.86,.85,.80)); anneau_(m,133,99,20.5,134,100,28,"mat",(.45,.45,.45))
    # la façade : le socle jaune, les étages, la bande des banderoles rouges et bleues, les poteaux penchés deux à deux
    anneau_(m,136,104,0,136,104,5,"mat",(.93,.76,.22)); anneau_(m,138,106,5,140,108,20,"mat",(.42,.43,.45)); anneau_(m,141,109,11.4,141,109,12.8,"mat",BE); 
    for k in range(48): anneau_(m,148,116,20.5,149.5,117.5,27.4,"mat",[(.82,.12,.16),(.10,.32,.72),(.93,.92,.88)][k%3],2,k/48*2*pi,(k+1)/48*2*pi)
    for k in range(56):
        a=k/56*2*pi
        for e in(-.022,.022): tube(m,(152*np.cos(a),0,120*np.sin(a)),(148*np.cos(a+e),21,116*np.sin(a+e)),1.0,"mat",BE,5,.75)
    for x in(-12,12): drapeau_(m,x,30,110,12)
    for sx in(-1,1):
        for sz in(-1,1): tube(m,(sx*112,0,sz*96),(sx*112,48,sz*96),.9,"metal",(.75,.76,.78),6,.6); m.boite((sx*110,50,sz*94),(8,5,1.2),O,"emis",(.96,.96,.90))
    sort("stade",corps=m)
def arena():
    m=M(); disque(m,95,95,.05,(.62,.50,.38)); R=62
    for y in(0,8,16,24): anneau_(m,R,R,y,R,R,y+1.6,"mat",GR,64); anneau_(m,R-8,R-8,y+1.6,R,R,y+1.6,"mat",(.66,.66,.66),64)
    for k in range(48): a=k/48*2*pi; tube(m,(R*np.cos(a),0,R*np.sin(a)),(R*np.cos(a),30+(k%5==0)*3,R*np.sin(a)),.85,"mat",(.58,.59,.61),5)
    anneau_(m,R-9,R-9,0,R-9,R-9,24,"mat",(.33,.33,.35),48)
    for k in range(40):  # la charpente du toit monte, à moitié posée
        a=k/40*2*pi
        if k<26: tube(m,(R*np.cos(a),30,R*np.sin(a)),(12*np.cos(a),42,12*np.sin(a)),.45,"metal",(.75,.77,.80),5)
    anneau_(m,12,12,41.6,12,12,42.6,"metal",(.75,.77,.80),24)
    for k in range(14):  # les échafaudages, côté boulevard
        a=.25*pi+k/14*.55*pi; x,z=(R+3)*np.cos(a),(R+3)*np.sin(a); tube(m,(x,0,z),(x,28,z),.16,"metal",(.80,.62,.20),4)
        if k<13:
            b=.25*pi+(k+1)/14*.55*pi
            for y in(6,12,18,24): tube(m,(x,y,z),((R+3)*np.cos(b),y,(R+3)*np.sin(b)),.13,"metal",(.80,.62,.20),4)
    m.boite((-40,2,82),(14,4,5),O,"mat",(.10,.35,.70)); m.boite((-20,2,84),(14,4,5),O,"mat",(.90,.90,.88)); m.boite((40,1.1,84),(16,2.2,6),O,"mat",(.66,.46,.30))
    # la pelleteuse
    m.boite((58,1,78),(6,1.6,3.6),O,"mat",(.15,.15,.15)); m.boite((58,3.2,78),(5,2.6,3.2),O,"verni",(.96,.72,.08)); tube(m,(60,4,78),(65,8,78),.45,"verni",(.96,.72,.08),6); tube(m,(65,8,78),(69,2.6,78),.38,"verni",(.96,.72,.08),6)
    for x in range(-90,91,12): quad(m,(x,2.6,92),(x+11.6,2.6,92),(x+11.6,0,92),(x,0,92),"mat",[(.05,.36,.70),(.92,.92,.90)][(x//12)%2])
    g=M(); J=(.97,.78,.10)
    for x in(-1,1):
        for z in(-1,1): tube(g,(x,0,z),(x,62,z),.22,"verni",J,4)
    for y in range(0,60,4): tube(g,(-1,y,1),(1,y+4,1),.12,"verni",J,4); tube(g,(1,y,-1),(-1,y+4,-1),.12,"verni",J,4)
    sort("arena",corps=m); f=M(); g.boite((0,0,0),(.1,.1,.1),O,"mat",J)
    f.boite((1.6,1.2,1.6),(2.2,2.4,2),O,"verre",(.3,.45,.55))
    for z in(-.8,.8): tube(f,(-16,2,z),(48,2,z),.2,"verni",J,4)
    tube(f,(0,4.2,0),(46,3.6,0),.18,"verni",J,4)
    for x in range(-14,46,3): tube(f,(x,2,-.8),(x+1.5,4,0),.1,"verni",J,4); tube(f,(x+1.5,4,0),(x+3,2,.8),.1,"verni",J,4)
    tube(f,(0,2,0),(0,10,0),.25,"verni",J,4); tube(f,(0,10,0),(44,4,0),.07,"metal",(.3,.3,.3),4); tube(f,(0,10,0),(-15,2.4,0),.07,"metal",(.3,.3,.3),4); f.boite((-14,.8,0),(4,2.6,2),O,"mat",GR); tube(f,(34,2,0),(34,-26,0),.06,"metal",(.2,.2,.2),4); f.boite((34,-27,0),(5,1.4,1.6),O,"mat",(.55,.35,.22))
    sort("grue",mat=g,fleche=f)
def ndjili():
    m=M(); R=52; r=34; OR=(.94,.46,.10)
    anneau_(m,r,r,9,R,R,9.6,"mat",(.90,.91,.92),60); anneau_(m,R-1,R-1,0,R-1,R-1,9,"verre",(.35,.52,.62),60); anneau_(m,r+1,r+1,0,r+1,r+1,9,"verre",(.35,.52,.62),48); disque(m,r,r,.1,(.72,.71,.68))
    for k in range(120): a=k/120*2*pi; e=.03; quad(m,((R+.6)*np.cos(a),10.4,(R+.6)*np.sin(a)),((R+.6)*np.cos(a+.026),10.4,(R+.6)*np.sin(a+.026)),((R+2.4)*np.cos(a+e+.026),.6,(R+2.4)*np.sin(a+e+.026)),((R+2.4)*np.cos(a+e),.6,(R+2.4)*np.sin(a+e)),"verni",(.10,.38,.78))
    m.boite((0,4,R+3),(20,8,5),O,"verni",OR); m.tour((0,0,0),[(0,7.5),(6,6),(22,5),(34,6),(42,9.5),(45,10.4),(45.1,8.4)],O,"verni",OR,28,axe=(0,1,0)); m.tour((0,0,0),[(45,8.2),(50.5,9.4)],O,"verre",(.10,.20,.28),28,axe=(0,1,0)); m.tour((0,0,0),[(50.5,10.6),(52,10.2),(52.6,.01)],O,"verni",(.95,.95,.94),28,axe=(0,1,0)); tube(m,(0,52,0),(0,62,0),.3,"metal",(.85,.2,.2),6,.1)
    sort("ndjili",corps=m)
TOITS=[(.62,.27,.18),(.70,.36,.22),(.55,.22,.16),(.66,.68,.70),(.52,.56,.60),(.76,.76,.74),(.28,.45,.62),(.80,.60,.38),(.74,.72,.66)]
def quartier(nom,graine,pas=17,L=120.):
    g=np.random.default_rng(graine); m=M(); sol(m,-L/2,L/2,-L/2,L/2,.0,(.70,.60,.46)); n=int(L/pas)
    for i in range(n+1): x=-L/2+i*L/n
    for z in(-20,20): sol(m,-L/2,L/2,z-2.2,z+2.2,.06,(.76,.67,.53))
    sol(m,-2.2,2.2,-L/2,L/2,.07,(.76,.67,.53))
    for i in range(n):
        for j in range(n):
            x=-L/2+(i+.5)*L/n+g.uniform(-1.4,1.4); z=-L/2+(j+.5)*L/n+g.uniform(-1.4,1.4)
            if abs(x)<7 or min(abs(z-20),abs(z+20))<6.5: 
                if g.random()<.6: continue
                x+=np.sign(x)*6
            q=g.random()
            if q<.17: h=g.uniform(4,7); r=g.uniform(3.2,5.2); c=np.array((.17,.36,.13))*g.uniform(.8,1.35); sphere(m,(x,h,z),r,"mat",tuple(c),9,6,(1,.78,1)); tube(m,(x,0,z),(x,h,z),.35,"mat",(.30,.22,.15),4); continue
            w,d=g.uniform(8,13),g.uniform(6.5,10); h=g.uniform(2.8,3.4)*(1 if q<.86 else 2.1); mu=[(.86,.80,.68),(.90,.88,.82),(.78,.68,.55),(.74,.82,.80),(.92,.82,.62)][g.integers(5)]; t=TOITS[g.integers(len(TOITS))]
            if g.random()<.5: w,d=d,w
            m.boite((x,h/2,z),(w,h,d),O,"mat",mu); a,b=w/2+.6,d/2+.6
            if q>.86: m.boite((x,h+.3,z),(w+.4,.6,d+.4),O,"mat",(.80,.79,.76)); m.boite((x+w*.2,h+1.4,z),(1.6,1.6,1.6),O,"verni",(.10,.14,.45)); continue
            f=1.5 
            if w>=d: quad(m,(x-a,h+f,z),(x-a,h,z+b),(x+a,h,z+b),(x+a,h+f,z),"mat",t); quad(m,(x+a,h+f,z),(x+a,h,z-b),(x-a,h,z-b),(x-a,h+f,z),"mat",t)
            else: quad(m,(x,h+f,z+b),(x+a,h,z+b),(x+a,h,z-b),(x,h+f,z-b),"mat",t); quad(m,(x,h+f,z-b),(x-a,h,z-b),(x-a,h,z+b),(x,h+f,z+b),"mat",t)
            quad(m,(x-.5,2.1,z+d/2+.03),(x+.5,2.1,z+d/2+.03),(x+.5,0,z+d/2+.03),(x-.5,0,z+d/2+.03),"mat",(.25,.22,.20))
    sort(nom,corps=m)
def boulevard():  # un pas de 120 m du boulevard Lumumba, le long de z : 2 × 4 voies, séparateur, trottoirs de sable
    m=M(); L=60.; sol(m,-27,27,-L,L,.02,(.74,.65,.51)); sol(m,-17.5,17.5,-L,L,.10,(.27,.28,.30))
    for s in(-1,1):
        m.boite((s*17.8,.15,0),(.5,.3,2*L),O,"mat",(.75,.74,.70)); sol(m,s*1.6-.08,s*1.6+.08,-L,L,.14,(.93,.80,.25)); sol(m,s*17-.08,s*17+.08,-L,L,.14,(.90,.90,.88))
        for v in(5.4,9.2,13.1):
            for k in range(10): z=-L+k*12+3; sol(m,s*v-.08,s*v+.08,z,z+5,.14,(.92,.92,.90))
    for k in range(48): m.boite((0,.5,-L+k*2.5+1.25),(.5,1,2.46),O,"mat",(.86,.14,.15) if k%2 else (.94,.94,.92))
    sort("boulevard",corps=m)
def saut():  # le saut-de-mouton : les voies du milieu passent par-dessus le carrefour, le long de z
    m=M(); L=170.; n=40; z=np.linspace(-L,L,n+1); up=np.clip((L-abs(z))/115,0,1); h=6.8*(up*up*(3-2*up)); w=9.
    for i in range(n):
        a,b=z[i],z[i+1]; ha,hb=h[i],h[i+1]; quad(m,(-w,ha+.15,a),(-w,hb+.15,b),(w,hb+.15,b),(w,ha+.15,a),"mat",(.30,.31,.33)); quad(m,(-.12,ha+.2,a),(-.12,hb+.2,b),(.12,hb+.2,b),(.12,ha+.2,a),"mat",(.94,.80,.2))
        for s in(-1,1):
            for q in(-1,1): quad(m,(s*(w+.2*q),ha+1.15,a),(s*(w+.2*q),hb+1.15,b),(s*(w+.2*q),hb,b),(s*(w+.2*q),ha,a),"mat",(.86,.14,.15) if i%2 else (.94,.94,.92))
            if abs((a+b)/2)>32: quad(m,(s*(w+.2),ha,a),(s*(w+.2),hb,b),(s*(w+.2),0,b),(s*(w+.2),0,a),"mat",(.80,.78,.73))
            else: quad(m,(s*(w+.2),ha,a),(s*(w+.2),hb,b),(s*(w+.2),hb-1.5,b),(s*(w+.2),ha-1.5,a),"mat",(.74,.72,.68))
    for zz in(-32,-11,11,32):
        for x in(-6,6): tube(m,(x,0,zz),(x,5.6,zz),.8,"mat",(.76,.74,.70),10)
    sort("saut",corps=m)
def moto():  # la 125 des wewas, nez vers +x, roues au sol
    m=M(); R=(.80,.10,.10); N=(.10,.10,.11); C=(.75,.76,.78)
    for x in(-.62,.66):
        t=np.linspace(0,2*pi,21); p=np.linspace(0,2*pi,9); rr,re=.27,.045; P=np.stack([x+np.outer(np.cos(t),rr+re*np.cos(p)),.315+np.outer(np.sin(t),rr+re*np.cos(p)),np.outer(np.ones(21),re*np.sin(p))],-1); Nn=np.stack([np.outer(np.cos(t),np.cos(p)),np.outer(np.sin(t),np.cos(p)),np.outer(np.ones(21),np.sin(p))],-1); m.grille(P,O,"mat",N,ferme=True,N=Nn); tube(m,(x,.315,-.06),(x,.315,.06),.055,"metal",C,8)
        for k in range(5): a=k/5*2*pi; tube(m,(x,.315,0),(x+.25*np.cos(a),.315+.25*np.sin(a),0),.012,"metal",C,4)
        m.boite((x-.02,.66,0),(.36,.03,.12),O,"verni",R)
    for z in(-.07,.07): tube(m,(.66,.315,z),(.44,.92,z),.022,"metal",C,6); tube(m,(-.62,.315,z*1.4),(-.42,.70,z*1.4),.022,"metal",C,6)
    tube(m,(.44,.95,-.36),(.44,.95,.36),.016,"metal",C,6)
    for z in(-.36,.36): tube(m,(.44,.95,z*.75),(.42,.95,z),.022,"mat",N,6); tube(m,(.44,.95,z*.7),(.48,1.14,z*.85),.008,"metal",C,4); sphere(m,(.48,1.17,z*.86),.045,"metal",C,8,5,(.4,.8,1.2))
    capsule(m,(.16,.80,0),(1,0,0),.22,.125,"verni",R,14,5,1.); m.boite((-.36,.80,0),(.86,.09,.24),O,"mat",N); m.boite((.04,.44,0),(.34,.28,.22),O,"metal",(.45,.46,.48)); m.boite((-.30,.62,0),(.42,.16,.16),O,"verni",R); tube(m,(.10,.34,.13),(-.72,.36,.16),.038,"metal",C,8); sphere(m,(.55,.86,0),.085,"verni",C,10,7); m.tour((.60,.86,0),[(0,.075),(.03,.0)],O,"emis",(1.,.96,.80),12); m.boite((-.80,.74,0),(.03,.06,.12),O,"emis",(.95,.10,.08)); m.boite((-.82,.60,0),(.01,.12,.17),O,"mat",(.95,.95,.92))
    for z in(-.09,.09): m.boite((-.72,.90,z),(.22,.02,.02),O,"metal",C)
    sort("moto",corps=m)
def bagage():
    for n,c in(("valise0",(.72,.12,.16)),("valise1",(.10,.26,.52)),("valise2",(.16,.17,.19))):
        m=M(); m.boite((0,.36,0),(.24,.58,.42),O,"verni",c)
        for y in(.16,.36,.56): m.boite((0,y,0),(.255,.02,.43),O,"verni",tuple(np.array(c)*.6))
        for z in(-.12,.12): tube(m,(0,.65,z),(0,.98,z),.008,"metal",(.7,.7,.72),4)
        tube(m,(0,.98,-.13),(0,.98,.13),.014,"mat",(.1,.1,.1),5)
        for z in(-.16,.16): sphere(m,(0,.04,z),.04,"mat",(.08,.08,.08),8,5)
        sort(n,corps=m)
    m=M(); capsule(m,(0,.17,0),(0,0,1),.30,.15,"mat",(.42,.26,.16),12,5); tube(m,(0,.30,-.12),(0,.44,0),.012,"mat",(.25,.15,.1),5); tube(m,(0,.44,0),(0,.30,.12),.012,"mat",(.25,.15,.1),5); sort("sac",corps=m)
def escale():
    m=M(); B=(.93,.95,.97); G=(.45,.49,.55); K=(.72,.75,.80); w=.15; C=1.95; n=16   # la passerelle : porte en (0,1), pied en (1.95,0), hauteur 1 ; un long escalier de 16 marches
    m.boite((-.13,.985,0),(.28,.03,2*w+.04),O,"metal",G)
    for i in range(n): x=(i+.5)/n*C; y=1-(i+1)/n; m.boite((x,y+.030,0),(C/n*1.10,.014,2*w),O,"metal",(.60,.64,.70)); m.boite((x-C/n*.52,y+.030+.5/n,0),(.008,1/n*.96,2*w),O,"metal",G); m.boite((x+C/n*.48,y+.038,0),(.012,.006,2*w),O,"mat",(.96,.78,.10))
    for z in(-w,w):
        quad(m,(-.27,1.0,z),(0,1.0,z),(0,.90,z),(-.27,.90,z),"verni",B); quad(m,(0,1.03,z),(C,.03,z),(C-.10,-.0,z),(0,.90,z),"verni",(.10,.36,.72)); quad(m,(0,.90,z),(C-.10,.0,z),(C*.62,.10,z),(-.05,.76,z),"verni",B)
        tube(m,(-.27,1.36,z),(0,1.36,z),.010,"metal",K,6); tube(m,(0,1.36,z),(C,.38,z),.010,"metal",K,6); tube(m,(0,1.20,z),(C,.21,z),.006,"metal",K,5)
        for i in range(10): x=i/9*C; tube(m,(x,1-x/C*.98,z),(x,1.36-x/C*.98,z),.007,"metal",K,5)
        tube(m,(-.27,1.,z),(-.27,1.36,z),.008,"metal",K,5); tube(m,(.05,.93,z),(.95,.10,z),.012,"metal",(.80,.82,.85),6); tube(m,(.95,.52,z),(.30,.10,z),.012,"metal",(.80,.82,.85),6)
    m.boite((.70,.09,0),(1.55,.05,2*w+.02),O,"mat",(.22,.24,.28)); m.boite((-.10,.52,0),(.10,.86,.10),O,"metal",(.62,.65,.70))
    for x in(.05,1.35):
        for z in(-w,w): m.tour((x,.05,z),[(-.02,.0),(-.02,.05),(.02,.05),(.02,.0)],O,"mat",(.08,.08,.09),14,axe=(0,0,1))
    sort("marches",corps=m)
    m=M(); F=(.80,.83,.86)   # la porte ouverte de l'avion, posée sur la courbe du fuselage (rayon 1) : l'entrée, la lumière de la cabine, le battant rabattu
    def arc(x0,x1,t0,t1,r,mat,co,n=9): t=np.linspace(t0,t1,n); N=np.stack([np.stack([0*t,np.sin(t),np.cos(t)],1)]*2,0); P=N*r; P[0,:,0]=x0; P[1,:,0]=x1; m.grille(P,O,mat,co,N=N)
    a0,a1=-.285,.80; arc(-.23,.23,a0,a1,1.012,"mat",(.06,.07,.09)); arc(-.10,.17,-.02,.55,1.016,"emis",(.40,.32,.20)); arc(-.19,.19,.68,.74,1.020,"emis",(1.,.92,.72))
    for x in(-.255,.255): arc(x-.028,x+.028,a0-.03,a1+.05,1.022,"metal",F)
    arc(-.28,.28,a1,a1+.06,1.024,"metal",F,3); m.boite((0,np.sin(a0),np.cos(a0)+.03),(.56,.035,.10),O,"metal",(.5,.52,.55))
    arc(-.80,-.33,a0,a1,1.07,"verni",(.93,.94,.96)); arc(-.63,-.50,.22,.42,1.076,"verre",(.10,.15,.2)); arc(-.44,-.38,.05,.09,1.076,"metal",(.75,.12,.10),3); sort("porte_av",corps=m)
    m=M(); m.boite((0,0,0),(.19,.085,.006),O,"mat",(.97,.98,1.)); m.boite((-.07,0,0),(.05,.087,.008),O,"mat",(.06,.35,.75)); m.boite((.02,.02,.0),(.10,.008,.009),O,"mat",(.2,.22,.3)); m.boite((.02,-.012,.0),(.08,.008,.009),O,"mat",(.2,.22,.3)); sort("billet",corps=m)
    m=M(); quad(m,(0,.13,.11),(1,1,.11),(1,1,-.11),(0,.13,-.11),"mat",(.10,.10,.11))   # le tapis à bagages : du sol (0) à la soute (1,1)
    for z in(-.12,.12): quad(m,(0,.15,z),(1,1.02,z),(1,.93,z),(0,.06,z),"verni",(.96,.73,.05))
    tube(m,(.45,.1,0),(.62,.62,0),.02,"metal",K,6); m.boite((.30,.09,0),(.62,.07,.26),O,"verni",(.90,.66,.04))
    for x in(.08,.52):
        for z in(-.13,.13): m.tour((x,.055,z),[(-.02,.0),(-.02,.055),(.02,.055),(.02,.0)],O,"mat",(.08,.08,.09),14,axe=(0,0,1))
    sort("tapis",corps=m)
    m=M(); m.boite((0,.55,0),(2.2,1.1,.7),O,"verni",(.08,.28,.62)); m.boite((0,1.12,0),(2.4,.06,.85),O,"mat",(.86,.72,.52))   # le comptoir
    for x in(-1.25,1.25): m.boite((x,1.5,-.6),(.10,3.0,.10),O,"metal",(.35,.38,.42))
    m.boite((0,2.45,-.6),(2.6,1.1,.10),O,"mat",(.05,.07,.10)); m.boite((-.5,1.32,.05),(.5,.34,.05),O,"mat",(.08,.09,.10)); sort("comptoir",corps=m)
    m=M(); 
    for x in(0,): tube(m,(x,0,0),(x,1.0,0),.025,"metal",(.85,.66,.18),8); sphere(m,(x,1.02,0),.045,"metal",(.92,.76,.25),8,5); disque(m,.17,.17,.03,(.75,.58,.15),12,"metal")
    for i in range(8): a,b=i/8,(i+1)/8; f=lambda q:.92-.24*4*q*(1-q)*.8; tube(m,(a*1.6,f(a),0),(b*1.6,f(b),0),.022,"mat",(.70,.10,.14),5)
    sort("potelet",corps=m)
    m=M(); disque(m,3.4,3.4,.32,(.30,.52,.22),32); t=0
    for k in range(24): anneau_(m,3.6,3.6,0,3.6,3.6,.34,"mat",(.86,.14,.15) if k%2 else (.94,.94,.92),2,k/24*2*pi,(k+1)/24*2*pi)
    anneau_(m,3.4,3.4,.34,3.6,3.6,.34,"mat",(.85,.85,.83),32); sort("ilot",corps=m)
def poste():  # le poste de pilotage : nez vers +x, le bassin des pilotes à y=0, z=±.52
    G=(.36,.39,.42); N=(.07,.075,.085); L=(.60,.61,.60); m=M()
    B=[(1.38,.66,0),(1.32,.66,.62),(.74,.64,1.02),(-1.3,.64,1.12)]; T=[(1.00,1.24,0),(.95,1.23,.56),(.48,1.20,.86),(-1.3,1.20,.94)]
    for s in(1,-1):
        b=[(x,y,z*s) for x,y,z in B]; t=[(x,y,z*s) for x,y,z in T]
        for i in range(4): tube(m,b[i],t[i],.030 if i else .022,"mat",N,10)
        for i in range(3): tube(m,b[i],b[i+1],.034,"mat",N,10); tube(m,t[i],t[i+1],.040,"mat",N,10); quad(m,t[i],t[i+1],(t[i+1][0]-.35,1.36,t[i+1][2]*.72),(t[i][0]-.35,1.36,t[i][2]*.72),"mat",L); quad(m,b[i],b[i+1],(b[i+1][0],-.58,b[i+1][2]*1.0),(b[i][0],-.58,b[i][2]),"mat",G)
        quad(m,b[2],b[3],t[3],t[2],"mat",L) if False else None
        quad(m,(-.10,.64,1.075*s),(-1.3,.64,1.12*s),(-1.3,1.20,.94*s),(-.10,1.20,.90*s),"mat",L); tube(m,(-.10,.64,1.075*s),(-.10,1.20,.90*s),.035,"mat",N,8)
    quad(m,(.70,1.36,-.62),(.70,1.36,.62),(-1.3,1.36,.68),(-1.3,1.36,-.68),"mat",L); quad(m,(1.3,-.58,-1.1),(1.3,-.58,1.1),(-1.3,-.58,1.1),(-1.3,-.58,-1.1),"mat",(.20,.22,.25))
    n=14; za=np.linspace(-1,1,n)   # l'auvent, bombé
    pr=[(1.42,.60),(1.20,.668),(1.00,.680),(.90,.668),(.885,.640),(.95,.60)]; P=np.array([[(x-(.50*abs(z)**2.2)*(.4+.6*(x>1.1)),y-.035*z*z,z*1.0) for x,y in pr] for z in za]); m.grille(P,O,"mat",(.10,.105,.115))
    m.boite((1.08,.10,0),(.10,1.0,1.60),O,"mat",(.17,.185,.20)); m.boite((.70,-.22,0),(.70,.50,.40),O,"mat",G)
    for i,z in enumerate((-.09,-.03,.03,.09)): tube(m,(.66,.03,z),(.60,.19,z),.007,"metal",L,6); m.boite((.60,.20,z),(.05,.035,.045),O,"mat",(.92,.92,.90) if i in(1,2) else (.14,.14,.15))
    tube(m,(.80,.05,.15),(.72,.17,.15),.008,"metal",L,6); m.boite((.72,.18,.15),(.03,.03,.06),O,"mat",(.90,.90,.88))
    for s in(1,-1):
        z=s*.52; m.boite((-.05,-.17,z),(.52,.13,.50),O,"mat",(.16,.24,.38)); m.boite((-.27,.20,z),(.10,.72,.42),O,"mat",(.16,.24,.38)); capsule(m,(-.275,.665,z),(0,0,1),.16,.075,"mat",(.20,.21,.24),16); m.boite((-.05,-.40,z),(.34,.36,.30),O,"mat",N)
        for q in(1,-1): m.boite((.04,.13,z+q*.28),(.36,.045,.06),O,"mat",(.13,.14,.16)); tube(m,(-.215,.62,z+q*.10),(-.215,.05,z+q*.16),.016,"mat",(.55,.10,.10),6)
        tube(m,(.70,-.56,z),(.63,.44,z),.028,"mat",N,10); m.boite((.605,.47,z),(.07,.09,.12),O,"mat",N); m.boite((.565,.47,z),(.012,.05,.07),O,"mat",(.85,.86,.88))
        for q in(1,-1): tube(m,(.60,.465,z+q*.04),(.565,.455,z+q*.165),.017,"mat",N,8); tube(m,(.565,.445,z+q*.165),(.545,.575,z+q*.183),.021,"mat",(.05,.05,.055),10); sphere(m,(.545,.578,z+q*.183),.022,"mat",(.05,.05,.055),8,5)
        for q in(1,-1): capsule(m,(0.018-.01,.715,z+q*0.103),(0,0,1),.012,.038,"mat",(.06,.065,.075),14)   # le casque et son micro
        th=np.linspace(0,pi,13); a_=[(0.018-.02,.72+.165*np.sin(x),z+0.109*np.cos(x)) for x in th]; [tube(m,a_[i],a_[i+1],.010,"mat",(.06,.065,.075),6) for i in range(12)]
        tube(m,(0.018,.70,z+0.111),(0.018+.115,.655,z+.045),.005,"mat",N,6); sphere(m,(0.018+.118,.655,z+.040),.013,"mat",N,8,5)
    sort("poste",corps=m)
    # la peau du nez, vue de dehors : blanche, prête à prendre la couleur de la compagnie
    p=M(); q=M(); b7=[(x,y,-z) for x,y,z in B[:0:-1]]+list(B); t7=[(x,y,-z) for x,y,z in T[:0:-1]]+list(T)
    def bas(b,s): b=np.array(b); c=b+np.array([.62,-.16,b[2]*.22]); e=np.array([1.75-.55*abs(b[2]),-1.05,b[2]*1.30]); return (1-s)**2*b+2*s*(1-s)*c+s*s*e
    def haut(t,s): t=np.array(t); c=t+np.array([-.10,.20,t[2]*.06]); e=np.array([-1.6,1.62-.42*t[2]**2,t[2]*1.18]); return (1-s)**2*t+2*s*(1-s)*c+s*s*e
    def fin7(l,k=5): l=[np.array(x,float) for x in l]; return [l[i]*(1-j/k)+l[i+1]*j/k for i in range(len(l)-1) for j in range(k)]+[l[-1]]
    def nap(g,f,a0,a1,ou): P=np.array([[f(x,s) for s in np.linspace(a0,a1,12)] for x in fin7(g)]); du=np.gradient(P,axis=0); dv=np.gradient(P,axis=1); N_=np.cross(du,dv); N_/=np.maximum(np.linalg.norm(N_,axis=2,keepdims=True),1e-9); N_=N_*np.sign((N_*(P-np.array([-.3,.3,0]))).sum(2,keepdims=True)); ou.grille(P,O,"verni",(1,1,1),N=N_)
    nap(b7,bas,0,.20,p); nap(b7,bas,.31,1,p); nap(t7,haut,0,1,p); nap(b7,bas,.20,.31,q); f=M(); quad(f,(-1.25,-.58,-1.1),(-1.25,-.58,1.1),(-1.25,1.36,.95),(-1.25,1.36,-.95),"mat",(.20,.22,.25)); f.boite((-1.2,.45,0),(.05,1.9,.62),O,"mat",(.34,.36,.39)); f.boite((-1.17,.95,.36),(.04,.5,.16),O,"mat",(.12,.13,.15)); sort("nez",peau=p,bande=q,fond=f)
def cabine():  # une travée de cabine (0,84 m), ses hublots ouverts sur le ciel ; un siège ; le chariot ; la cloison
    W=(.90,.90,.88); D=(.80,.80,.78); p=.84; m=M()
    mur=[(0,1.56),(.45,1.80),(.92,1.87)]; hautm=[(1.38,1.85),(1.62,1.72)]
    for s in(1,-1):
        for a,b in zip(mur,mur[1:]): quad(m,(-p/2,a[0],a[1]*s),(p/2,a[0],a[1]*s),(p/2,b[0],b[1]*s),(-p/2,b[0],b[1]*s),"mat",(.62,.66,.72) if a[0]<.4 else W)
        for a,b in zip(hautm,hautm[1:]): quad(m,(-p/2,a[0],a[1]*s),(p/2,a[0],a[1]*s),(p/2,b[0],b[1]*s),(-p/2,b[0],b[1]*s),"mat",W)
        za,zb=1.87*s,1.85*s   # le hublot : un vrai trou aux coins ronds
        k=28; t=np.linspace(0,2*pi,k+1); sg=lambda v,e: np.sign(v)*np.abs(v)**e
        ix,iy=.125*sg(np.cos(t),.55),1.15+.175*sg(np.sin(t),.55); r=np.minimum(p/2/np.maximum(abs(np.cos(t)),1e-6),.23/np.maximum(abs(np.sin(t)),1e-6)); ox,oy=r*np.cos(t),1.15+r*np.sin(t)
        P=np.stack([np.stack([ix,iy,np.full(k+1,za)],1),np.stack([ox,oy,np.full(k+1,za)],1)],1); m.grille(P,O,"mat",W,N=np.tile([0,0,-s],(k+1,2,1)))
        P=np.stack([np.stack([ix*.93,1.15+(iy-1.15)*.94,np.full(k+1,za+.07*s)],1),np.stack([ix,iy,np.full(k+1,za)],1)],1); m.grille(P,O,"mat",(.97,.97,.95),N=np.tile([0,.3,-s],(k+1,2,1)))
        for a,b in zip([(1.62,1.72),(1.60,1.08),(1.68,1.00),(1.98,.98)],[(1.60,1.08),(1.68,1.00),(1.98,.98),(2.10,1.10)]): quad(m,(-p/2,a[0],a[1]*s),(p/2,a[0],a[1]*s),(p/2,b[0],b[1]*s),(-p/2,b[0],b[1]*s),"mat",(.95,.95,.94))
        m.boite((0,1.83,.985*s),(.10,.025,.012),O,"metal",(.6,.62,.65)); m.boite((0,1.605,1.30*s),(.40,.012,.13),O,"mat",(.98,.95,.80))
        quad(m,(-p/2,2.10,1.12*s),(p/2,2.10,1.12*s),(p/2,2.22,.42*s),(-p/2,2.22,.42*s),"mat",D); quad(m,(-p/2,0,.26*s),(p/2,0,.26*s),(p/2,0,1.56*s),(-p/2,0,1.56*s),"mat",(.24,.29,.38))
        m.boite((0,.008,.27*s),(p,.012,.012),O,"mat",(.95,.90,.55))
    quad(m,(-p/2,0,-.26),(p/2,0,-.26),(p/2,0,.26),(-p/2,0,.26),"mat",(.15,.20,.32)); quad(m,(-p/2,2.22,-.42),(p/2,2.22,-.42),(p/2,2.22,.42),(-p/2,2.22,.42),"mat",(.99,.98,.95)); sort("travee",corps=m)
    m=M(); U=(.10,.26,.56); m.boite((.04,.40,0),(.46,.12,.44),O,"mat",U)
    P=np.array([[(-.21-.10*(y-.42)-(.02*abs(z/.22)**2)+e,y,z) for y in(.44,.62,.85,1.02,1.14,1.17)] for e in(0,) for z in np.linspace(-.22,.22,7)]); m.grille(P,O,"mat",U,N=np.tile([1,0,0],(7,6,1))); Q=P.copy(); Q[...,0]-=.075; m.grille(Q,O,"mat",(.14,.30,.60),N=np.tile([-1,0,0],(7,6,1)))
    m.boite((-.325,1.17,0),(.09,.02,.44),O,"mat",U)
    for s in(1,-1): m.boite((-.29,.80,.222*s),(.085,.74,.014),O,"mat",U); m.boite((.02,.62,.225*s),(.38,.045,.045),O,"mat",(.22,.24,.28)); tube(m,(.18,.0,.17*s),(.10,.36,.17*s),.018,"metal",(.6,.62,.65),6)
    m.boite((-.262,1.05,0),(.022,.20,.36),O,"mat",(.93,.94,.95)); m.boite((-.375,.72,0),(.02,.24,.38),O,"mat",(.20,.34,.62)); sort("fauteuil",corps=m)
    m=M(); m.boite((0,.55,0),(.74,.92,.30),O,"metal",(.72,.74,.77)); m.boite((0,1.02,0),(.76,.03,.32),O,"mat",(.90,.90,.88)); m.boite((0,.55,0),(.755,.80,.24),O,"mat",(.10,.26,.56))
    for x in(-.3,.3):
        for z in(-.11,.11): m.tour((x,.05,z),[(-.015,.0),(-.015,.05),(.015,.05),(.015,.0)],O,"mat",(.08,.08,.09),10,axe=(0,0,1))
    for x in(-.24,.0,.24):   # les plateaux-repas empilés, et leurs couvercles brillants
        for k in range(3): m.boite((x,1.045+k*.022,0),(.21,.014,.26),O,"mat",(.93,.93,.91) if k%2 else (.20,.36,.62))
        m.tour((x,1.10,0),[(0,.001),(0,.085),(.02,.082),(.045,.055),(.055,.012),(.068,.012),(.07,.001)],O,"metal",(.86,.87,.90),18,axe=(0,1,0))
    sort("chariot",corps=m)
    m=M(); 
    for s in(1,-1): m.boite((0,1.14,1.10*s),(.06,2.30,1.55),O,"mat",(.84,.85,.86)); m.boite((.04,1.45,1.0*s),(.02,.50,.80),O,"mat",(.06,.10,.18))
    for k in range(9): z=-.30+k*.075; m.boite((-.02+.02*(k%2),1.05,z),(.03,2.05,.08),O,"mat",(.12,.26,.50) if k%2 else (.09,.20,.42))
    m.boite((.02,2.12,0),(.05,.34,.80),O,"mat",(.84,.85,.86)); sort("cloison",corps=m)
def ceinture():  # la ceinture bouclée sur le ventre, et le plateau-repas d'un passager (bassin à l'origine, devant : +x)
    m=M(); t=np.linspace(-1,1,17); pts=[(.165-.215*abs(k)**2.6,.118-.13*abs(k)**2.2,.205*k) for k in t]
    P=np.array([[(x,y-.021,z),(x+.012,y+.021,z)] for x,y,z in pts],float); n=np.array([.85,.52,0]); m.grille(P,O,"mat",(.13,.15,.19),N=np.tile(n/np.linalg.norm(n),(17,2,1))); m.grille(P*[1,1,1]+[.002,.002,0],O,"mat",(.20,.23,.29),N=np.tile(n/np.linalg.norm(n),(17,2,1)))
    m.boite((.176,.122,.0),(.018,.052,.066),O,"metal",(.86,.88,.91)); m.boite((.186,.126,.0),(.008,.026,.040),O,"mat",(.75,.10,.12)); sort("ceinture",corps=m)
    m=M(); m.boite((.44,.225,0),(.30,.014,.40),O,"mat",(.80,.82,.85)); m.boite((.44,.236,0),(.25,.010,.34),O,"mat",(.20,.36,.62)); m.tour((.44,.240,-.05),[(0,.001),(0,.075),(.012,.105),(.016,.100),(.008,.07),(.008,.001)],O,"verni",(.95,.95,.94),20,axe=(0,1,0))
    for (x,z),r,c,e in(((.42,-.09),.045,(.97,.96,.90),.8),((.47,-.04),.040,(.18,.36,.12),.55),((.41,-.02),.034,(.62,.30,.12),.6)): sphere(m,(x,.252,z),r,"mat",c,12,7,(1,e*.55,1))
    m.boite((.44,.244,.115),(.012,.004,.15),O,"metal",(.86,.88,.91)); m.boite((.40,.244,.115),(.012,.004,.15),O,"metal",(.86,.88,.91)); m.boite((.50,.246,.115),(.05,.006,.07),O,"mat",(.95,.95,.95)); sort("repas",corps=m)
def wagenia():  # les pêcheries des Wagenia à Kisangani : troncs plantés dans les rochers, lianes, grandes nasses
    m=M(); r=np.random.default_rng(5); T=(.38,.27,.18)
    for k in range(7):
        x=-18+k*6
        for s in(1,-1):
            tube(m,(x-1.6,-.6,2.6*s),(x+.4,7.2,.2*s),.13,"mat",T,7); tube(m,(x+1.8,-.6,2.4*s),(x-.3,7.0,.1*s),.12,"mat",T,7)
        for q in range(3): sphere(m,(x+r.uniform(-2,2),-.2,r.uniform(-3.5,3.5)),r.uniform(.8,1.6),"mat",(.30,.29,.28),10,6,e=(1.3,.7,1))
        if k<6:
            tube(m,(x-.4,6.4,0),(x+6.4,6.5,0),.11,"mat",T,7); tube(m,(x-.4,3.4,1.2),(x+6.4,3.5,1.2),.09,"mat",T,6); tube(m,(x-.4,3.4,-1.2),(x+6.4,3.5,-1.2),.09,"mat",T,6)
            a=np.array([x+3.,5.9,.5]); b=np.array([x+2.2,.6,2.4]); tube(m,(x+3,6.4,0),a,.03,"mat",(.5,.42,.3),5); tube(m,a,b,.10,"mat",(.66,.52,.33),14,r2=.95)
            for q in range(4): c=a+(b-a)*(.25+q*.24); tube(m,c,c+(b-a)*.012,.12+.85*(.25+q*.24)+.03,"mat",(.42,.31,.18),14)
    sort("wagenia",corps=m)
if __name__=="__main__": wagenia(); poste(); cabine(); escale(); stade(); arena(); ndjili(); quartier("quartier0",1); quartier("quartier1",2); quartier("quartier2",3); boulevard(); saut(); moto(); bagage()
