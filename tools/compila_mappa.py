"""Compila data/mappa.json: regioni, confini attraversabili, sagome e punti d'appoggio delle pedine.
Parte dalla segmentazione del tabellone del modulo TTS (lab/full .npy) e dalla misura delle linee bianche."""
import json,sys,cv2,glob,numpy as np
W='/home/claude/work/'
R=json.load(open(W+'regioni.json'));names=R['names'];reg=R['reg'];full=np.load(W+'full.npy')
IT={"Andrast":"Andrast","Anfalas":"Anfalas","Angmar":"Angmar","Arnor":"Arnor","Ash Mountains":"Monti Cenere","Barad~Dur":"Barad-dûr","Bree":"Brea","Buchland":"Terra di Buck","Cardolan":"Cardolan","Carrock":"Carrock","Dagorlad":"Dagorlad","Dale":"Dale","Dead Marshes":"Paludi Morte","Dimrill Dale":"Valle dei Rivi Tenebrosi","Dol Amroth":"Dol Amroth","Dol Guldur":"Dol Guldur","Druadan Forest":"Foresta di Drúadan","Druwaith Iaur":"Drúwaith Iaur","Eagles' Eyrie":"Nido delle Aquile","East Harondor":"Harondor Orientale","East Rhun":"Rhûn Orientale","Eastemnet":"Estemnet","Eastern Brown Lands":"Terre Brune Orientali","Eastern Emyn Muil":"Emyn Muil Orientali","Eastern Mirkwood":"Bosco Atro Orientale","Edoras":"Edoras","Enedwaith":"Enedwaith","Erebor":"Erebor","Erech":"Erech","Ered Luin":"Ered Luin","Ettenmoors":"Erenbrulli","Evendim":"Evendim","Fangorn":"Fangorn","Far Harad":"Lontano Harad","Folde":"Folde","Fords of Bruinen":"Guado del Bruinen","Fords of Isen":"Guadi dell'Isen","Forlindon":"Forlindon","Gap of Rohan":"Breccia di Rohan","Gladden Fields":"Campi Iridati","Goblin's Gate":"Porta degli Orchi","Gorgoroth":"Gorgoroth","Grey Havens":"Porti Grigi","Harlindon":"Harlindon","Helm's Deep":"Fosso di Helm","High Pass":"Passo Alto","Hollin":"Agrifogliere","Iron Hills":"Colli Ferrosi","Khand":"Khand","Lamedon":"Lamedon","Lorien":"Lórien","Lossarnach":"Lossarnach","Minas Morgul":"Minas Morgul","Minas Tirith":"Minas Tirith","Minbiriath":"Minhiriath","Morannon":"Morannon","Moria":"Moria","Mount Gram":"Monte Gram","Mount Gundabad":"Monte Gundabad","Narrows of the Forest":"Strettoie della Foresta","Near Harad":"Vicino Harad","Noman-Lands":"Terre di Nessuno","North Anduin Vale":"Valle dell'Anduin Nord","North Downs":"Colli del Nord","North Dunland":"Dunland Settentrionale","North Ered Luin":"Ered Luin Settentrionale","North Ithilien":"Ithilien Settentrionale","North Rhun":"Rhûn Settentrionale","Northern Dorwinion":"Dorwinion Settentrionale","Northern Mirkwood":"Bosco Atro Settentrionale","Northern Rhovanion":"Rhovanion Settentrionale","Nurn":"Nurn","Old Ford":"Vecchio Guado","Old Forest":"Vecchia Foresta","Old Forest Road":"Vecchia Via della Foresta","Orthanc":"Orthanc","Osgiliath":"Osgiliath","Parth Celebrant":"Parth Celebrant","Pelargir":"Pelargir","Rhosgobel":"Rhosgobel","Rivendell":"Gran Burrone","South Andium Vale":"Valle dell'Anduin Sud","South Downs":"Colli del Sud","South Dunland":"Dunland Meridionale","South Ered Luin":"Ered Luin Meridionale","South Ithilien":"Ithilien Meridionale","South Rhun":"Rhûn Meridionale","Southern Dorwinion":"Dorwinion Meridionale","Southern Murkwood":"Bosco Atro Meridionale","Southern Rhovanion":"Rhovanion Meridionale","Tharbad":"Tharbad","The Shire":"La Contea","Tower Hills":"Colli Torrioni","Trollshaws":"Boschi dei Troll","Umbar":"Umbar","Vale of the Carnen":"Valle del Carnen","Vale of the Celduin":"Valle del Celduin","Weather Hills":"Colli Vento","West Harondor":"Harondor Occidentale","Westemnet":"Ovestemnet","Western Brown Lands":"Terre Brune Occidentali","Western Emyn Muil":"Emyn Muil Occidentali","Western Mirkwood":"Bosco Atro Occidentale","Withered Heath":"Brughiera Arida","Woodland Realm":"Reame Boscoso"}
def slug(n):
    n={"Buchland":"Buckland","Southern Murkwood":"Southern Mirkwood","South Andium Vale":"South Anduin Vale","Minbiriath":"Minhiriath","Barad~Dur":"Barad-dur"}.get(n,n)
    return n.lower().replace("the ","",1 if n.startswith("The ") else 0).replace("'","").replace("-"," ").replace(" ","_")
