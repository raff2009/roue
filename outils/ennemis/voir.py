# Aperçu : dessine un ou plusieurs maillages avec Blender (Cycles). piece = (P, faces, couleur|image, uv)
import bpy,numpy as np,math
def scene(pieces,sortie,cam=(0,.5,-3.2),vise=(0,.5,0),champ=22,taille=(512,768),ech=24,ortho=None):
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
    for k,(P,F,mat,uv) in enumerate(pieces):
        m=bpy.data.meshes.new('m'); Q=np.asarray(P)[:,[0,2,1]]*[1,-1,1]   # y haut -> z haut
        m.from_pydata(Q.tolist(),[],[list(map(int,f)) for f in F]); m.update(); o=bpy.data.objects.new('o',m); s.collection.objects.link(o)
        for p in m.polygons: p.use_smooth=True
        ma=bpy.data.materials.new('a'); ma.use_nodes=True; b=ma.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.55
        if isinstance(mat,dict):   # image, relief et teinte, comme dans le jeu
            nt=ma.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(mat['image']); x=nt.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs['Factor'].default_value=1; x.inputs[7].default_value=(*[(c/255)**2.2 for c in mat.get('teinte',(255,255,255))],1); nt.links.new(t.outputs['Color'],x.inputs[6]); nt.links.new(x.outputs[2],b.inputs['Base Color'])
            if 'relief' in mat: n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(mat['relief']); n.image.colorspace_settings.name='Non-Color'; m_=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(n.outputs['Color'],m_.inputs['Color']); nt.links.new(m_.outputs['Normal'],b.inputs['Normal'])
            if 'rugosite' in mat: n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(mat['rugosite']); n.image.colorspace_settings.name='Non-Color'; nt.links.new(n.outputs['Color'],b.inputs['Roughness'])
        elif isinstance(mat,str):
            t=ma.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(mat); ma.node_tree.links.new(t.outputs['Color'],b.inputs['Base Color'])
        elif np.ndim(mat)==2:
            a=m.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.concatenate([mat,np.ones((len(mat),1))],1).ravel().astype('f')); t=ma.node_tree.nodes.new('ShaderNodeVertexColor'); t.layer_name='c'; ma.node_tree.links.new(t.outputs['Color'],b.inputs['Base Color'])
        else: b.inputs['Base Color'].default_value=(*mat,1)
        if uv is not None: l=m.uv_layers.new(); l.data.foreach_set('uv',np.asarray(uv,float).ravel())
        m.materials.append(ma)
    f=lambda p:(p[0],-p[2],p[1])
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.location=f(cam)
    from mathutils import Vector
    c.rotation_euler=(Vector(f(vise))-Vector(f(cam))).to_track_quat('-Z','Y').to_euler(); c.data.angle=math.radians(champ)
    if ortho: c.data.type='ORTHO'; c.data.ortho_scale=ortho
    for e,x,y,z in ((3.2,40,0,-35),(1.0,60,0,140)):
        l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=e; l.data.angle=.1; l.rotation_euler=tuple(math.radians(a) for a in (x,y,z)); s.collection.objects.link(l)
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.62,.7,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
    s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=ech; s.cycles.use_denoising=False; s.render.resolution_x,s.render.resolution_y=taille; s.render.filepath=sortie; s.view_settings.view_transform='Standard'; bpy.ops.render.render(write_still=True)
