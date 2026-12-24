"""Taglia la statua completa di un dio (Meshy, GLB) nei 5 pezzi che si montano in gioco, con le superfici di taglio chiuse.
python3 tools/monumenti3d.py zeus modello.glb assets/modelli/mini  ->  mon_zeus_1.glb ... mon_zeus_5.glb (stesso sistema di riferimento)"""
import sys,os,numpy as np,trimesh,manifold3d as mf
from collections import defaultdict
dio,src,out=sys.argv[1:4]; B=3.0
def box(x0=-B,x1=B,y0=-B,y1=B,z0=-B,z1=B): return mf.Manifold.cube([x1-x0,y1-y0,z1-z0]).translate([x0,y0,z0])
def sotto(p,q):   # tutto quello che sta sotto il piano inclinato che passa per p e q (nel piano x,y)
    a=np.degrees(np.arctan2(q[1]-p[1],q[0]-p[0])); return mf.Manifold.cube([8,4,8]).translate([-4,-4,-4]).rotate([0,0,a]).translate([p[0],p[1],0])
def zeus():
    fiamme=box(y0=-0.775,y1=-0.45,z1=-0.345)+box(y0=-0.775,y1=-0.45,x0=0.335,z1=0.11)
    braccio=box(x1=-0.165,y0=0.2)+box(y0=0.56)+box(y0=0.12,z1=-0.3)+box(y0=0.47,z1=-0.16)
    quinto=fiamme+braccio
    veste=box(x0=-0.34,x1=0.335,z0=-0.345,z1=0.125,y0=-0.655)       # dentro la veste si taglia ai piedi, fuori resta la base
    base=(box(y1=-0.45)-veste)
    p1=base-quinto; r=mf.Manifold.cube([8,8,8],True)-p1-quinto
    p2=r^box(y1=-0.2); p3=(r^sotto((-0.15,0.03),(0.36,0.17)))-box(y1=-0.2); p4=r-box(y1=-0.2)-sotto((-0.15,0.03),(0.36,0.17))
    return [p1,p2,p3,p4,quinto]
def sotto_z(p,q):   # sotto la retta che passa per p e q nel piano (z,y), qualunque x
    a=np.degrees(np.arctan2(q[1]-p[1],q[0]-p[0])); t=mf.Manifold.cube([8,4,8]).translate([-4,-4,-4]).rotate([0,0,a]).translate([p[0],p[1],0]); return t.rotate([0,-90,0])
TUTTO=box()
def in_ordine(*l):  # [(pezzo, regione), ...]: ogni punto va alla prima regione che lo contiene
    r=[None]*5; resto=TUTTO
    for k,z in l:
        t=resto^z; resto=resto-z; r[k-1]=t if r[k-1] is None else r[k-1]+t
    return r
def atena():
    lancia=box(x1=-0.04,y0=0.27)+box(x1=0.03,y0=0.55)+(TUTTO-sotto((0,0.6),(0.7,0.901)))
    scudo=box(x0=0.1,z1=-0.235,y0=-0.36,y1=0.3)+box(x0=0.215,z1=0.0,y0=-0.36,y1=0.2)
    return in_ordine((5,lancia),(4,scudo),(1,box(y1=-0.42)),(2,box(y1=-0.02)),(3,TUTTO))
def ermes():
    base=box(y1=-0.765)+box(z0=-0.44,z1=0.05,y1=-0.515)+box(z0=0.05,y1=-0.35)
    quinto=box(y0=0.64,z1=0.33)+box(z1=-0.14,y0=0.27)+box(z1=-0.33,y0=0.1)
    return in_ordine((1,base),(5,quinto),(2,box(y1=0.02)),(3,sotto_z((-0.1,0.235),(0.15,0.15))),(4,TUTTO))
def apollo():
    raggi=box(z1=-0.3,y0=-0.62)+box(x0=0.36,y0=-0.62,z1=0.05)+box(x0=0.165,y0=0.1)+box(z1=-0.2,x1=-0.13,y0=0.62)+box(z1=-0.2,x0=0.08,y0=0.62)
    return in_ordine((1,box(y1=-0.68)+box(z0=0.22,y1=-0.5)),(5,raggi),(4,box(x1=-0.37,y0=0.5)),(2,box(y1=0.13)),(3,TUTTO))
def ade():
    return in_ordine((1,box(y1=-0.79)+box(z0=0.13,y1=-0.6)),(2,box(y1=-0.6)),(3,box(y1=0.03)),(4,box(y1=0.3)),(5,TUTTO))
def poseidone():
    ali=box(z1=0.02,y0=-0.36)+box(x0=0.36,y0=-0.3,z1=0.3)
    tridente=box(z1=-0.27)+box(x1=-0.17,y0=0.22,z0=-0.1)+((TUTTO-sotto_z((0,0.53),(0.5,0.8265)))^box(x1=0.15,y0=0.2))
    testa=box(x0=-0.03,x1=0.2,y0=0.38,z0=0.0,z1=0.26)+box(z0=0.37,y0=0.2)
    return in_ordine((5,tridente^box(y0=-0.1)),(1,box(y1=-0.36)),(4,testa),(3,ali),(2,box(y1=-0.02)),(3,TUTTO))
