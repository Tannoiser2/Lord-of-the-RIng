"""Ridisegna le carte in italiano sulla grafica originale: sfondo ripulito dal testo inglese, cornice, simboli e ritratti del gioco."""
import json,re,sys,os
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
W='/home/claude/work/';R='/home/claude/lord-of-the-ring/'
F=json.load(open(W+'file_carte.json'));C=json.load(open(R+'data/carte.json'))
lista=lambda x:x if isinstance(x,list) else list(x.values())
FT=R+'assets/font/'
_f={}
def font(n,s):
    k=(n,s)
    if k not in _f:_f[k]=ImageFont.truetype(FT+{'t':'AlegreyaSansSC-Black','s':'AlegreyaSansSC-Medium','r':'Cardo-Regular','b':'Cardo-Bold','i':'Cardo-Italic'}[n]+'.ttf',s)
    return _f[k]
def carica(i):return Image.open(W+'carte/'+F[i]).convert('RGB').resize((906,1638))
def parole(t):
    out=[];st='r'
    for p in re.split(r'(\[/?[bi]\])',t):
        if p in('[b]','[i]'):st=p[1]
        elif p in('[/b]','[/i]'):st='r'
        else:
            for w in p.split():out.append((w,st))
    return out
def impagina(blocchi,s,larg,y0,lh=1.13,par=.32):
    """blocchi: [(testo,stile)]; larg(y)->(x0,x1). Restituisce righe [(y,x0,x1,[(parola,stile)])] e y finale"""
    righe=[];y=y0
    for t,base in blocchi:
        for cap in t.split('\n'):
            if not cap.strip():continue
            pp=[(w,base if st=='r' else st) for w,st in parole(cap)];riga=[];x0,x1=larg(y)
            sp=font('r',s).getlength(' ')
            wd=0
            for w,st in pp:
                l=font(st,s).getlength(w)
                if riga and wd+sp+l>x1-x0:
                    righe.append((y,x0,x1,riga));y+=int(s*lh);x0,x1=larg(y);riga=[];wd=0
                wd+=l+(sp if riga else 0);riga.append((w,st))
            righe.append((y,x0,x1,riga));y+=int(s*lh)+int(s*par)
    return righe,y-int(s*par)
def scrivi(d,righe,s,al='l',col=(12,12,14)):
    sp=font('r',s).getlength(' ')
    for y,x0,x1,r in righe:
        tot=sum(font(st,s).getlength(w) for w,st in r)+sp*(len(r)-1)
        x=x0 if al=='l' else x1-tot
        for w,st in r:
            d.text((x,y+s),w,font=font(st,s),fill=col,anchor='ls');x+=font(st,s).getlength(w)+sp
def titolo(d,t,cx,y,larg,s=60,al='c',maxr=3):
    while True:
        f=font('t',s);righe=[];cur=''
        for w in t.split():
            if cur and f.getlength(cur+' '+w)>larg:righe.append(cur);cur=w
            else:cur=(cur+' '+w).strip()
        righe.append(cur)
        if len(righe)<=maxr and max(f.getlength(r) for r in righe)<=larg:break
        s-=2
    for i,r in enumerate(righe):
        d.text((cx,y+s*.8+i*s*.88),r,font=f,fill=(10,10,12),anchor={'c':'ms','r':'rs','l':'ls'}[al])
    return y+int(len(righe)*s*.88)+4
def salva(im,dst):
    im=im.crop((28,28,878,1610));m=Image.new('L',im.size,0);ImageDraw.Draw(m).rounded_rectangle((2,2,im.width-3,im.height-3),34,fill=255)
    im=im.convert('RGBA');im.putalpha(m);im.resize((560,1042),Image.LANCZOS).save(dst,'WEBP',quality=88,method=5)