NAZ={"Dwarves":"nani","Elves":"elfi","Gondor":"gondor","North":"nord","Rohan":"rohan","Isengard":"isengard","Sauron":"sauron","Southron/Easterling":"sudest","":""}
INS={"":"","Town":"villaggio","City":"citta","Stronghold":"roccaforte","Fortification":"fortificazione"}
B=json.load(open(W+'bianchi.json'))
chiusi={"High Pass/Hollin","Gorgoroth/South Rhun","Grey Havens/North Ered Luin","Evendim/Grey Havens","North Downs/The Shire","Osgiliath/Western Emyn Muil"}
aperti=[("Grey Havens","Harlindon"),("Dagorlad","Morannon"),("Ered Luin","Evendim"),("Ered Luin","Tower Hills"),("Dead Marshes","Druadan Forest"),("Buchland","Evendim"),("Pelargir","West Harondor")]
E=set()
for a,b,k,n in B:
    a,b=sorted((a,b))
    if k/n>=.30 and f'{a}/{b}' not in chiusi: E.add((a,b))
E|={tuple(sorted(x)) for x in aperti}
# riquadro del tabellone nella foto intera (8192x4840), qui a meta' scala
X0,Y0,X1,Y1=647/2,47/2,7494/2,4752/2;L=4096;sc=L/(X1-X0)
costa=["forlindon","north_ered_luin","grey_havens","harlindon","south_ered_luin","minhiriath","enedwaith","druwaith_iaur","andrast","anfalas","dol_amroth","lamedon","pelargir","west_harondor","umbar"]
im=cv2.resize(cv2.imread(glob.glob('/home/claude/tts/Mods/Images/*9D39D5052DD6.png')[0]),(full.shape[1],full.shape[0]),interpolation=cv2.INTER_AREA)
out={}
for i,n in enumerate(names):
    r=reg[n];m=(full==i+1).astype(np.uint8);m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((5,5),np.uint8))
    # pannelli stampati sopra la mappa: fuori dalle zone utili
    ut=m.copy()
    for x,y,x1,y1 in((960,20,1500,82),(1512,20,1590,236),(1598,20,1740,236),(1650,378,1740,740),(1500,905,1740,1105),(1284,1035,1490,1100)):
        f=4096/1900; ut[int(y*f):int(y1*f),int(x*f):int(x1*f)]=0
    cs,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE);c=max(cs,key=cv2.contourArea)
    c=cv2.approxPolyDP(c,2.0,True)[:,0,:]
    # icona dell'insediamento: rombo/riquadro colorato vicino al nome -> si cerca il verde acqua o il rosso acceso
    d=cv2.distanceTransform(ut,cv2.DIST_L2,5);_,rm,_,p=cv2.minMaxLoc(d)
    hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV) if i==0 else hsv
    ic=None
    if r['ins'] or n=='Woodland Realm':
        h,s,v=hsv[...,0],hsv[...,1],hsv[...,2]
        q=((h>88)&(h<104)&(s>110)&(v>90)) if r['lato']=='FreePeoples' and r['ins']!='Fortification' else ((((h<9)|(h>174))&(s>165)&(v>110)) if r['ins']!='Fortification' else ((s<45)&(v>165)))
        q=(q&(cv2.erode(m,np.ones((9,9),np.uint8))>0)).astype(np.uint8);q=cv2.morphologyEx(q,cv2.MORPH_CLOSE,np.ones((15,15),np.uint8))
        nn,cc,st,ce=cv2.connectedComponentsWithStats(q)
        if nn>1:
            k=1+st[1:,4].argmax();x,y,w,h_=st[k,:4];ic=[(x-X0)*sc,(y-Y0)*sc,w*sc,h_*sc]
            z=ut.copy();cv2.rectangle(z,(x-4,y-4),(x+w+4,y+h_+22),0,-1);d=cv2.distanceTransform(z,cv2.DIST_L2,5);_,rm,_,p=cv2.minMaxLoc(d)
    P=lambda x,y:[round((x-X0)*sc,1),round((y-Y0)*sc,1)]
    naz=NAZ[r['naz']] if n!='Southern Murkwood' else 'sauron'
    ins='roccaforte' if n=='Woodland Realm' else INS[r['ins']]
    out[slug(n)]=dict(nome=IT[n],en=n.replace('~','-'),naz=naz,ins=ins,pv=0 if ins in('villaggio','fortificazione','') else r['p'],lato={'FreePeoples':'pl','Shadow':'om'}.get(r['lato'],'') if ins not in('','fortificazione') else '',
      inizio=r['start'],vicini=[],c=P(*p),r=round(rm*sc,1),icona=[round(v,1) for v in ic] if ic else None,sagoma=[P(int(x),int(y)) for x,y in c],costa=slug(n) in costa)
