"""Grafica dell'interfaccia ricavata dalle plance originali: cornici di metallo, linee al neon, targhe, icone, illustrazioni degli eroi.
python3 tools/grafica_ui.py  ->  assets/img/ui/*.webp"""
import numpy as np,cv2,math,glob,os
import cairocffi as cairo
A='assets/img/'; O=A+'ui/'
arm=cv2.imread(A+'armate/plancia_rosso.webp')[...,:3]; ero=cv2.imread(A+'eroi/plancia_achille.webp')[...,:3]
def salva(n,im,q=92): cv2.imwrite(O+n+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,q])

# ---- icone bianche (dalla plancia dell'esercito)
def icona(n,x0,y0,x1,y1,lato=128,togli=[]):
    c=arm[y0:y1,x0:x1].astype(np.float32).copy()
    for a,b,d,e in togli: c[b-y0:e-y0,a-x0:d-x0]=0
    m=c.min(2); a=np.clip((m-70)/110,0,1)
    a=cv2.resize(a,None,fx=2,fy=2,interpolation=cv2.INTER_CUBIC); a=np.clip(a,0,1)
    ys,xs=np.where(a>0.4); a=a[ys.min():ys.max()+1,xs.min():xs.max()+1]
    s=(lato-6)/max(a.shape); a=cv2.resize(a,None,fx=s,fy=s,interpolation=cv2.INTER_AREA if s<1 else cv2.INTER_CUBIC)
    z=np.zeros((lato,lato),np.float32); y=(lato-a.shape[0])//2; x=(lato-a.shape[1])//2; z[y:y+a.shape[0],x:x+a.shape[1]]=a
    salva('ico_'+n,np.dstack([np.full((lato,lato),255.)]*3+[np.clip(z,0,1)*255]).astype(np.uint8),95)
icona('comando',1062,570,1152,640); icona('forza',1268,568,1352,640); icona('velocita',1470,566,1546,640)
icona('sacerdote',206,508,262,576); icona('tempio',90,494,146,580); icona('oplita',410,468,462,522); icona('gloria',484,256,548,336)
icona('caccia',286,250,466,346,192); icona('usurpazione',484,226,682,386,192,[(484,226,584,386)]); icona('marcia',500,480,684,606,192); icona('citta',276,470,358,516)

# ---- icone disegnate nello stesso stile
def disegna(n,f,lato=128):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,lato,lato); c=cairo.Context(s); c.scale(lato/100,lato/100)
    c.set_source_rgba(1,1,1,1); c.set_line_width(7); c.set_line_cap(cairo.LINE_CAP_BUTT); c.set_line_join(cairo.LINE_JOIN_MITER); f(c)
    a=np.frombuffer(s.get_data(),np.uint8).reshape(lato,lato,4)[...,3]
    salva('ico_'+n,np.dstack([np.full_like(a,255)]*3+[a]),95)
def poli(c,p,riempi=True,chiudi=True):
    c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]
    if chiudi: c.close_path()
    c.fill() if riempi else c.stroke()
def f(c):
    poli(c,[(40,10),(60,10),(60,40),(90,40),(90,60),(60,60),(60,90),(40,90),(40,60),(10,60),(10,40),(40,40)])
disegna('preparazione',f)
def f(c):   # monumento: statua su gradoni
    poli(c,[(10,92),(90,92),(90,82),(10,82)]); poli(c,[(22,78),(78,78),(78,68),(22,68)]); poli(c,[(36,64),(64,64),(60,40),(70,22),(62,18),(54,32),(46,32),(38,18),(30,22),(40,40)]); c.arc(50,19,8,0,7); c.fill()
disegna('monumento',f)
def f(c):   # reclutamento: mura e porta
    poli(c,[(8,30),(30,30),(36,22),(64,22),(70,30),(92,30),(92,44),(84,44),(80,86),(68,86),(66,52),(34,52),(32,86),(20,86),(16,44),(8,44)])
disegna('reclutamento',f)
def f(c):   # sfida: spade incrociate
    for sg in(1,-1):
        c.save(); c.translate(50,50); c.scale(sg,1); c.rotate(math.pi/4)
        poli(c,[(-5,-46),(0,-54),(5,-46),(5,22),(-5,22)]); poli(c,[(-16,22),(16,22),(16,30),(-16,30)]); poli(c,[(-4,30),(4,30),(4,48),(-4,48)]); c.restore()
disegna('sfida',f)
def f(c):   # impresa: pergamena
    poli(c,[(24,12),(82,12),(82,26),(74,26),(74,88),(18,88),(18,74),(26,74)],False); c.set_line_width(5)
    for y in(34,46,58): c.move_to(36,y); c.line_to(64,y); c.stroke()
disegna('impresa',f)
def f(c):   # mostro: testa cornuta
    poli(c,[(10,14),(18,38),(30,40),(40,32),(60,32),(70,40),(82,38),(90,14),(96,44),(78,56),(70,74),(58,92),(42,92),(30,74),(22,56),(4,44)]); c.set_operator(cairo.OPERATOR_CLEAR)
    poli(c,[(32,52),(46,60),(34,64)]); poli(c,[(68,52),(54,60),(66,64)]); poli(c,[(44,78),(56,78),(53,84),(47,84)])
