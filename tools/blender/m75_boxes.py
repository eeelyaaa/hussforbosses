import bpy,sys,json,glob,os
out={}
for f in sorted(glob.glob('C:/Users/elya/Desktop/ro-team/projects/huss-for-bosses/assets-src/models/m7/*_atlas.fbx')):
    id=os.path.basename(f)[:-10]
    if id=='sp_giant': continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=f)
    d={}
    for o in bpy.context.scene.objects:
        if o.type!='MESH': continue
        mw=o.matrix_world
        xs=[];ys=[];zs=[]
        for v in o.data.vertices:
            w=mw@v.co
            xs.append(w.x);ys.append(w.y);zs.append(w.z)
        d[o.name]=[min(xs),max(xs),min(ys),max(ys),min(zs),max(zs)]
    out[id]=d
    # neon file
    nf=f.replace('_atlas','_neon')
    if os.path.exists(nf):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=nf)
        for o in bpy.context.scene.objects:
            if o.type!='MESH': continue
            mw=o.matrix_world
            vs=[mw@v.co for v in o.data.vertices]
            d[o.name+'(neonfile)']=[min(v.x for v in vs),max(v.x for v in vs),min(v.y for v in vs),max(v.y for v in vs),min(v.z for v in vs),max(v.z for v in vs)]
json.dump(out,open('C:/Users/elya/AppData/Local/Temp/claude/cb4d6591e4e6e316/260fc7cb-f61d-4c84-a208-f3af4c0b4323/scratchpad/bounds.json','w'),indent=0)
print('done',len(out))
