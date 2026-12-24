"""Le 5 fasi di costruzione di ogni monumento dal modulo TTS -> assets/img/monumenti/<dio>_<livello>.webp (tutte con la stessa inquadratura)."""
import cv2,glob,sys,numpy as np
D=sys.argv[1]; OUT=sys.argv[2]
G=D+'/Scripted_Components_Bag/God_Monuments/Monument_of_'
S={'zeus':D+'/Monument_of_Zeus','atena':D+'/Monument_of_Athena','ermes':D+'/Monument_of_Hermes','apollo':G+'Apollo','ade':G+'Hades','poseidone':G+'Poseidon','efesto':None}
fogli=[]
def ordine(f): 
    b=f[:-4].rsplit('_',1)[-1]; return int(b) if b.isdigit() else 1
for k,p in S.items():
    ff=sorted(glob.glob(p+'.png')+glob.glob(p+'_[2-5].png'),key=ordine) if p else [G+x+'.png' for x in ('Hephaesteus','Hephestus','Hephestus_2','Hephestus_3','Hephzeus')]
    ims=[]
    for f in ff:
        im=cv2.imread(f,-1)
        if im.shape[2]==4: al=im[...,3]
        else: al=np.full(im.shape[:2],255,np.uint8)
        im=im[...,:3]
        nero=(im.max(2)<4)
        nero=cv2.morphologyEx(nero.astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2),np.uint8))
        bianco=(im.min(2)>250).astype(np.uint8)
        n,l,st,_=cv2.connectedComponentsWithStats(bianco); b=np.zeros_like(bianco)
        for i in range(1,n):
            if st[i,4]>900: b[l==i]=1
        # il nero e' sfondo solo se collegato a zone grandi
        n,l,st,_=cv2.connectedComponentsWithStats(nero); q=np.zeros_like(nero)
        for i in range(1,n):
            if st[i,4]>400: q[l==i]=1
        a=((al>128)&(q==0)&(cv2.dilate(b,np.ones((3,3),np.uint8))==0)).astype(np.uint8)
        a=cv2.morphologyEx(a,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
        n,l,st,_=cv2.connectedComponentsWithStats(a); big=np.zeros_like(a)
        for i in range(1,n):
            if st[i,4]>max(150,0.02*st[1:,4].max()): big[l==i]=1
        ims.append((big.sum(),im,big))
    ims.sort(key=lambda t:t[0])
    # Ade ha due formati: si allineano sul bordo in basso
    H=max(i[1].shape[0] for i in ims)
    pr=[]
    for _,im,a in ims:
        ys,xs=np.where(a>0); pr.append((im,a,ys.max(),xs.min(),xs.max(),ys.min()))
    base=[(x[3]+0,) for x in pr]
    x0=min(x[3] for x in pr); x1=max(x[4] for x in pr); y1=max(x[2] for x in pr); y0=min(x[5] for x in pr)
    for n,(im,a,yb,xa,xb,yt) in enumerate(pr):
        c=np.dstack([cv2.inpaint(im,(cv2.erode(a,np.ones((3,3),np.uint8))==0).astype(np.uint8)*255,3,cv2.INPAINT_TELEA) if n==9 else im,cv2.GaussianBlur(a*255,(3,3),0)])
        dy=y1-yb
        M=np.float32([[1,0,-x0],[0,1,dy-y0]]); c=cv2.warpAffine(c,M,(x1-x0+1,y1-y0+1))
        s=520/c.shape[0]; 
        if s<1: c=cv2.resize(c,None,fx=s,fy=s,interpolation=cv2.INTER_AREA)
        cv2.imwrite(f'{OUT}/{k}_{n+1}.webp',c,[cv2.IMWRITE_WEBP_QUALITY,86])
        t=(c[...,:3]*(c[...,3:]/255.)+np.array([150,120,90])*(1-c[...,3:]/255.)).astype(np.uint8)
        q=min(240/t.shape[0],230/t.shape[1]); t=cv2.resize(t,None,fx=q,fy=q); z=np.full((245,235,3),90,np.uint8); z[:t.shape[0],:t.shape[1]]=t; fogli.append(z)
cv2.imwrite('/tmp/fasi.png',np.vstack([np.hstack(fogli[i:i+10]+[fogli[0]*0]*(10-len(fogli[i:i+10]))) for i in range(0,len(fogli),10)]))
# Atlante: una sola immagine
im=cv2.imread(D+'/Atlas/Atlas.png'); nero=(im.max(2)<6).astype(np.uint8)
n,l,st,_=cv2.connectedComponentsWithStats(nero); a=np.ones(nero.shape,np.uint8)
for i in range(1,n):
    if st[i,4]>1500: a[l==i]=0
a=cv2.morphologyEx(a,cv2.MORPH_OPEN,np.ones((7,7),np.uint8)); n,l,st,_=cv2.connectedComponentsWithStats(a); a=(l==1+np.argmax(st[1:,4])).astype(np.uint8)
ys,xs=np.where(a>0); c=np.dstack([im,cv2.GaussianBlur(a*255,(5,5),0)])[ys.min():ys.max()+1,xs.min():xs.max()+1]
c=cv2.resize(c,None,fx=520/c.shape[0],fy=520/c.shape[0],interpolation=cv2.INTER_AREA)
cv2.imwrite(OUT+'/atlante_5.webp',c,[cv2.IMWRITE_WEBP_QUALITY,86])
