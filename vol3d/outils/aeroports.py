# Un aéroport par ville, jamais deux pareils, et les bâtiments autour (bureaux, hangar, fret, caserne). Kinshasa et Lubumbashi ont déjà les leurs.
# python3 aeroports.py <sortie> [noms…]
import sys,os,numpy as np; ICI=os.path.dirname(os.path.abspath(__file__)); _a=list(sys.argv); s_=open(ICI+"/cite.py").read().split("if __name__")[0]; sys.argv=sys.argv[:2]; __file__=ICI+"/cite.py"; exec(s_)
VR=(.16,.30,.38); GR=(.60,.59,.56); BL=(.93,.92,.88); X_=np.array([1.,0,0])
def b(m,x,y,z,l,h,p,c,mat="mat"): m.boite((x,y+h/2,z),(l,h,p),O,mat,c)
def pans(m,x,y,z,l,p,h,c,deb=1.2):  # un toit à deux pans, le faîte le long de x
    for s in(1,-1): plaque(m,[(x-l/2-deb,y,z+s*(p/2+deb)),(x+l/2+deb,y,z+s*(p/2+deb)),(x+l/2+deb,y+h,z),(x-l/2-deb,y+h,z)][::s],.35,"mat",c)
    for s in(1,-1): plaque(m,[(x+s*l/2,y,z-p/2),(x+s*l/2,y,z+p/2),(x+s*l/2,y+h*.96,z+.05),(x+s*l/2,y+h*.96,z-.05)],.25,"mat",BL)
def voute(m,x,y,z,l,p,h,c,n=14):  # un toit arrondi, le long de x
    t=np.linspace(0,pi,n+1)
    for i in range(n): q=lambda a,r=1.:(y+h*np.sin(a)*r,z+(p/2+.8)*np.cos(a)*r); (y0,z0),(y1,z1)=q(t[i]),q(t[i+1]); plaque(m,[(x-l/2-1,y0,z0),(x+l/2+1,y0,z0),(x+l/2+1,y1,z1),(x-l/2-1,y1,z1)],.3,"mat",c)
    for s in(1,-1):
        for i in range(n): a0,a1=t[i],t[i+1]; Q=[(x+s*l/2,y,z+p/2*np.cos(a0)),(x+s*l/2,y+h*np.sin(a0),z+p/2*np.cos(a0)),(x+s*l/2,y+h*np.sin(a1),z+p/2*np.cos(a1)),(x+s*l/2,y,z+p/2*np.cos(a1))]; plaque(m,Q[::-1] if i<n/2 else Q,.2,"verre",VR)
def baies(m,x0,x1,pas,y,h,z,c=VR,cadre=BL):
    for x in np.arange(x0,x1+.01,pas): b(m,x,y,z,pas*.66,h,.28,c,"verre"); b(m,x,y-.25,z,pas*.74,.25,.5,cadre)
def arcs(m,x0,x1,pas,h,z,c):  # une galerie d'arcades
    for x in np.arange(x0,x1+.01,pas): b(m,x,0,z,.9,h,.9,c)
    for x in np.arange(x0,x1-.01,pas):
        t=np.linspace(0,pi,9); r=pas/2-.4
        for i in range(8): plaque(m,[(x+pas/2-r*np.cos(t[i]),h-r*.55+r*.55*np.sin(t[i]),z),(x+pas/2-r*np.cos(t[i+1]),h-r*.55+r*.55*np.sin(t[i+1]),z),(x+pas/2-r*np.cos(t[i+1]),h+.9,z),(x+pas/2-r*np.cos(t[i]),h+.9,z)],.7,"mat",c)
def parvis(m,l,c): sol(m,-l/2-8,l/2+8,-20,30,.05,c)
def horloge(m,x,z,l,h,c,t): b(m,x,0,z,l,h,l,c); pans(m,x,h,z,l,l,2.6,t,.6); [m.boite((x,h-2.6,z+s*(l/2+.05)),(2.2,2.2,.12),O,"mat",(.97,.96,.90)) for s in(1,-1)]
# les grandes villes
def aero_bukavu():  # Kavumu : pierre grise du Kivu, trois toits verts qui se suivent, des fleurs, le lac n'est pas loin
    m=M(); P=(.50,.49,.47); T=(.16,.42,.30); parvis(m,84,(.40,.52,.30)); sol(m,-46,46,9,30,.1,GR)
    for x,l,h in((-28,26,5.2),(0,34,7.4),(29,26,5.2)): b(m,x,0,0,l,1.4,16,P); b(m,x,1.4,0,l,h-1.4,16,BL); pans(m,x,h,0,l,16,4.4 if l>30 else 3.4,T); baies(m,x-l/2+3,x+l/2-3,4,2.,2.4,8.1)
    pans(m,0,4.6,11,12,8,2.2,T,.6); [b(m,x,0,14.4,.8,4.6,.8,P) for x in(-5.4,5.4)]
    for x in np.arange(-38,39,4.): b(m,x,0,10.4,2.6,.7,1,(.75,.18,.32) if int(x)%8 else (.95,.72,.12))
    sort("aero_bukavu",corps=m)
