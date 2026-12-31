"""Silas's own forearms, with every finger joint on a bone, for the first-person view.  python3 tools/gen_arms.py
Arm space, metres: wrist at 0, fingers down -y, palm +z, right thumb -x. Curling is done in scripts/play/arms.gd."""
import json, os, sys
import numpy as np
sys.path.insert(0,os.path.dirname(__file__))
from gen_people import *
CURL=.18
def build_arm(q):
    import bpy
    from mathutils import Vector
    L=json.load(open(f'{DATA}/silas.json'))['look']; L['_thumb']=.25; sd=1 if q=='l' else -1
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hv,hf,hc=hand_mesh(L,CURL,sd); k=1.08
    # joints, the same sums as hand_mesh
    J=[('fore',(0,27,0),(0,0,0),None),('hand',(0,0,0),(0,-6,0),'fore')]; caps=[('hand',(0,0,0),(0,-7.5,0),2.6)]
    for i,(x,y,l,r) in enumerate([(2.9,-9.4,7.2,.86),(.98,-9.9,8.1,.88),(-.95,-9.7,7.5,.84),(-2.75,-9.0,6.0,.74)]):
        a=CURL;p=np.array([x,y,-.15]);ang=.12+a*.55;sp=x*.022;par='hand'
        for j,f in enumerate((.46,.3,.24)):
            t=p+np.array([sp*l*f*2,-math.cos(ang)*l*f,math.sin(ang)*l*f]); n=f'f{i}{j}'; J.append((n,p,t,par)); caps.append((n,p,t,r)); par=n; p=t; ang+=a*(.95 if j==0 else .7)
    tc=.25; a=np.array([3.2,-3.6,.7]);b=a+np.array([2.0-tc*1.2,-3.0,.9+tc]);c=b+np.array([.35-tc*1.3,-2.7,.4+tc*.7])
    J+=[('t0',a,b,'hand'),('t1',b,c,'t0')]; caps+=[('t0',a,b,1.1),('t1',b,c,.95)]
    side=lambda p:np.array(p,float)*np.array([sd,1,1])*k/100
    arm=bpy.data.armatures.new('rig'); ao=bpy.data.objects.new('Rig',arm); bpy.context.scene.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
    for n,p,t,par in J:
        e=arm.edit_bones.new(n); P=side(p);T=side(t); e.head=Vector((P[0],-P[2],P[1])); e.tail=Vector((T[0],-T[2],T[1]))
        if par: e.parent=arm.edit_bones[par]
    bpy.ops.object.mode_set(mode='OBJECT')
    d=np.stack([np.maximum(cap(hv,side(p),side(t),r*k/100),-.004) for _,p,t,r in caps],1); w=np.exp(-d/.0032)
    # a finger only bends its own knuckles, never its neighbour's
    own=d.argmin(1); names=[c[0] for c in caps]
    fam=np.array([-1 if n=='hand' else (9 if n[0]=='t' else int(n[1])) for n in names]); same=(fam[None,:]==fam[own][:,None])|(fam[None,:]==-1); w=w*np.where(fam[own][:,None]==-1,1,same); w/=w.sum(1,keepdims=True)
    bend=np.clip((hv[:,1]*100/k+2.)/3.6,0,1); bend=bend*bend*(3-2*bend)   # the wrist bends, it doesn't snap
    parts=[('hand_mesh','person_skin',hv,hf,hc,{**{n:w[:,i]*(1-bend) for i,n in enumerate(names)},'fore':bend})]
    lo=(-8,1,-8); s=.36; P=grid(lo,(8,56,8),s)
    e=np.exp(-np.abs(P[...,1]-9)/5); wr=.13*e*np.sin(P[...,1]*1.5+P[...,0]*.9+np.sin(P[...,2])*.8)+.12*np.sin(P[...,1]*.42+P[...,0]*.6-P[...,2]*.4)*np.sin(P[...,2]*.7+1)
    sl=np.maximum(cap(P,(0,3.2,0),(0,50,0),3.7,6.2)+wr.astype(P.dtype),2.7-P[...,1]); cu=np.maximum(cap(P,(0,3,0),(0,7,0),3.3),1.5-P[...,1])
    for n,D,c in(('sleeve',sl,L['outfit']['color']),('cuff',cu,L['outfit']['shirt'])):
        v,f=mesh(D,lo,s,.3); v=v*k/100; parts.append((n,'person_cloth',v,f,np.tile(hexc(c),(len(v),1)),{'fore':np.ones(len(v))}))
    for n in('person_skin','person_cloth'): bpy.data.materials.new(n)
    for name,mat,v,f,c,W in parts:
        me=bpy.data.meshes.new(name); me.from_pydata(np.stack([v[:,0],-v[:,2],v[:,1]],1).tolist(),[],f.tolist()); me.materials.append(bpy.data.materials[mat]); at=me.color_attributes.new('Color','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.concatenate([np.clip(c,0,1),np.ones((len(c),1))],1).astype('float32').ravel())
        me.color_attributes.active_color=at; me.color_attributes.render_color_index=0; me.polygons.foreach_set('use_smooth',[True]*len(f)); ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob); ob.parent=ao
        for bn,ww in W.items():
            g=ob.vertex_groups.new(name=bn); ww=np.round(ww,2)
            for val in np.unique(ww):
                if val>0: g.add(np.nonzero(ww==val)[0].tolist(),float(val),'REPLACE')
        ob.modifiers.new('rig','ARMATURE').object=ao
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,f'silas_arm_{q}.glb'),export_yup=True,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_skins=True,export_texcoords=False)
    print('ARM',q,len(hv))
for q in 'lr': build_arm(q)
