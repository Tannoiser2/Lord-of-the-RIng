"""Ritaglia dal modulo TTS segnalini, tessere Caccia, dadi, dorsi e pedine per l'interfaccia."""
import sys;sys.path.insert(0,'/home/claude/work')
from gett import O,H,B,loc
import numpy as np,json,os
from PIL import Image,ImageDraw,ImageFilter
A='/home/claude/lord-of-the-ring/assets/'
for d in('segnalini','dadi','pedine','dorsi','tavolo'):os.makedirs(A+d,exist_ok=True)
def facce(f):
    im=Image.open(f).convert('RGB').resize((512,512));a=np.asarray(im).astype(int)
    m=(a.max(2)-a.min(2)>28)|(a.sum(2)<560);out=[]
    for x0,x1 in((0,254),(258,512)):
        s=m[:,x0:x1];ys=np.where(s.mean(1)>.35)[0];xs=np.where(s[ys[0]:ys[-1]].mean(0)>.35)[0]
        out.append(im.crop((x0+xs[0]+2,ys[0]+2,x0+xs[-1]-1,ys[-1]-1)).resize((192,192),Image.LANCZOS))
    return out
def tondo(im,r=22):
    m=Image.new('L',(im.width*3,im.height*3),0);ImageDraw.Draw(m).rounded_rectangle((3,3,im.width*3-4,im.height*3-4),r*3,fill=255)
    im=im.convert('RGBA');im.putalpha(m.resize(im.size,Image.LANCZOS));return im
S=lambda im,n,q=90:im.save(A+n+'.webp','WEBP',quality=q,method=5)
for n,k in dict(sauron='Sauron',isengard='Isengard',sudest='Southrons & Easterlings',gondor='Gondor',rohan='Rohan',elfi='Elves',nord='The North',nani='Dwarves').items():
    a,b=facce(O[k+' Political Counter']);S(tondo(a),f'segnalini/naz_{n}');S(tondo(b),f'segnalini/naz_{n}_pass')
a,b=facce(O['Fellowship Progress Counter']);S(tondo(a),'segnalini/nascosta');S(tondo(b),'segnalini/rivelata')
S(tondo(facce(O['Corruption Marker'])[0]),'segnalini/corruzione')
S(tondo(facce(O['Free Peoples Victory Point Marker'])[0]),'segnalini/pv_pl');S(tondo(facce(O['Shadow Victory Point Marker'])[0]),'segnalini/pv_om')
S(tondo(facce(O['Free Peoples Leading Player Counter'])[0]),'segnalini/capo_pl');S(tondo(facce(O['Shadow Leading Player Counter'])[0]),'segnalini/capo_om')
for i,k in enumerate(['Vilya','Nenya','Narya']):
    a,b=facce(O[f'Elven Ring ({k})']);S(tondo(a),f'segnalini/anello_{i}');S(tondo(b),f'segnalini/anello_om_{i}')
T={'2R':0,'1R':1,'O':2,'3':3,'2':6,'1':11,'0R':14,'mantelli':16,'corda':17,'smeagol_aiuta':18,'fiala':19,'daccelo':20,'avanti':21,'tana_shelob':22,'anello_mio':23}
W=Image.new('RGB',(16*110,460))
for i,(n,k) in enumerate(T.items()):
    a,b=facce(H[k]);b=b.rotate(-90);S(tondo(b),f'segnalini/t_{n}');W.paste(b.resize((106,106)),(i*110,0))
    if i==0:S(tondo(a),'segnalini/t_dorso')
# dadi
def faccia(f,cx,cy,w,dst):
    im=Image.open(f).convert('RGB');im=im.crop((cx-w,cy-w,cx+w,cy+w)).resize((160,160),Image.LANCZOS)
    im=tondo(im,26);d=ImageDraw.Draw(im);d.rounded_rectangle((2,2,157,157),24,outline=(255,255,255,70),width=3);S(im,'dadi/'+dst,92);return im
import glob
FP=[f for f in glob.glob('/home/claude/tts/Mods/Images/*') if '178405D49746' in f][0];OM=[f for f in glob.glob('/home/claude/tts/Mods/Images/*') if 'F2885D375A41' in f][0]
k=512/400;c=lambda *p:[int(v*k) for v in p]
D=[(FP,*c(466,68),76,'pl_p'),(FP,*c(736-0,66),68,'pl_v'),(FP,*c(467,202),76,'pl_r'),(FP,*c(600,204),76,'pl_re'),(FP,*c(736,204),70,'pl_w'),
(OM,*c(66,72),76,'om_o'),(OM,*c(201,70),76,'om_e'),(OM,*c(332,70),74,'om_p'),(OM,*c(66,204),76,'om_r'),(OM,*c(198,200),76,'om_re'),(OM,*c(336,201),68,'om_v')]
for i,(f,x,y,w,n) in enumerate(D):
    if n[:2]=='pl':x-=512
    im=faccia(f,x,y,w,n);W.paste(im.resize((130,130)),(i*140,115),im.resize((130,130)))