def aero_goma():  # Goma : socle de lave noire, longue vague de toit, façade de verre
    m=M(); L=(.17,.16,.17); parvis(m,100,(.24,.23,.24)); sol(m,-52,52,9,30,.1,(.42,.41,.41)); b(m,0,0,0,96,2.2,20,L); b(m,0,2.2,0,92,6.,18,(.86,.88,.90)); baies(m,-43,43,4.3,2.6,5.,9.1,(.14,.36,.50))
    x=np.linspace(-50,50,31); y=9.4+1.7*np.sin(x*.125)
    for i in range(30): plaque(m,[(x[i],y[i],-12),(x[i],y[i]+.6,14),(x[i+1],y[i+1]+.6,14),(x[i+1],y[i+1],-12)],.5,"verni",(.90,.92,.94))
    for k in np.arange(-44,45,11.): tube(m,(k,0,13),(k,9.6+1.7*np.sin(k*.125),13),.35,"metal",(.75,.77,.8),10)
    sort("aero_goma",corps=m)
def aero_kisangani():  # Bangoka, 1978 : grand béton des années du zaïre, piliers en V, auvent épais
    m=M(); C=(.72,.69,.62); parvis(m,120,(.58,.36,.24)); sol(m,-60,60,9,30,.1,GR); b(m,0,0,-2,108,5,20,C); b(m,0,5,-3,84,5.5,16,(.80,.77,.70)); b(m,0,10.5,-2,112,1.8,27,C); baies(m,-50,50,4.6,.8,3.4,8.1); baies(m,-39,39,3.9,6.,3.6,5.1)
    for k in np.arange(-48,49,12.):
        for s in(1,-1): tube(m,(k,0,10.4),(k+s*3.6,10.6,10.4),.55,"mat",C,8)
    b(m,46,0,-6,9,17,9,(.62,.24,.18)); sort("aero_kisangani",corps=m)
def aero_mbujimayi():  # la ville du diamant : pavillon central à facettes de verre, ailes ocre
    m=M(); S_=(.84,.66,.40); parvis(m,92,(.76,.50,.30)); sol(m,-48,48,9,30,.1,GR)
    for s in(1,-1): b(m,s*28,0,0,34,6.4,16,S_); b(m,s*28,6.4,0,36,1,18,BL); baies(m,s*28-14,s*28+14,4,1.4,3.6,8.1)
    n=8; t=np.linspace(0,2*pi,n+1)+pi/8
    for i in range(n):
        a,c=t[i],t[i+1]; q=lambda r,y,v:(r*np.cos(v),y,r*np.sin(v)); plaque(m,[q(9.5,0,a),q(9.5,0,c),q(12.5,8,c),q(12.5,8,a)],.3,"verre",(.30,.55,.66)); plaque(m,[q(12.5,8,a),q(12.5,8,c),q(5,14,c),q(5,14,a)],.3,"verre",(.52,.74,.82)); plaque(m,[q(5,14,a),q(5,14,c),q(.05,14.2,c),q(.05,14.2,a)],.3,"verre",(.75,.88,.92)); tube(m,q(9.5,0,a),q(12.5,8,a),.2,"metal",(.9,.9,.92),6); tube(m,q(12.5,8,a),q(5,14,a),.2,"metal",(.9,.9,.92),6)
    sort("aero_mbujimayi",corps=m)
def aero_kananga():  # l'ancienne Luluabourg : arcades jaunes et tour à horloge
    m=M(); J=(.92,.76,.42); T=(.62,.24,.16); parvis(m,80,(.70,.42,.28)); sol(m,-42,42,11,30,.1,GR); b(m,0,0,-1,76,8.6,14,J); pans(m,0,8.6,-1,76,14,4.2,T); arcs(m,-36,36,6,4.4,10,BL); b(m,0,5.3,8,74,.5,5,T); baies(m,-33,33,6,5.9,1.9,6.1); baies(m,-33,33,6,.6,3.2,6.1); horloge(m,0,2,8,17,J,T); sort("aero_kananga",corps=m)
