"""Taglia la statua completa di un dio (Meshy, GLB) nei 5 pezzi che si montano in gioco, con le superfici di taglio chiuse.
python3 tools/monumenti3d.py zeus modello.glb assets/modelli/mini  ->  mon_zeus_1.glb ... mon_zeus_5.glb (stesso sistema di riferimento)"""
import sys,os,numpy as np,trimesh,manifold3d as mf,fast_simplification as fs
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
PEZZI={'zeus':zeus}; FACCE=[14000,6000,6000,10000,12000]
m=trimesh.load(src,force='mesh'); m=trimesh.Trimesh(m.vertices,m.faces); m.merge_vertices()
M=mf.Manifold(mf.Mesh(m.vertices.astype(np.float32),m.faces.astype(np.uint32))); print('stato',M.status(),M.num_tri())
lo,hi=m.vertices.min(0),m.vertices.max(0); H=hi[1]-lo[1]; cx,cz=(lo[0]+hi[0])/2,(lo[2]+hi[2])/2
rng=np.random.default_rng(1); fatti=[]
for i,t in enumerate(PEZZI[dio]()):
    q=M^t; g=q.to_mesh(); v=np.array(g.vert_properties)[:,:3]; f=np.array(g.tri_verts)
    a=trimesh.Trimesh(v,f); a.merge_vertices()
    parti=a.split(only_watertight=False); parti=[x for x in parti if x.extents.max()>0.035]; a=trimesh.util.concatenate(parti)
    v,f=fs.simplify(a.vertices.astype(np.float32),a.faces.astype(np.int32),target_count=FACCE[i])
    v=(v-[cx,lo[1],cz])/H; a=trimesh.Trimesh(v,f); a.update_faces(a.nondegenerate_faces()); a.remove_unreferenced_vertices(); fatti.append(a); print(i+1,'triangoli',len(a.faces),'parti',len(parti))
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