def efesto():
    base=box(y1=-0.73)+box(z0=0.25,y1=-0.5)+(sotto_z((-0.75,-0.44),(0.02,-0.74))^box(z0=-0.76,z1=0.03))
    spada=box(x0=-0.15,z0=0.06,y0=0.08,y1=0.5)+box(x0=0.33,z0=-0.12,y0=0.17,y1=0.42)
    mantello=dietro((-0.6,-0.47),(-0.24,0.5))
    return in_ordine((1,base),(5,spada),(4,mantello),(3,box(x1=-0.37,y0=-0.03,z0=-0.15)),(2,box(y1=0.06)),(3,TUTTO))
def dietro(p,q):    # dalla parte delle z minori rispetto alla retta p-q (p in basso, q in alto) nel piano (z,y)
    return TUTTO-sotto_z(p,q)
def atlante(): return [TUTTO]
PEZZI={'zeus':zeus,'atena':atena,'ermes':ermes,'apollo':apollo,'ade':ade,'poseidone':poseidone,'efesto':efesto,'atlante':atlante}
FACCE={'zeus':[14000,6000,6000,10000,12000],'atlante':[30000]}.get(dio,[10000,7000,8000,7000,8000])
# quanto si gira la statua perche' dal lato del giocatore si veda come nell'illustrazione
GIRO={'ermes':60,'poseidone':38,'efesto':38,'ade':15}.get(dio,0)
m=trimesh.load(src,force='mesh'); m=trimesh.Trimesh(m.vertices,m.faces); m.merge_vertices()
M=mf.Manifold(mf.Mesh(m.vertices.astype(np.float32),m.faces.astype(np.uint32))); print('stato',M.status(),M.num_tri())
lo,hi=m.vertices.min(0),m.vertices.max(0); H=hi[1]-lo[1]; cx,cz=(lo[0]+hi[0])/2,(lo[2]+hi[2])/2
del m; rng=np.random.default_rng(1); fatti=[]
# ogni pezzo si divide nelle sue parti separate; una parte entra solo quando tocca qualcosa gia' montato: niente frammenti sospesi
attesa=[]; fasi=[]; montati=[]
def tocca(c): return any(c.min_gap(o,0.004)<0.0015 for o in montati)
for i,t in enumerate(PEZZI[dio]()):
    for c in (M^t).decompose():
        b=np.array(c.bounding_box()); 
        if (b[3:]-b[:3]).max()>0.03: attesa.append(c)
    fase=[]
    if i==0:
        attesa.sort(key=lambda c:-c.volume()); fase=[attesa.pop(0)]; montati.append(fase[0])
    giro=True
    while giro:
        giro=False
        for c in list(attesa):
            if tocca(c): attesa.remove(c); fase.append(c); montati.append(c); giro=True
    fasi.append(fase)
print('parti mai agganciate',len(attesa),[round(c.volume(),6) for c in attesa])
del M
import pymeshlab as pl
for i,fase in enumerate(fasi):
    ms=pl.MeshSet(); q=mf.Manifold.batch_boolean(fase,mf.OpType.Add) if len(fase)>1 else fase[0]; g=q.to_mesh()
    ms.add_mesh(pl.Mesh(np.array(g.vert_properties)[:,:3].astype(np.float64),np.array(g.tri_verts).astype(np.int32)))
    ms.meshing_merge_close_vertices(threshold=pl.PercentageValue(0.001))
    ms.meshing_decimation_quadric_edge_collapse(targetfacenum=FACCE[i],qualitythr=0.4,preservenormal=True,planarquadric=True,preservetopology=False,optimalplacement=True)
    r=ms.current_mesh(); v=r.vertex_matrix(); f=r.face_matrix(); del ms
    v=(v-[cx,lo[1],cz])/H; ang=np.radians(GIRO); v=v@np.array([[np.cos(ang),0,-np.sin(ang)],[0,1,0],[np.sin(ang),0,np.cos(ang)]])
    a=trimesh.Trimesh(v,f); a.update_faces(a.nondegenerate_faces()); a.remove_unreferenced_vertices(); fatti.append(a); print(i+1,'triangoli',len(a.faces),'parti',len(fase))
from PIL import Image
for i,a in enumerate(fatti):
    ray=trimesh.util.concatenate(fatti[:i+1]); v=a.vertices; fn=a.face_normals; ar=a.area_faces; vf=defaultdict(list)
    for k,t in enumerate(a.faces):
        for j in t: vf[j].append(k)
    V=[];N=[];F=np.zeros_like(a.faces);idx={}
    for k,t in enumerate(a.faces):
        for j,c in enumerate(t):
            l=np.array(vf[c]); s=l[fn[l]@fn[k]>0.75]; nn=(fn[s]*ar[s,None]).sum(0); L=np.linalg.norm(nn); nn=nn/L if L>0 else fn[k]
            key=(c,)+tuple(np.round(nn*12).astype(int))
            if key not in idx: idx[key]=len(V); V.append(v[c]); N.append(nn)
            F[k,j]=idx[key]
    V=np.array(V);N=np.array(N);R=48;occ=np.zeros(len(V))
    for _ in range(R):
        d=rng.normal(size=V.shape); d/=np.linalg.norm(d,axis=1)[:,None]; d=d+N*1.02; d/=np.linalg.norm(d,axis=1)[:,None]
        _,ri=ray.ray.intersects_id(V+N*0.003,d,multiple_hits=False); occ[np.unique(ri)]+=1
    x=np.clip(1-0.95*occ/R,0.2,1); col=(np.dstack([x,x,x,np.ones_like(x)])[0]*255).astype(np.uint8)
    p=f'{out}/mon_{dio}_{i+1}.glb'; trimesh.Trimesh(V,F,vertex_normals=N,vertex_colors=col,process=False).export(p); print(p,os.path.getsize(p)//1024,'KB')
