"""Cornici dell'interfaccia ricavate dai bordi originali delle carte e del tabellone; sfondi del menu."""
import numpy as np,cv2
from PIL import Image,ImageFilter,ImageEnhance
W='/home/claude/work/';A='/home/claude/lord-of-the-ring/assets/ui/'
def nove(f,box,t,L,lato,interno,nome,sc=.5,bui=1.0):
    im=Image.open(f).convert('RGB').crop(box);w,h=im.size
    bl=im.crop((0,h-t,t,h));br=bl.transpose(Image.FLIP_LEFT_RIGHT);tl=bl.transpose(Image.FLIP_TOP_BOTTOM);tr=br.transpose(Image.FLIP_TOP_BOTTOM)
    spec=lambda q,oriz:(lambda o:(o.paste(q.resize((L//2,t) if oriz else (t,L//2)),(0,0)),o.paste(q.resize((L//2,t) if oriz else (t,L//2)).transpose(Image.FLIP_LEFT_RIGHT if oriz else Image.FLIP_TOP_BOTTOM),(L//2,0) if oriz else (0,L//2)),o)[2])(Image.new('RGB',(L,t) if oriz else (t,L)));bo=spec(im.crop((w//2-L//4,h-t,w//2+L//4,h)),True);to=bo.transpose(Image.FLIP_TOP_BOTTOM);y=int(h*lato);le=spec(im.crop((0,y,t,y+L//2)),False);ri=le.transpose(Image.FLIP_LEFT_RIGHT)
    o=Image.new('RGB',(L+2*t,L+2*t));q=interno.resize((L,L));o.paste(q,(t,t))
    for p,x,y in((tl,0,0),(tr,t+L,0),(bl,0,t+L),(br,t+L,t+L),(to,t,0),(bo,t,t+L),(le,0,t),(ri,t+L,t)):o.paste(p,(x,y))
    o=o.resize((int(o.width*sc),int(o.height*sc)),Image.LANCZOS);o=ImageEnhance.Brightness(o).enhance(bui);o.save(A+nome+'.webp','WEBP',quality=94);return o
def tinta(f,box):
    return Image.open(f).convert('RGB').crop(box).filter(ImageFilter.GaussianBlur(60))
a=nove(W+'sf_pl_p.png',(30,34,874,1606),92,300,.45,tinta(W+'sf_pl_p.png',(300,500,700,900)),'pan_pl')
b=nove(W+'sf_om_p.png',(30,34,874,1606),92,300,.36,tinta(W+'sf_om_p.png',(300,500,700,900)),'pan_om')
T='/home/claude/lord-of-the-ring/assets/mappa/tabellone.webp';k=4096/1900
bx=[int(v*k) for v in(119,276,203,460)]
t=Image.open(T).convert('RGB');inn=t.crop((int(133*k),int(293*k),int(190*k),int(340*k))).resize((300,300)).filter(ImageFilter.GaussianBlur(5))
c=nove(T,bx,26,100,.25,inn,'pan_neutro',1.0)
v=Image.new('RGB',(900,300));[v.paste(x.resize((290,290)),(i*300,0)) for i,x in enumerate((a,b,c))];v.save(W+'v2.jpg')
# sfondi
im=np.asarray(t.crop((1640,1290,3608,2397)).resize((1920,1080),Image.LANCZOS)).astype(np.float32)
yy,xx=np.mgrid[0:1080,0:1920];d=np.sqrt(((xx-1100)/1300)**2+((yy-500)/800)**2);g=np.clip(1.0-d*.75,.12,1)[...,None]
gr=im.mean(2,keepdims=True);im=(im*.6+gr*.4)*np.array([1.0,.82,.6])*g*.75
Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save(A+'sfondo.webp','WEBP',quality=80)