disegna('mostro',f)
def f(c):   # terre: esagono con confine
    poli(c,[(50,8),(88,29),(88,71),(50,92),(12,71),(12,29)],False); c.set_line_width(5); c.move_to(14,46); c.line_to(40,54); c.line_to(56,38); c.line_to(86,52); c.stroke()
disegna('terra',f)
def f(c):   # carte
    c.save(); c.translate(38,52); c.rotate(-0.25); poli(c,[(-22,-34),(22,-34),(22,34),(-22,34)],False); c.restore(); c.save(); c.translate(64,52); c.rotate(0.2); poli(c,[(-22,-34),(22,-34),(22,34),(-22,34)]); c.restore()
disegna('carta',f)
def f(c): poli(c,[(50,6),(90,28),(90,72),(50,94),(10,72),(10,28)],False); c.move_to(10,28); c.line_to(50,50); c.line_to(90,28); c.move_to(50,50); c.line_to(50,94); c.stroke()
disegna('cubo',f)
def f(c): poli(c,[(8,20),(36,10),(64,20),(92,10),(92,80),(64,90),(36,80),(8,90)],False); c.set_line_width(5); c.move_to(36,10); c.line_to(36,80); c.move_to(64,20); c.line_to(64,90); c.stroke()
disegna('mappa',f)
def f(c): poli(c,[(50,22),(50,88),(8,78),(8,14)],False); poli(c,[(50,22),(50,88),(92,78),(92,14)],False)
disegna('regole',f)
def f(c):
    for y in(24,42,60,78): c.rectangle(30,y-4,60,8); c.rectangle(10,y-4,10,8)
    c.fill()
disegna('diario',f)
def f(c): 
    for y in(22,46,70): c.rectangle(12,y,76,11)
    c.fill()
disegna('menu',f)
def f(c): c.arc(50,28,18,0,7); c.fill(); poli(c,[(14,92),(20,62),(36,52),(64,52),(80,62),(86,92)])
disegna('persona',f)
def f(c): poli(c,[(20,30),(80,30),(80,80),(20,80)],False); c.rectangle(34,46,10,12); c.rectangle(56,46,10,12); c.rectangle(46,10,8,18); c.rectangle(36,66,28,6); c.rectangle(6,46,8,18); c.rectangle(86,46,8,18); c.fill()
disegna('computer',f)
def f(c): 
    c.arc(50,50,40,0,7); c.stroke(); c.set_line_width(5); c.save(); c.translate(50,50); c.scale(0.45,1); c.arc(0,0,40,0,7); c.restore(); c.stroke(); c.move_to(10,50); c.line_to(90,50); c.move_to(18,30); c.line_to(82,30); c.move_to(18,70); c.line_to(82,70); c.stroke()
disegna('online',f)
def f(c): poli(c,[(8,26),(30,50),(50,14),(70,50),(92,26),(84,76),(16,76)]); poli(c,[(16,82),(84,82),(84,92),(16,92)])
disegna('corona',f)
def f(c): c.set_line_width(12); c.move_to(14,54); c.line_to(40,80); c.line_to(88,22); c.stroke()
disegna('si',f)
def f(c): c.set_line_width(12); c.move_to(62,12); c.line_to(26,50); c.line_to(62,88); c.stroke()
disegna('indietro',f)
def f(c): c.set_line_width(12); c.move_to(20,20); c.line_to(80,80); c.move_to(80,20); c.line_to(20,80); c.stroke()
disegna('chiudi',f)
def f(c): c.arc(50,42,26,2.6,6.85); c.line_to(62,72); c.line_to(38,72); c.close_path(); c.stroke(); c.rectangle(38,80,24,8); c.fill()
disegna('consiglio',f)

# ---- illustrazioni degli eroi
for p in glob.glob(A+'eroi/plancia_*.webp'):
    im=cv2.imread(p)[...,:3]; n=os.path.basename(p)[8:-5]; salva('eroe_'+n,cv2.resize(im[64:458,86:716],(945,591),interpolation=cv2.INTER_LANCZOS4),86)

# ---- cornici a 9 riquadri
def smusso(L,H,m,r):   # poligono con angoli tagliati
    return [(m+r,m),(L-m-r,m),(L-m,m+r),(L-m,H-m-r),(L-m-r,H-m),(m+r,H-m),(m,H-m-r),(m,m+r)]
def maschera(L,H,m,r,ss=4):
    z=np.zeros((H*ss,L*ss),np.uint8); cv2.fillPoly(z,[np.int32(np.array(smusso(L,H,m,r))*ss)],255); return cv2.resize(z,(L,H),interpolation=cv2.INTER_AREA).astype(np.float32)/255