def aero_mbandaka():  # sur l'équateur : bois sombre, pilotis, grand toit de tôle verte contre la pluie
    m=M(); W=(.44,.28,.16); parvis(m,76,(.30,.48,.22)); b(m,0,1.6,0,64,5,15,W); [b(m,x,0,z,.7,1.6,.7,(.3,.2,.12)) for x in np.arange(-30,31,6.) for z in(-6.5,0,6.5)]
    [b(m,0,y,7.55,64,.12,.12,(.60,.42,.26)) for y in np.arange(2.2,6.5,.7)]; pans(m,0,6.6,2,66,22,6.4,(.24,.50,.34),1.6); [tube(m,(x,0,12.4),(x,6.6,12.4),.28,"mat",W,8) for x in np.arange(-31,32,7.75)]; b(m,0,1.2,10,64,.4,5,(.58,.42,.28)); baies(m,-28,28,5.6,2.9,2.2,7.7,VR,W); [b(m,0,i*.3,13.4-i*.4,8,.3,1.,(.58,.42,.28)) for i in range(5)]; sort("aero_mbandaka",corps=m)
def aero_kolwezi():  # la ville du cuivre : bardage orangé, trois sheds d'usine
    m=M(); C=(.72,.38,.20); parvis(m,88,(.62,.36,.26)); sol(m,-46,46,9,30,.1,GR); b(m,0,0,0,82,6.6,18,(.82,.82,.80)); b(m,0,3.8,9.1,82,2.8,.3,C)
    for x in(-27,0,27): plaque(m,[(x-13,6.6,9),(x-13,6.6,-9),(x+13,11.6,-9),(x+13,11.6,9)],.4,"metal",C); b(m,x+12.8,6.6,0,.3,5,18,VR,"verre")
    baies(m,-37,37,4.6,.7,2.7,9.1); b(m,0,4.2,12,16,.5,7,C); [tube(m,(x,0,15),(x,4.2,15),.25,"metal",(.3,.3,.32),8) for x in(-7,7)]; sort("aero_kolwezi",corps=m)
def aero_matadi():  # Tshimpi, la ville de pierre : terrasses étagées sur le rocher
    m=M(); R_=(.56,.50,.43); parvis(m,66,(.60,.52,.40))
    for i,(l,p,h) in enumerate(((60,18,4.6),(46,14,4.2),(26,10,4.))): y=[0,4.6,8.8][i]; b(m,-i*5,y,-i*2.4,l,h,p,BL if i%2 else (.88,.82,.70)); b(m,-i*5,y+h,-i*2.4,l+1.4,.5,p+1.4,R_); baies(m,-i*5-l/2+3,-i*5+l/2-3,4,y+1.,2.3,-i*2.4+p/2+.1)
    [b(m,x,0,9.3,1.4,4.6,1.2,R_) for x in np.arange(-28,29,8.)]; sort("aero_matadi",corps=m)
def aero_bunia():  # Bunia : pavillons ronds reliés par une galerie
    m=M(); O_=(.86,.58,.36); T=(.46,.26,.16); parvis(m,76,(.52,.50,.28)); b(m,0,0,0,56,4,7,BL); b(m,0,4,0,58,.5,9,T); baies(m,-24,24,6,1.,2.2,3.6)
    for x,r,h in((-28,8,5.6),(0,11,7.4),(28,8,5.6)): m.tour((x,0,0),[(0,r),(h,r)],O,"mat",O_,28,axe=(0,1,0)); m.tour((x,0,0),[(h-.3,r+1.6),(h+r*.62,.2)],O,"mat",T,28,axe=(0,1,0)); [m.boite((x+(r+.02)*np.sin(a),h*.5,(r+.02)*np.cos(a)),(2.2,2.6,.3) if abs(a)<.3 else (1.7,2.4,1.),O,"verre",VR) for a in(-.7,0,.7)]
    sort("aero_bunia",corps=m)
def petit(nom,l,h,mur,toit,forme,sol_,tr):  # les petites pistes, chacune ses couleurs, son toit et son auvent
    m=M(); parvis(m,l+10,sol_); sol(m,-l/2,l/2,8,28,.1,GR); b(m,0,0,0,l,1.,13,tr); b(m,0,1.,0,l,h-1,13,mur)
    if forme=="pans": pans(m,0,h,0,l,13,3.6,toit)
    elif forme=="voute": voute(m,0,h,0,l,13,4.2,toit)
    else: plaque(m,[(-l/2-1.5,h+.4,9),(l/2+1.5,h+.4,9),(l/2+1.5,h+3.4,-8),(-l/2-1.5,h+3.4,-8)],.4,"mat",toit); b(m,0,h,-6,l,2.8,.4,mur)
    baies(m,-l/2+3,l/2-3,4.2,1.4,2.2,6.6,VR,tr); b(m,0,3.7,9.4,l*.35,.4,6,toit); [b(m,s*l*.16,0,12,.6,3.7,.6,tr) for s in(1,-1)]; b(m,l/2-4,h,0,5,4.4,5,mur); b(m,l/2-4,h+1.6,0,5.3,1.8,5.3,VR,"verre"); b(m,l/2-4,h+4.4,0,6.2,.4,6.2,toit); sort(nom,corps=m)
