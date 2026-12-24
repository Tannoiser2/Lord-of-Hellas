"""Alleggerisce i modelli scolpiti (Meshy, GLB) per il gioco: vertici uniti, spigoli netti conservati, ombre nelle pieghe nei colori dei vertici,
altezza 1, base centrata in 0. Uso: python3 tools/miniature.py cartella_glb assets/modelli/mini"""
import sys,glob,os,json,numpy as np,trimesh
from collections import defaultdict
src,out=sys.argv[1:3]; os.makedirs(out,exist_ok=True); basi={}
rng=np.random.default_rng(1)
for f in sorted(glob.glob(src+'/*.glb')):
    n=os.path.basename(f)[:-4]
    m=trimesh.load(f,force='mesh',process=False)
    m=trimesh.Trimesh(m.vertices,m.faces,process=False); m.merge_vertices(merge_tex=True,merge_norm=True,digits_vertex=5); m.update_faces(m.nondegenerate_faces()); m.remove_unreferenced_vertices()
    if n.startswith('oplita') and len(m.faces)>2600: m=m.simplify_quadric_decimation(face_count=2600)
    if not n.startswith('oplita') and not n.startswith('sacerdote') and len(m.faces)>9000: m=m.simplify_quadric_decimation(face_count=22000 if n=='tifone' else 16000 if n=='kronos' else 9000)
    if n.startswith('sacerdote') and len(m.faces)>2200: m=m.simplify_quadric_decimation(face_count=2200)
    v=m.vertices.copy(); lo,hi=v.min(0),v.max(0); v[:,1]-=lo[1]; v/=hi[1]-lo[1]
    b=v[v[:,1]<0.05]; c=(b.min(0)+b.max(0))/2; v[:,0]-=c[0]; v[:,2]-=c[2]; r=float(np.percentile(np.hypot(b[:,0]-c[0],b[:,2]-c[2]),98))
    m=trimesh.Trimesh(v,m.faces,process=False); basi[n]=round(r,3)
    fn=m.face_normals; ar=m.area_faces
    # normali per angolo: si ammorbidiscono solo le facce entro 45 gradi
    vf=defaultdict(list)
    for i,t in enumerate(m.faces):
        for k in t: vf[k].append(i)
    V=[];N=[];F=np.zeros_like(m.faces); idx={}
    for i,t in enumerate(m.faces):
        for j,k in enumerate(t):
            l=np.array(vf[k]); s=l[fn[l]@fn[i]>0.7]
            nn=(fn[s]*ar[s,None]).sum(0); L=np.linalg.norm(nn); nn=nn/L if L>0 else fn[i]
            key=(k,)+tuple(np.round(nn*12).astype(int))
            if key not in idx: idx[key]=len(V); V.append(v[k]); N.append(nn)
            F[i,j]=idx[key]
    V=np.array(V);N=np.array(N)
    # occlusione: 48 raggi per vertice
    R=48; occ=np.zeros(len(V))
    for _ in range(R):
        d=rng.normal(size=V.shape); d/=np.linalg.norm(d,axis=1)[:,None]; d=d+N*1.02; d/=np.linalg.norm(d,axis=1)[:,None]
        _,ri=m.ray.intersects_id(V+N*0.004,d,multiple_hits=False)
        occ[np.unique(ri)]+=1
    a=np.clip(1-0.95*occ/R,0.2,1); lung=np.zeros(len(V)); e=np.linalg.norm(V[F]-V[np.roll(F,1,1)],axis=2).max(1)
    for j in range(3): np.maximum.at(lung,F[:,j],e)
    q=np.clip((lung-0.1)/0.12,0,1); a=a*(1-q)+np.maximum(a,0.88)*q     # sulle facce grandi (le basi) niente macchie
    col=(np.dstack([a,a,a,np.ones_like(a)])[0]*255).astype(np.uint8)
    g=trimesh.Trimesh(V,F,vertex_normals=N,vertex_colors=col,process=False); g.export(f'{out}/{n}.glb')
    print(n,len(F),len(V),basi[n],os.path.getsize(f'{out}/{n}.glb')//1024,'KB')
p=out+'/basi.json'; basi={**(json.load(open(p)) if os.path.exists(p) else {}),**basi}
json.dump(basi,open(out+'/basi.json','w'),indent=0)