def linea(L,H,m,r,sp,ss=4):
    z=np.zeros((H*ss,L*ss),np.uint8); cv2.polylines(z,[np.int32(np.array(smusso(L,H,m,r))*ss)],True,255,int(sp*ss),cv2.LINE_AA); return cv2.resize(z,(L,H),interpolation=cv2.INTER_AREA).astype(np.float32)/255
S=192
# metallo vero della plancia, reso continuo
q=ero[4:46,640:1100].astype(np.float32); q=np.vstack([q,q[::-1]]); q=np.hstack([q,q[:,::-1]]); met=np.tile(q,(3,1,1))[:S,:S]
met=met*0.85+np.array([52,50,48])*0.15
est=maschera(S,S,0,20); inn=maschera(S,S,15,14); 
h=np.zeros((S,S),np.float32)
luce=np.zeros((S,S),np.float32); gy,gx=np.gradient(cv2.GaussianBlur(est-inn,(0,0),1.6)); luce=-(gx+gy)
corn=met*(0.78+luce[...,None]*3.2)
yy,xx=np.mgrid[0:S,0:S].astype(np.float32)
# fondo: scuro con trama esagonale appena visibile
hx=np.zeros((S*3,S*3),np.uint8)
for j in range(-1,40):
    for i in range(-1,40):
        cx=(i+0.5*(j%2))*48; cy=j*42; cv2.polylines(hx,[np.int32([(cx+27*math.sin(k*math.pi/3),cy+27*math.cos(k*math.pi/3)) for k in range(6)])],True,255,2,cv2.LINE_AA)
hx=cv2.resize(hx,(S,S),interpolation=cv2.INTER_AREA).astype(np.float32)/255
def fondo(base): return np.array(base,np.float32)[None,None]*(1+0.0*yy[...,None])+hx[...,None]*np.array([13,11,10])
f=fondo([26,20,17]); om=cv2.GaussianBlur(1-inn,(0,0),7)[...,None]; f=f*(1-0.75*om)
rgb=corn*(1-inn[...,None])+f*inn[...,None]
rgb=rgb*(1-linea(S,S,15,14,2)[...,None]*0.85)
for x,y in((13,13),(S-14,13),(13,S-14),(S-14,S-14)):   # viti
    cv2.circle(rgb,(x,y),4,(70,72,74),-1,cv2.LINE_AA); cv2.circle(rgb,(x,y),4,(22,22,22),1,cv2.LINE_AA); cv2.line(rgb,(x-2,y+2),(x+2,y-2),(20,20,20),1,cv2.LINE_AA)
salva('cornice',np.dstack([np.clip(rgb,0,255),est*255]).astype(np.uint8))
# pannello leggero: senza metallo, bordo sottile (linea tingibile a parte)
est2=maschera(S,S,1,14); f2=fondo([32,25,21]); salva('pannello',np.dstack([np.clip(f2,0,255),est2*245]).astype(np.uint8))
# linea al neon, bianca: si tinge col colore voluto
for n,m,r in(('neon',17,13),('neon_p',6,11)):
    l=linea(S,S,m,r,2.2); g=cv2.GaussianBlur(linea(S,S,m,r,4),(0,0),4)*0.75+cv2.GaussianBlur(linea(S,S,m,r,5),(0,0),9)*0.5
    a=np.clip(l+g,0,1); w=np.clip(200+55*l,0,255); salva(n,np.dstack([w,w,w,a*255]).astype(np.uint8))
# targa (pulsanti): in grigio, si tinge
H=96
def targa(n,prem=False,punta=False):
    P=smusso(S,H,2,13) if not punta else [(22,3),(S-22,3),(S-3,H/2),(S-22,H-3),(22,H-3),(3,H/2)]
    ss=4; z=np.zeros((H*ss,S*ss),np.uint8); cv2.fillPoly(z,[np.int32(np.array(P)*ss)],255); M=cv2.resize(z,(S,H),interpolation=cv2.INTER_AREA)/255.
    z=np.zeros((H*ss,S*ss),np.uint8); cv2.polylines(z,[np.int32(np.array(P)*ss)],True,255,int(2.6*ss),cv2.LINE_AA); B=cv2.resize(z,(S,H),interpolation=cv2.INTER_AREA)/255.
    t=np.linspace(1,0,H)[:,None]*np.ones((1,S)); c=(62+70*t**1.5) if not prem else (70+30*(1-t))
    c=c+hx[:H]*10; c=c+np.exp(-((np.arange(H)[:,None]-5)/3.)**2)*40*(0 if prem else 1)
    c=c+cv2.GaussianBlur(B,(0,0),5)*70; c=c*(1-B)+255*B
    salva(n,np.dstack([np.clip(c,0,255)]*3+[M*255]).astype(np.uint8))
targa('targa'); targa('targa_giu',True); targa('titolo',False,True)
# metallo per la barra in alto
b=np.tile(np.hstack([ero[4:46,640:1100],ero[4:46,640:1100][:,::-1]]),(2,1,1))[:64].astype(np.float32)*np.linspace(0.75,0.35,64)[:,None,None]; b[-3:]=(24,20,18); salva('barra',b.astype(np.uint8))
# riquadro d'attributo a freccia, come sulla plancia
