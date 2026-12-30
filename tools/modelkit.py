"""Tiny modelling kit on top of Blender's Python module (pip install bpy). Metres, Z up, front faces -Y."""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix
OUT=os.path.join(os.path.dirname(__file__),'..','assets','models')
R=math.radians
class M:
    """One model: parts (nodes) made of bevelled primitives, one surface per material name."""
    def __init__(s,name): s.name=name; s.parts={}; s.cur=None; s.tf=Matrix(); s.part('body')
    def part(s,n,origin=(0,0,0)):
        if n not in s.parts: s.parts[n]=(bmesh.new(),[],Vector(origin))
        s.cur=n; return s
    def _add(s,bm,mat,smooth=True,uv=None):
        t,mats,o=s.parts[s.cur]
        if mat not in mats: mats.append(mat)
        mi=mats.index(mat); bm.transform(Matrix.Translation(-o)@s.tf)
        if s.tf.determinant()<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
        me=bpy.data.meshes.new('t')
        for f in bm.faces: f.material_index=mi; f.smooth=smooth
        bm.to_mesh(me); bm.free(); t.from_mesh(me); bpy.data.meshes.remove(me); return s
    def at(s,x=0,y=0,z=0,rx=0,ry=0,rz=0): s.tf=Matrix.Translation((x,y,z))@Matrix.Rotation(R(rz),4,'Z')@Matrix.Rotation(R(ry),4,'Y')@Matrix.Rotation(R(rx),4,'X'); return s
    def box(s,mat,x,y,z,w,d,h,b=.006,seg=2,rx=0,ry=0,rz=0,taper=1.):
        """z is the bottom"""
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            k=taper if v.co.z>0 else 1
            v.co=Vector((v.co.x*w*k,v.co.y*d*k,v.co.z*h))
        b=min(b,w*.45,d*.45,h*.45)
        if b>0: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=b,segments=seg,profile=.6,affect='EDGES')
        bm.transform(Matrix.Translation((x,y,z+h/2))@Matrix.Rotation(R(rz),4,'Z')@Matrix.Rotation(R(ry),4,'Y')@Matrix.Rotation(R(rx),4,'X'))
        return s._add(bm,mat)
    def cyl(s,mat,x,y,z,r,h,r2=None,ax='z',seg=28,b=.003):
        r2=r if r2 is None else r2; b=min(b,h*.3,max(r,r2)*.3)
        return s.lathe(mat,[(0,0),(max(r-b,0),0),(r,b),(r2,h-b),(max(r2-b,0),h),(0,h)],x,y,z,ax,seg)
    def lathe(s,mat,prof,x=0,y=0,z=0,ax='z',seg=32,sub=0):
        bm=bmesh.new(); rings=[]
        for r,h in prof:
            if r<1e-5: rings.append([bm.verts.new((0,0,h))])
            else: rings.append([bm.verts.new((r*math.cos(2*math.pi*i/seg),r*math.sin(2*math.pi*i/seg),h)) for i in range(seg)])
        for a,b in zip(rings,rings[1:]):
            for i in range(seg):
                j=(i+1)%seg
                q=[a[i%len(a)],a[j%len(a)],b[j%len(b)],b[i%len(b)]]; u=[]
                for v in q:
                    if v not in u: u.append(v)
                if len(u)>2:
                    try: bm.faces.new(u)
                    except ValueError: pass
        rot={'z':Matrix(),'x':Matrix.Rotation(R(90),4,'Y'),'y':Matrix.Rotation(R(-90),4,'X')}[ax]
        bm.transform(Matrix.Translation((x,y,z))@rot); return s._add(bm,mat)
    def ball(s,mat,x,y,z,rx,ry=None,rz=None,seg=24):
        bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=seg//2,radius=1)
        bm.transform(Matrix.Translation((x,y,z))@Matrix.Diagonal((rx,ry or rx,rz or rx,1))); return s._add(bm,mat)
    def tube(s,mat,pts,r,seg=10,closed=False):
        P=[Vector(p) for p in pts]; bm=bmesh.new(); rings=[]; n=len(P); up=Vector((0,0,1)); prev=None
        for i,p in enumerate(P):
            a=P[(i-1)%n] if (i>0 or closed) else p; b=P[(i+1)%n] if (i<n-1 or closed) else p
            t=(b-a).normalized(); s1=t.cross(prev if prev else (up if abs(t.z)<.9 else Vector((1,0,0)))).normalized(); u=s1.cross(t).normalized(); prev=u
            rr=r[i] if isinstance(r,(list,tuple)) else r
            rings.append([bm.verts.new(p+(s1*math.cos(2*math.pi*k/seg)+u*math.sin(2*math.pi*k/seg))*rr) for k in range(seg)])
        for i in range(n if closed else n-1):
            A,B=rings[i],rings[(i+1)%n]
            for k in range(seg): bm.faces.new((A[k],A[(k+1)%seg],B[(k+1)%seg],B[k]))
        if not closed: bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return s._add(bm,mat)
    def slab(s,mat,outline,depth,x=0,y=0,z=0,b=.004,plane='xz',seg=2):
        """Extruded outline. plane xz = profile seen from the front, yz = from the side, xy = from above."""
        bm=bmesh.new(); vs=[bm.verts.new((a,0,c)) for a,c in outline]; f=bm.faces.new(vs)
        r=bmesh.ops.extrude_face_region(bm,geom=[f]); bmesh.ops.translate(bm,vec=(0,depth,0),verts=[g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)])
        bmesh.ops.translate(bm,vec=(0,-depth/2,0),verts=bm.verts); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        if b: bmesh.ops.bevel(bm,geom=[e for e in bm.edges if e.calc_face_angle(0)>.6],offset=b,segments=seg,profile=.6,affect='EDGES')
        rot={'xz':Matrix(),'yz':Matrix.Rotation(R(90),4,'Z'),'xy':Matrix.Rotation(R(-90),4,'X')}[plane]
        bm.transform(Matrix.Translation((x,y,z))@rot); return s._add(bm,mat)
    def soft(s,mat,x,y,z,w,d,h,p=2,puff=.12,noise=0,seed=0,**k):
        """Cushion: a box rounded by subdivision, optionally rumpled."""
        from mathutils import noise as nz
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=9,use_grid_fill=True)
        for v in bm.verts:
            c=v.co*2; e=5.
            n=(abs(c.x)**e+abs(c.y)**e+abs(c.z)**e)**(1/e); m=max(abs(c.x),abs(c.y),abs(c.z)); q=c*(m/n if n else 1)
            q.z*=1+puff*(1-min(1,q.x*q.x))*(1-min(1,q.y*q.y))
            v.co=Vector((q.x*w/2,q.y*d/2,q.z*h/2))
            if noise: v.co+=Vector(nz.noise_vector(v.co*6+Vector((seed,seed*2,0))))*noise
        bm.transform(Matrix.Translation((x,y,z+h/2))@Matrix.Rotation(R(k.get('rz',0)),4,'Z')@Matrix.Rotation(R(k.get('rx',0)),4,'X')@Matrix.Rotation(R(k.get('ry',0)),4,'Y')); return s._add(bm,mat)
    def drape(s,mat,x,y,z,w,h,folds=7,depth=.06,seed=1,taper=.0):
        """Hanging cloth, z is the top edge."""
        bm=bmesh.new(); nu,nv=folds*10,16; g=[]
        for j in range(nv+1):
            t=j/nv; row=[]
            for i in range(nu+1):
                u=i/nu; a=u*folds*2*math.pi+math.sin(u*7+seed)*1.2
                row.append(bm.verts.new((x+(u-.5)*w*(1-taper*math.sin(t*3.1)),y+math.sin(a+t*.7*math.sin(u*9+seed))*depth*(.35+.65*t),z-h*t)))
            g.append(row)
        for j in range(nv):
            for i in range(nu): bm.faces.new((g[j][i],g[j][i+1],g[j+1][i+1],g[j+1][i]))
        r=bmesh.ops.solidify(bm,geom=bm.faces[:],thickness=.006); return s._add(bm,mat)
    def save(s):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        root=bpy.data.objects.new(s.name,None); bpy.context.scene.collection.objects.link(root)
        for n,(bm,mats,o) in s.parts.items():
            if not bm.faces: continue
            uv=bm.loops.layers.uv.verify(); bm.normal_update()
            for f in bm.faces:
                a=max(range(3),key=lambda i:abs(f.normal[i]))
                for l in f.loops:
                    c=l.vert.co+o; l[uv].uv={0:(c.y,c.z),1:(c.x,c.z),2:(c.x,c.y)}[a]
            me=bpy.data.meshes.new(n); bm.to_mesh(me); bm.free()
            for m in mats:
                k=bpy.data.materials.get(m) or bpy.data.materials.new(m); me.materials.append(k)
            me.set_sharp_from_angle(angle=R(38))
            ob=bpy.data.objects.new(n,me); ob.parent=root; ob.location=o; bpy.context.scene.collection.objects.link(ob)
        os.makedirs(OUT,exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,s.name+'.glb'),export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT')
def ring(r,n=24,z=0,x=0,y=0,ax='z'):
    o=[]
    for i in range(n):
        a=2*math.pi*i/n;c,s=r*math.cos(a),r*math.sin(a);o.append({'z':(x+c,y+s,z),'y':(x+c,y,z+s),'x':(x,y+c,z+s)}[ax])
    return o
