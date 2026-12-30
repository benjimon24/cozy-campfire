"""Shared non-destructive export for Pip and the rabbit, including mouth targets."""
import bpy
from pathlib import Path
from math import atan2, tau
from mathutils import Vector, Euler

def section_for(ob, key, bunny):
    # Explicit overrides survive object renames in hand-edited Blender scenes.
    if 'rig_part' in ob:return ob['rig_part']
    n=ob.name
    if key=='Head':
        if n.startswith('Eye |'):return 'Eyes'
        if n.startswith(('02 |','Ear |','Brow |')):
            side='L' if sum(v.co.x for v in ob.data.vertices)<0 else 'R'
            return ('Brow' if n.startswith('Brow') else 'Ear')+side
        if n.startswith(('Muzzle','Tongue','Smile')):return 'Mouth'
        return 'Head'
    if key=='Eyes' or key.startswith('Ear'):return key
    if key=='Tail' or n.startswith('Tail |'):return 'Tail'
    if key=='Satchel' or n.startswith('Pack |'):return 'Pack'
    if key.startswith(('Arm','Paw')):
        return 'Hand' if n.startswith(('Mitten','Paw |')) else 'Sleeve'
    if key.startswith('Boot'):
        if n.startswith(('Soft foot','Foot |','Boot |')):return 'Feet' if not bunny else 'Shoes'
        return 'Overalls' if bunny else 'Trousers'
    if n.startswith(('Neckerchief','Kerchief','Inner cowl')):return 'Scarf'
    if n.startswith(('Pullover','Undershirt')):return 'Shirt'
    if n.startswith('Trouser'):return 'Trousers'
    return 'Overalls' if bunny else 'Vest'

SHAPES={'Closed':(.94,.014,.92),'Frown':(.94,-.058,.86),'Round':(.34,.018,.61)}

def displacement(point,name,bunny,pivot):
    rot=Euler((0,0,0) if bunny else (.049,0,-.049)).to_matrix()
    center=Vector((0,0,.477))
    p=center+rot.transposed()@(point-center)
    x=abs(p.x)
    z=p.z+pivot[2]-(.087 if bunny else 0)
    amount,curve,width=SHAPES[name]
    return rot@Vector((p.x*(width-1),.016*amount, (1.284-z)*amount+curve*(min(1,x/.11)**2-.42)))

def lip_fields(ob,bunny,pivot):
    # Subdivide the displacement with the lip. Fade along the rolled seam,
    # not across the face, so the cheek boundary never moves.
    mesh=ob.data
    if len(mesh.vertices)!=704:raise ValueError('Expected 11 x 64 muzzle loops')
    for name in SHAPES:
        field=mesh.attributes.new('rig_'+name,'FLOAT_VECTOR','POINT')
        for v in mesh.vertices:
            row,col=divmod(v.index,64)
            weight=[1,1,1,1,.953,.84,.68,.47,.27,.11,0][row]
            field.data[v.index].vector=displacement(mesh.vertices[192+col].co,name,bunny,pivot)*weight

def pile_kit():
    api={}
    helper=FOLDER/'pile.py'
    exec(compile(helper.read_text(),str(helper),'exec'),api)
    return api['add_pile']

def linear(c):return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4

def unpack_coats(path):
    """Write each packed coat beside the GLB. Godot reads that copy and does not
    refresh it when the GLB changes, so an old file would keep the old colours."""
    import json, struct
    data=path.read_bytes()
    size=struct.unpack('<I',data[12:16])[0]
    info=json.loads(data[20:20+size])
    for image in info.get('images',[]):
        view=info['bufferViews'][image['bufferView']]
        start=28+size+view.get('byteOffset',0)
        (path.parent/(path.stem+'_'+image['name']+'.png')).write_bytes(data[start:start+view['byteLength']])