SF={}
def sfondi():
    cc=lista(C['carte'])
    for k in('pl_p','pl_s','om_p','om_s'):
        im=cv2.imread(W+f'sf_{k}.png')
        # tracce di emblemi e righe
        m=np.zeros(im.shape[:2],np.uint8)
        a=im[740:1190,118:260].copy();b=im[740:1190,300:442]
        w=np.clip(np.minimum(np.arange(142),141-np.arange(142))/14,0,1)[None,:,None]
        if k[0]=='o':w[:,:]=np.clip((141-np.arange(142))/14,0,1)[None,:,None]
        im[740:1190,118:260]=(a*(1-w)+b*w).astype('uint8')
        for y in range(860,1100):
            r=im[y,300:780].astype(int).mean();q=(im[y-4,300:780].astype(int).mean()+im[y+4,300:780].astype(int).mean())/2
            if r-q>1.2:m[y-1:y+2,190:786]=1
        m[1470:1512,120:170]=1; m[1555:1592,780:868]=1
        im=cv2.inpaint(im,m,5,cv2.INPAINT_TELEA)
        SF[k]=Image.fromarray(cv2.cvtColor(im,cv2.COLOR_BGR2RGB))
def emblema(lato):
    src=carica('mantelli' if lato=='pl' else 'tana_shelob')
    box=(100,905,262,1075) if lato=='pl' else (100,915,262,1165)
    return src.crop(box),box
EM={}
TESS={'mantelli','corda','fiala','smeagol_aiuta','tana_shelob','anello_mio','avanti','daccelo'}
def evento(c):
    l=c['mazzo'][:2];im=SF[c['mazzo']].copy();org=carica(c['id'])
    # simbolo del dado Azione della carta
    im.paste(org.crop((672,98,806,290 if l=='om' else 246)),(672,98))
    tess=c['id'] in TESS
    cb=C['battaglia'][c['cb']] if c['cb'] else None
    d=ImageDraw.Draw(im)
    yt=titolo(d,c['nome'],452,128,400,58)
    y0=max(yt+34,300)
    if cb is None:
        for s in range(46,25,-1):
            r1,y1=impagina([(c['cond'],'b')]*(c['cond']!='')+[(c['testo'],'r')],s,lambda y:(132,778),y0)
            if y1<1450:break
        scrivi(d,r1,s);return im,s
    for s in range(42,25,-1):
        r1,y1=impagina([(c['cond'],'b')]*(c['cond']!='')+[(c['testo'],'r')],s,lambda y:(132,778),y0)
        if tess:y1+=250
        # blocco battaglia
        ff=ImageDraw.Draw(Image.new('RGB',(10,10)))
        yb=titolo(ff,cb['nome'],778,0,500,54,'r',2)
        r2,y2=impagina([(cb['cond'],'b')]*(cb['cond']!='')+[(cb['testo'],'r')],s,lambda y:(250 if y<130 else 186,778),yb+12)
        if y1+66+22+y2<=1508:break
    div=int(min(max(y1+66,min(1000,1508-22-y2)),1508-22-y2))
    e,box=EM[l];off=div-(1000 if l=='pl' else 1003)
    me=Image.new('L',e.size,255)
    if l=='om':ImageDraw.Draw(me).polygon([(115,250),(115,150),(135,118),(170,118),(170,250)],fill=0)
    im.paste(e,(box[0],box[1]+off),me)
    d.line((262,div,790,div),fill=(70,88,96) if l=='pl' else (92,58,34),width=3);d.line((262,div+3,790,div+3),fill=(200,212,216) if l=='pl' else (214,160,120),width=2)
    scrivi(d,r1,s)
    if tess:
        t=org.crop((330,682,578,930));im.paste(t,(329,max(int(y1)-245,y0)))
    titolo(d,cb['nome'],778,div+22,500,54,'r',2)
    r2=[(y+div+22,a,b,r) for y,a,b,r in r2];scrivi(d,r2,s,'r')
    d.text((134,1508),str(cb['ini']),font=font('b',44),fill=(10,10,12),anchor='ls')
    d.text((858,1590),{'base':'','lome':'LM ','wome':'WM '}[c['set']]+f"{c['num']}/24",font=font('s',26),fill=(235,235,230),anchor='rs')
    return im,s
