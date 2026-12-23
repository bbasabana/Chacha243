import sys; from extrait import *; import extrait; import numpy as np
QUOI=set(sys.argv[2:]); veut=lambda n:not QUOI or n in QUOI
import kinshasa as K, avion as A, helico as H, ville as Vi
from forme import T,Rx,Ry,Rz
if veut("avion"):
    Q.update(rev=36,tube=7,v=1.); sc=Sc_(); b,f,E=A.avion(sc,train=False); ecrire(sc,b,"avion"); ecrire(sc,f,"soufflante")
    sc=Sc_(); 
    b0,_,_=A.avion(sc,train=True); n=len(sc.parts[0]); s2=Sc_(); 
    # le train seul : ce que l'avion « train sorti » a de plus
    s3=Sc_(); c,_,_=A.avion(s3,train=False); k=len(s3.parts[c]); sc.parts.append(sc.parts[b0][k:]); ecrire(sc,len(sc.parts)-1,"train")
if veut("helico"): Q.update(rev=24,tube=6,v=1.); sc=Sc_(); c,r,t=H.helico(sc); [ecrire(sc,i,n) for i,n in((c,"helico"),(r,"rotor"),(t,"rotor_queue"))]
if veut("parc"): Q.update(rev=16,tube=5,cyl=10,v=1.25); sc=Sc_(); [ecrire(sc,i,"v_"+n) for n,i in K.parc(sc).items()]
if veut("rue"):
    Q.update(rev=12,tube=5,cyl=8,v=1.4); sc=Sc_(); Bl=sc.mat((.62,.63,.64),.5); Lu=sc.mat((.9,.9,.85),.3,emis=(2,1.9,1.6)); ecrire(sc,K.lampe(sc,Bl,Lu),"lampadaire"); ecrire(sc,K.robot(sc),"robot"); ecrire(sc,K.lumumba(sc),"lumumba"); ecrire(sc,K.echangeur(sc),"echangeur"); ecrire(sc,K.passerelle(sc),"passerelle"); [ecrire(sc,K.parasol(sc,c),"parasol%d"%i) for i,c in enumerate(((.62,.03,.03),(.04,.18,.55),(.80,.50,.02)))]
    s=K.separateur(sc,0,38,0.); sc.parts.append(s); ecrire(sc,len(sc.parts)-1,"separateur")
if veut("bat"):
    Q.update(rev=10,tube=4,cyl=8,v=1.6); sc=Sc_(); B=K.Bat(sc)
    for n,f in(("loggias",lambda:B.loggias(34,8,17,B.saumon,1)),("loggias2",lambda:B.loggias(28,6,16,B.ocre,2)),("brise",lambda:B.brise(36,7,16,B.creme,3)),("brise2",lambda:B.brise(30,5,15,B.blanc,4)),("ivoire",lambda:B.ivoire()),("bleue",lambda:B.bleue()),("verre",lambda:B.verre()),("chantier",lambda:B.chantier()),("bout1",lambda:B.boutiques(24,1)),("bout2",lambda:B.boutiques(20,2)),("bout3",lambda:B.boutiques(26,3)),("panneau",lambda:B.panneau())): ecrire(sc,f(),"b_"+n)