# dorsi
DD={'pl_s':'Free Peoples S','pl_p':'Free Peoples C','om_p':'Shadow Charact','om_s':'Shadow Strateg'}
for i,(n,k) in enumerate(DD.items()):
    u=[loc(u) for u,v in B.items() if v.startswith(k)][0];im=Image.open(u).convert('RGB').resize((906,1638)).crop((28,28,878,1610)).resize((280,521),Image.LANCZOS);S(tondo(im,16),'dorsi/'+n);W.paste(im.resize((110,205)),(i*120,250))
# pedine piatte
P=json.load(open('/home/claude/work/min.json'))['d2'];N={}
for n,k in dict(gondor='Gondor',rohan='Rohan',nani='Dwarf',elfi='Elf',nord='North',sauron='Sauron',isengard='Isengard',sudest='Southron/Easterling').items():
    for t,s in(('r','Regular'),('e','Elite'),('c','Leader')):
        if f'{k} {s}' in P:N[f'{n}_{t}']=f'{k} {s}'
N.update(nazgul='Nazg',compagnia='The Ring-bearers',gandalf='Gandalf the Grey',bianco='Gandalf the White',grampasso='Strider',aragorn='Aragorn',legolas='Legolas',gimli='Gimli',boromir='Boromir',merry='Meriadoc',pipino='Peregrin',gollum='Gollum',saruman='Saruman: Corrupted',re_stregone='The Witch-king: The Bl',bocca='The Mouth of Sauron: L',numenoreano='The Mouth of Sauron: B',balrog='Balrog',gothmog='Gothmog',elrond='Lord Elrond',galadriel='Lady Galadriel',barbalbero='Treebeard: Oldest',ent='The Ents of Fangorn',aquile_f='The Eagles of',ragni='The Broods',dunlandiani='The Hillmen',corsari='The Corsairs',morti='The Dead Men',re_angmar='The Witch-king: Chief',smeagol='Sm')
man=[]
for n,k in N.items():
    q=[x for x in P if x==k] or [x for x in P if x.startswith(k)]
    if n=='gollum':q=['Gollum'] if 'Gollum' in P else q
    if not q:man.append(n);continue
    im=Image.open(P[q[0]]).convert('RGBA');im=im.crop(im.getchannel('A').point(lambda v:255*(v>40)).getbbox());im.thumbnail((230,200),Image.LANCZOS);S(im,'pedine/'+n)
print('mancano',man,len(N))
L=Image.open([f for f in glob.glob('/home/claude/tts/Mods/Images/*') if '7FD9AECCFB41' in f][0]).convert('RGB').resize((1024,782));L.save(A+'tavolo/legno.webp',quality=82)
W.save('/home/claude/work/v.jpg')
# ---------- espansioni: dadi speciali (facce originali) e tessera Sméagol ----------
DS={'Vilya Action Die':('vilya',['ox','c','ex','r','c','v']),'Nenya Action Die':('nenya',['ox','c','px','r','c','v']),'Narya Action Die':('narya',['p','o','e','r','c','v']),
 'Balrog Die':('balrog',['ox','b','px','r','b','c']),'Gothmog Die':('gothmog',['ox','e','ex','r','r','c']),
 'Free Peoples Faction Die':('fazpl',['r','r','pr','gp','gp','gr']),'Shadow Faction Die':('fazom',['gr','o','w','pr','r','gp'])}
def speciali():
    for k,(n,ff) in DS.items():
        im=Image.open(O['('+k+')']).convert('RGB')
        for i,f in enumerate(ff):
            cx=(82,254,426)[i%3];cy=(90,256)[i//3]
            c=im.crop((cx-80,cy-80,cx+80,cy+80));c=tondo(c.resize((160,160)),26);d=ImageDraw.Draw(c)
            d.rounded_rectangle((2,2,157,157),24,outline=(255,255,255,90) if n[0] in 'bgf' else (90,90,110,160),width=3);S(c,f'dadi/{n}_{f}',92)
    im=Image.open(O['Sméagol Hunt Tile']).convert('RGB').crop((271,271,489,489)).rotate(-90);S(tondo(im.resize((192,192))),'segnalini/t_smeagol')
speciali()
for n,k in {'pl_f':'Free Peoples Faction','om_f':'Shadow Faction'}.items():
    u=[loc(u) for u,v in B.items() if v.startswith(k)]
    if u:im=Image.open(u[0]).convert('RGB').resize((906,1638)).crop((28,28,878,1610)).resize((280,521),Image.LANCZOS);S(tondo(im,16),'dorsi/'+n)
    else:print('manca dorso',n)