# resti di testo inglese che la maschera automatica non prende
EXTRA={'barbalbero':[(640,745,795,895),(560,1315,795,1455)],'elrond':[(655,845,775,915),(605,1375,645,1415)],'galadriel':[(628,850,668,892)],'smeagol':[(600,1300,775,1445)],
'numenoreano':[(648,650,692,702),(642,865,708,912),(676,1305,716,1345)],'re_angmar':[(655,880,705,915),(650,1305,694,1345)]}
def personaggio(p):
    im=carica(p['id']);a=cv2.cvtColor(np.array(im),cv2.COLOR_RGB2BGR);g=cv2.cvtColor(a,cv2.COLOR_BGR2GRAY)
    l=p['lato'];z=np.zeros(g.shape,np.uint8)
    icone=p['id']!='gollum'
    xr=(664 if l=='pl' else 658) if icone else 790
    guida=p['id'] in('gandalf','grampasso','merry','pipino','gandalf_narya','smeagol');nar=p['id']=='gandalf_narya';sm=p['id']=='smeagol'
    fine=700 if not p['dado'] and p['set']=='base' or sm else 900
    if l=='pl':
        z[110:235,268:792]=1
        z[270:fine,122:xr]=1;z[fine:1500,122:786]=1
        if guida:z[400:560,105:250]=0;z[(725 if nar else 664):(762 if nar else 694),100:800]=1 if sm else 0
    else:
        z[110:226,262:792]=1;z[222:255,258:xr]=1;z[255:330,215:xr]=1;z[330:900,122:xr]=1;z[900:1500,122:786]=1
        for y in range(230,900):z[y,xr:]=0
    yy,xx=np.mgrid[0:1638,0:906];z[(abs(xx-695)+abs(yy-1436))<118]=0;z[1400:,730:]=0
    if not guida:pass
    med=cv2.medianBlur(a,51);med[100:232]=cv2.medianBlur(a,151)[100:232];dif=(cv2.cvtColor(med,cv2.COLOR_BGR2GRAY).astype(int)-g)
    m=((dif>16)&(z==1)).astype(np.uint8);m=cv2.dilate(m,np.ones((9,9),np.uint8))&cv2.dilate(z,np.ones((5,5),np.uint8))
    n=cv2.imread(W+f"sf_{l}_p.png")
    for x0,y0,x1,y1 in EXTRA.get(p['id'],[]):m[y0:y1,x0:x1]=1
    # il testo tolto lascia il posto alla stessa trama delle carte Evento, adattata al tono della carta
    zz=(z==1);fon=n.astype(float);bl=cv2.GaussianBlur(np.where(m[...,None]>0,med,a).astype(np.float32),(0,0),25);bn=cv2.GaussianBlur(cv2.medianBlur(n,31).astype(np.float32),(0,0),25)
    b=np.clip(fon-bn+bl,0,255)
    if l=='pl' or True:
        b=cv2.inpaint(a,m,7,cv2.INPAINT_TELEA).astype(float)*.55+np.clip(b,0,255)*.45
    mm=cv2.GaussianBlur(m.astype(np.float32),(0,0),1.6)[...,None];mm=np.clip(mm*1.6,0,1)
    a=(a*(1-mm)+b*mm).astype(np.uint8)
    im=Image.fromarray(cv2.cvtColor(a,cv2.COLOR_BGR2RGB));d=ImageDraw.Draw(im)
    x0=276 if l=='pl' else 300
    s=58
    while font('t',s).getlength(p['nome'])>782-x0:s-=1
    d.text((x0,168),p['nome'],font=font('t',s),fill=(10,10,12),anchor='ls')
    s=42
    while font('s',s).getlength(p['sotto'])>782-x0:s-=1
    d.text((x0,214),p['sotto'],font=font('s',s),fill=(10,10,12),anchor='ls')
    def larg(y):
        x1=(640 if l=='pl' else 620) if icone and y<(fine+10) else 772
        if y>1310:x1=min(x1,600)
        x=132
        if guida and 370<y<560:x=258
        if l=='om' and y<330:x=236 if y>270 else 262
        return x,x1
    for s in range(42,23,-1):
        if guida and not sm:
            t=p['testo'].split('\n');r1,y1=impagina([(t[0],'r')],s,larg,278);r2,y2=impagina([('\n'.join(t[1:]),'r')],s,larg,775 if nar else 708,par=.7)
            if y1<(728 if nar else 668) and y2<1500:r1+=r2;break
        else:
            r1,y1=impagina([(p['cond'],'b')]*(p['cond']!='')+[(p['testo'],'r')],s,larg,262 if l=='om' else 278,par=.6)
            if y1<1500:break
    scrivi(d,r1,s);return im,s