def aero_kalemie(): petit("aero_kalemie",54,5.6,(.80,.88,.92),(.18,.40,.62),"voute",(.78,.70,.50),(.30,.48,.62))
def aero_kindu(): petit("aero_kindu",44,5.,(.90,.86,.70),(.55,.30,.16),"pans",(.42,.50,.26),(.45,.30,.20))
def aero_gemena(): petit("aero_gemena",40,4.8,(.88,.72,.58),(.30,.52,.36),"pente",(.64,.34,.22),(.36,.24,.16))
def aero_kikwit(): petit("aero_kikwit",48,5.2,(.94,.92,.84),(.74,.22,.18),"pans",(.72,.56,.34),(.74,.22,.18))
def aero_likasi(): petit("aero_likasi",50,6.,(.70,.42,.30),(.72,.73,.74),"pente",(.60,.34,.26),(.88,.86,.80))
# ce qui entoure les aéroports
def bat_bureaux():
    m=M(); b(m,0,0,0,26,14,13,BL); [b(m,0,.9+i*3.4,6.55,24.5,1.9,.2,VR,"verre") for i in range(4)]; [b(m,x,0,6.75,.45,14,.5,(.80,.78,.72)) for x in np.arange(-12.6,13,4.2)]; b(m,0,14,0,27,.7,14,(.62,.60,.56)); b(m,-6,14.7,-1,4,2,4,(.7,.7,.7)); b(m,6,14.7,-2,3,1.4,3,(.6,.6,.62)); b(m,0,2.9,8.2,7,.35,3.4,(.12,.30,.56)); sort("bat_bureaux",corps=m)
def bat_regie():
    m=M(); C=(.36,.52,.62); b(m,0,0,0,32,7.4,11,(.90,.86,.76)); b(m,0,7.4,0,33.5,.6,12.5,C); baies(m,-13.5,13.5,3.8,.9,1.9,5.6); baies(m,-13.5,13.5,3.8,4.4,1.8,5.6); b(m,0,3.3,6.9,33,.3,2.6,C); [b(m,x,0,8,.35,7.4,.35,C) for x in np.arange(-16,17,8.)]; [m.boite((x,1.,5.8),(1.1,.8,.6),O,"mat",(.85,.85,.85)) for x in(-11.6,3.6)]; sort("bat_regie",corps=m)
def bat_hangar():
    m=M(); T=(.66,.69,.72); voute(m,0,6.5,0,44,36,9,T,18); [b(m,0,0,z,44,6.5,.5,(.56,.60,.64)) for z in(-18,18)]; b(m,-22,0,0,.5,6.5,36,(.56,.60,.64)); [b(m,x,.2,18.3,7.4,6.1,.3,(.20,.38,.56)) for x in np.arange(-16,17,8.)]; sort("bat_hangar",corps=m)
def bat_fret():
    m=M(); b(m,0,0,0,40,7,18,(.76,.74,.70)); pans(m,0,7,0,40,18,2.6,(.50,.52,.54)); [b(m,x,.2,9.1,5,4.4,.25,(.86,.50,.14)) for x in(-15,-7.5,0,7.5,15)]; [b(m,x,0,12+dz,2.4,2.4,6,c) for x,dz,c in((-19,0,(.64,.16,.14)),(-16,0,(.14,.34,.58)),(19,1,(.18,.46,.28)))]; b(m,-19,2.4,12,2.4,2.4,6,(.80,.60,.16)); sort("bat_fret",corps=m)
def bat_caserne():
    m=M(); R_=(.70,.18,.14); b(m,0,0,0,26,6,14,BL); b(m,0,6,0,27,.6,15,R_); [b(m,x,.1,7.1,5.2,4.4,.25,R_) for x in(-8.6,-2.6,3.4)]; b(m,10.4,0,3,4.4,12,4.4,BL); b(m,10.4,12,3,5.2,.5,5.2,R_); b(m,10.4,8.6,5.3,2.4,2,.15,VR,"verre"); sort("bat_caserne",corps=m)
TOUT=[k for k in list(globals()) if k.startswith(("aero_","bat_"))]
for n in _a[2:] or TOUT: globals()[n]()