for a,b in E: out[slug(a)]['vicini'].append(slug(b));out[slug(b)]['vicini'].append(slug(a))
# ritocchi a mano: icone coperte dai bordi colorati, punti d'appoggio, valore degli insediamenti (citta' 1, roccaforte 2)
F=4096/1966
for k,ic in dict(erebor=(1437,98,50,54),iron_hills=(1566,112,32,30),carrock=(1181,175,30,31),dol_amroth=(1037,1015,55,55),morannon=(1517,802,55,55),dale=(1428,240,72,48)).items(): out[k]['icona']=[round(v*F,1) for v in ic]
for k,(x,y,r) in dict(gorgoroth=(1800,985,60),erebor=(1420,180,36),dol_amroth=(1062,1135,34),morannon=(1545,775+110,30)).items(): out[k]['c']=[round(x*F,1),round(y*F,1)];out[k]['r']=round(r*F,1)
# insediamenti e schieramento dal regolamento (pagine 9, 16 e 17): [regolari, elite, capitani o Nazgul]
for v in out.values(): v['inizio']=[0,0,0]; v['ins']=v['lato']=''
INI=dict(nani=dict(erebor='r 1 2 1',ered_luin='v 1 0 0',iron_hills='v 1 0 0'),elfi=dict(grey_havens='r 1 1 1',rivendell='r 0 2 1',woodland_realm='r 1 1 1',lorien='r 1 2 1'),
 gondor=dict(minas_tirith='r 3 1 1',dol_amroth='r 3 0 0',osgiliath='f 2 0 0',pelargir='c 1 0 0',lamedon='v 0 0 0',lossarnach='v 0 0 0'),nord=dict(bree='v 1 0 0',carrock='v 1 0 0',dale='c 1 0 1',north_downs='- 0 1 0',shire='c 1 0 0'),
 rohan=dict(edoras='c 1 1 0',fords_of_isen='f 2 0 1',helms_deep='r 1 0 0',westemnet='v 0 0 0',folde='v 0 0 0'),isengard=dict(orthanc='r 4 1 0',north_dunland='v 1 0 0',south_dunland='v 1 0 0'),
 sauron=dict(barad_dur='r 4 1 1',dol_guldur='r 5 1 1',gorgoroth='- 3 0 0',minas_morgul='r 5 0 1',moria='r 2 0 0',mount_gundabad='r 2 0 0',nurn='v 2 0 0',morannon='r 5 0 1',angmar='c 0 0 0'),
 sudest=dict(far_harad='c 3 1 0',near_harad='v 3 1 0',north_rhun='v 2 0 0',south_rhun='v 3 1 0',umbar='r 3 0 0'))
for naz,D in INI.items():
    for k,t in D.items():
        a=t.split();v=out[k];v['ins']={'r':'roccaforte','c':'citta','v':'villaggio','f':'fortificazione','-':''}[a[0]];v['inizio']=[int(x) for x in a[1:]]
        if k!='osgiliath': v['naz']=naz
        if a[0] in 'rcv': v['lato']='pl' if naz in('nani','elfi','gondor','nord','rohan') else 'om'
out['osgiliath']['naz']='';
for v in out.values(): v['pv']={'citta':1,'roccaforte':2}.get(v['ins'],0)
for v in out.values(): v['vicini'].sort()
json.dump(dict(larghezza=L,altezza=round((Y1-Y0)*sc),regioni=out),open('data/mappa.json','w'),ensure_ascii=False,separators=(',',':'))
print(len(out),len(E),round((Y1-Y0)*sc),'pv pl',sum(v['pv'] for v in out.values() if v['lato']=='pl'),'pv om',sum(v['pv'] for v in out.values() if v['lato']=='om'))
print('senza icona',[k for k,v in out.items() if v['ins'] and not v['icona']]); print({k:len(v['vicini']) for k,v in out.items() if len(v['vicini'])<3})
print(min((v['r'],k) for k,v in out.items()))