def export_character(path,pivots,bunny):
    add_pile=pile_kit()
    prefix='Bunny.' if bunny else 'Pip.'
    selected=list(bpy.context.selected_objects)
    sockets={}
    temporary=[]
    subs=[]
    copies=[]
    # Bake the base dye into vertex colors, grouped by fabric for the game.
    def slot(kind,src):
        if kind in sockets:return sockets[kind]
        m=bpy.data.materials.new(prefix+kind)
        m.use_nodes=True
        nt=m.node_tree
        # The exporter attaches the active Dye layer as COLOR_0 on every
        # primitive. Use white factors so each color is multiplied only once.
        bs=nt.nodes.get('Principled BSDF')
        bs.inputs['Base Color'].default_value=(1,1,1,1)
        if kind=='mantle':
            tex=nt.nodes.new('ShaderNodeTexImage')
            tex.image=src.node_tree.nodes['CoatMap'].image
            nt.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
        bs.inputs['Roughness'].default_value=src.roughness
        if kind=='metal':bs.inputs['Metallic'].default_value=.35
        sockets[kind]=m
        return m
    try:
        bpy.ops.object.select_all(action='DESELECT')
        scene=bpy.context.scene
        originals=[o for o in scene.objects if o.type=='MESH' and o.get('pivot') in pivots]
        for o in originals:
            if o.name.startswith('Muzzle |'):
                copies.append((o,o.data))
                o.data=o.data.copy()
                lip_fields(o,bunny,pivots['Head'])
            for mod in o.modifiers:
                if o['pivot'] in ('Head','EarL','EarR','Eyes') and not o.name.startswith('01 |'):
                    # Keep a smooth rim on the cream ear folds and the mouth.
                    continue
                if mod.type=='SUBSURF' and mod.show_viewport:
                    subs.append(mod)
                    mod.show_viewport=False
        deps=bpy.context.evaluated_depsgraph_get()
        groups={}
        for ob in originals:
            if ob.name.startswith('Sleeve | stockinette'):continue
            k=ob['pivot']
            groups.setdefault((k,section_for(ob,k,bunny)),[]).append(ob)
        if bunny:
            for side in ('L','R'):
                k='Boot'+side
                groups[k,'Feet']=[ob for ob in groups[k,'Shoes'] if ob.name.startswith('Soft foot')]
        for (key,role),pieces in groups.items():
            pivot=pivots[key]
            shapes={name:[] for name in SHAPES}
            shirt_shapes={'Collar':[],'Tuck':[]}
            coords=[];faces=[];dyes=[];kinds=[];indices=[];uvs=[]
            for ob in pieces:
                ev=ob.evaluated_get(deps)
                me=ev.data
                colors=me.color_attributes.get('Coat')
                base=len(coords)
                coords.extend((ev.matrix_world@v.co)-Vector(pivot) for v in me.vertices)
                if role=='Shirt':
                    # The benchmark sculpt stopped inside its outer layers.
                    # Tuck the pullover into trousers and close the collar under
                    # the chin even when neither a scarf nor a vest is worn.
                    for point in coords[base:]:
                        height=point.z+pivot[2]
                        tuck=-.142*max(0,min(1,(.82-height)/.154)) if bunny else 0.
                        collar=.07*max(0,min(1,(height-.96)/.14)) if bunny else .183*max(0,min(1,(height-.82)/.14))
                        shirt_shapes['Tuck'].append(Vector((0,0,tuck)))
                        shirt_shapes['Collar'].append(Vector((0,0,collar)))
                if role=='Mouth':
                    for name in SHAPES:
                        field=me.attributes.get('rig_'+name)
                        if field:
                            shapes[name].extend(v.vector.copy() for v in field.data)
                        else:
                            for point in coords[base:]:
                                d=displacement(point,name,bunny,pivot)
                                if ob.name.startswith('Smile | upper') and name!='Round':
                                    d.y+=.007
                                    d.z+=(point.z-.35)*.09
                                shapes[name].append(d)
                for poly in me.polygons:
                    src=me.materials[poly.material_index]
                    kind=src.name.split('.')[1] if src.name.startswith(prefix) else 'weave'
                    if bunny and role=='Feet':kind='fur'
                    if key=='Head':
                        if src.node_tree.nodes.get('CoatMap'):
                            kind='mantle'
                            uvs.extend(tuple(me.uv_layers['CoatMap'].data[i].uv) for i in poly.loop_indices)
                        else:
                            if kind=='fur':kind='trim'
                            uvs.extend([(0.,0.)]*len(poly.vertices))
                    if role=='Shirt':
                        # Godot generates tangents for each morph. Unwrap the
                        # shirt around the back and keep seam triangles local.
                        ring=[coords[i]+Vector(pivot) for i in poly.vertices]
                        u=[.5+atan2(p.x,p.y)/tau for p in ring]
                        seam=max(u)-min(u)>.5
                        uvs.extend((a+1 if seam and a<.5 else a,(p.z-.36)/.8) for a,p in zip(u,ring))
                    if kind not in kinds:
                        kinds.append(kind);slot(kind,src)
                    indices.append(kinds.index(kind))
                    faces.append([base+i for i in poly.vertices])
                    if bunny and role=='Feet':
                        dyes.extend([(.95,.72,.51,1.)]*len(poly.vertices))
                    elif kind=='mantle':
                        dyes.extend([(1.,1.,1.,1.)]*len(poly.vertices))
                    elif colors:
                        dyes.extend(tuple(colors.data[i].color) for i in poly.vertices)
                    else:
                        dyes.extend([tuple(src.diffuse_color)]*len(poly.vertices))
            if not faces: raise RuntimeError('Missing animation group '+key)
            coat=None
            if 'mantle' in kinds:
                image=next(m.node_tree.nodes['CoatMap'].image for ob in pieces for m in ob.data.materials if m.node_tree.nodes.get('CoatMap'))
                coat=(image.size[0],image.size[1],list(image.pixels))
            def sample(number,first,ids,weights):
                if kinds[indices[number]]=='mantle' and coat:
                    wide,high,pixels=coat
                    u=sum(uvs[first+i][0]*w for i,w in zip(ids,weights))%1.
                    v=min(.9999,max(0.,sum(uvs[first+i][1]*w for i,w in zip(ids,weights))))
                    spot=4*(int(v*high)*wide+int(u*wide))
                    return [linear(c) for c in pixels[spot:spot+3]]
                return dyes[first+ids[0]]
            # Keep the eyes, nose and mouth clear.
            def clear(p):
                z=p.z+pivot[2]
                return p.y>.30 and (abs(p.x)<scene.get('bare_face',.27) and 1.10<z<1.60)
            nap=add_pile(role,coords,faces,None,kinds,indices,sample,sum(map(ord,key+role)),clear if role=='Head' else None)
            if nap:
                base=len(coords)
                coords.extend(nap[0])
                faces.extend([base+i for i in f] for f in nap[1])
                kinds.append('pile');slot('pile',pieces[0].data.materials[0])
                indices.extend([kinds.index('pile')]*len(nap[1]))
                for f in nap[1]:
                    dyes.extend(nap[2][i] for i in f)
                    if uvs:uvs.extend([(0.,0.)]*len(f))
            model=bpy.data.meshes.new('Runtime '+key)
            model.from_pydata(coords,[],faces)
            model.update()
            for k in kinds:model.materials.append(sockets[k])
            model.polygons.foreach_set('material_index',indices)
            model.polygons.foreach_set('use_smooth',[True]*len(faces))
            if nap:
                solid=[tuple(v.normal) for v in model.vertices[:base]]
                model.normals_split_custom_set_from_vertices(solid+[tuple(n) for n in nap[3]])
            if uvs:
                uv=model.uv_layers.new(name='CoatMap')
                uv.data.foreach_set('uv',[v for point in uvs for v in point])
            attr=model.color_attributes.new(name='Dye',domain='CORNER',type='FLOAT_COLOR')
            attr.data.foreach_set('color',[v for rgba in dyes for v in rgba])
            o=bpy.data.objects.new(key+'Slot'+role,model)
            o.location=pivot
            scene.collection.objects.link(o)
            temporary.append(o)
            o.select_set(True)
            if role in ('Mouth','Shirt'):
                if role=='Shirt':
                    shapes=shirt_shapes
                    if not bunny:del shapes['Tuck']
                o.shape_key_add(name='Basis')
                for name,offsets in shapes.items():
                    target=o.shape_key_add(name=name,from_mix=False)
                    for v,delta in zip(target.data,offsets):v.co+=delta
        path.parent.mkdir(parents=True,exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
                                  export_vertex_color='ACTIVE',export_yup=True,export_apply=False,export_morph=True)
        unpack_coats(path)
    finally:
        for o in temporary:
            me=o.data
            bpy.data.objects.remove(o,do_unlink=True)
            bpy.data.meshes.remove(me)
        for m in sockets.values():bpy.data.materials.remove(m)
        for obj,original in copies:
            edited=obj.data
            obj.data=original
            bpy.data.meshes.remove(edited)
        for mod in subs:mod.show_viewport=True
        for ob in selected:ob.select_set(True)