# altezza a cui finisce il testo inglese sulle carte Fazione
FINE=dict(terrore_morti=715,re_morti=740,alte_arie=845,vento_raduna=880,foresta_sorge=625,sventura=730,unione_forze=735,caso_previsione=690,servono_ali=725,piombarono=880,
portati_lontano=705,piu_vento=740,lunghe_file=835,marcia_ent=730,padri_alberi=840,saruman_vicino=895,ent_destano=675,porta_oscura=760,pietra_erech=870,sentieri_morti=880,spettri_paura=840,
volonta_malizia=490,servi_sauron=685,enormi=920,arti_shelob=690,cose_malvagie=890,prole=630,figli_ungoliant=905,navi_pescaggio=840,grande_flotta=580,vele_nere=1005,armati_saruman=965,
selvaggi=630,morte_forgoil=690,popolo_feroce=865,rapidita_orribile=815,vecchio_odio=905,tele_ombra=905,ultimo_colpo=795,portati_vento=840)
def fazione(c):
    im=carica(c['id']);a=cv2.cvtColor(np.array(im),cv2.COLOR_RGB2BGR);g=cv2.cvtColor(a,cv2.COLOR_BGR2GRAY)
    l='om' if c['mazzo'].startswith('om') or c['mazzo']=='cb_om' else 'pl';ch=c['mazzo'].startswith('cb');z=np.zeros(g.shape,np.uint8)
    f=FINE[c['id']]
    if ch:z[104:300,(262 if l=='pl' else 262):792]=1;z[255:f,186:792]=1;z[300:f,122:792]=1
    else:z[104:290,250:668]=1;z[288:f,122:790]=1
    med=cv2.medianBlur(a,61);dif=cv2.cvtColor(med,cv2.COLOR_BGR2GRAY).astype(int)-g
    m=((dif>13)&(z==1)).astype(np.uint8);m=cv2.dilate(m,np.ones((9,9),np.uint8))&cv2.dilate(z,np.ones((3,3),np.uint8))
    n=cv2.imread(W+f"sf_{l}_p.png").astype(float);bl=cv2.GaussianBlur(np.where(m[...,None]>0,med,a).astype(np.float32),(0,0),22);bn=cv2.GaussianBlur(cv2.medianBlur(n.astype(np.uint8),31).astype(np.float32),(0,0),22)
    b=cv2.inpaint(a,m,7,cv2.INPAINT_TELEA).astype(float)*.55+np.clip(n-bn+bl,0,255)*.45
    mm=np.clip(cv2.GaussianBlur(m.astype(np.float32),(0,0),1.6)[...,None]*1.6,0,1)
    im=Image.fromarray(cv2.cvtColor((a*(1-mm)+b*mm).astype(np.uint8),cv2.COLOR_BGR2RGB));d=ImageDraw.Draw(im)
    lim=max(f+40,900) if c['id']!='arti_shelob' else 700
    if ch:
        yt=titolo(d,c['nome'],780,128,500,58,'r',2);y0=yt+16
        for s in range(42,23,-1):
            r1,y1=impagina([(c['cond'],'b')]+[(c['testo'],'r')],s,lambda y:((262 if y<300 else 132),780),y0)
            if y1<lim:break
        scrivi(d,r1,s,'r')
    else:
        yt=titolo(d,c['nome'],459,122,400,58);y0=max(yt+26,296)
        for s in range(42,23,-1):
            r1,y1=impagina([(c['cond'],'b')]*(c['cond']!='')+[(c['testo'],'r')],s,lambda y:(132,778),y0)
            if y1<lim:break
        scrivi(d,r1,s)
    return im,s
if __name__=='__main__':
    sfondi();EM.update(pl=emblema('pl'),om=emblema('om'));O=R+'assets/carte/';solo=sys.argv[1:];pic=[]
    for c in lista(C['carte']):
        if solo and c['id'] not in solo:continue
        im,s=(fazione if c.get('faz') is not None else evento)(c);salva(im,O+c['id']+'.webp')
        if s<33:pic.append((c['id'],s))
    for p in lista(C['personaggi']):
        if solo and p['id'] not in solo:continue
        im,s=personaggio(p);salva(im,O+p['id']+'.webp')
        if s<33:pic.append((p['id'],s))
    print('corpo piccolo:',pic)
