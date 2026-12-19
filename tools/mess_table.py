"""Blender 5.3: blender -b --factory-startup -P tools/mess_table.py
The table surface is z=0. The instant prints lie flat in a second group.
"""
from pathlib import Path
from math import sin,cos,pi,radians
from mathutils import Matrix, Vector
import bpy, bmesh

ROOT=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='NONE'
image=bpy.data.images.load(str(ROOT/'assets/blender/TablePrints.png'))
image.pack()
colors={
 'Iron':'30353a','Tin':'9da6a4','Brass':'d09a4e','Red':'96392c','Glass':'ebd9ac',
 'Enamel':'285857','Ivory':'f4e7c4','Stew':'ab4926','Carrot':'fc892e','Pea':'6d963c',
 'Potato':'edd188','Meat':'773529','Leather':'72432e','Ink':'454240','Paper':'e5d5af',
 'Blue':'3d6484','Tape':'ceac72','Olive':'768047','Print':'ffffff','White':'f2ede3'}
mats={}
for name,h in colors.items():
    m=bpy.data.materials.new(name)
    m.diffuse_color=tuple(((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(h))+(1,)
    m.metallic=.62 if name in ['Tin','Brass','Iron'] else 0
    m.roughness=.32 if name in ['Glass','Red','Enamel','Tin'] else .67
    if name=='Print':
        m.use_nodes=True
        tex=m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image=image
        m.node_tree.links.new(tex.outputs['Color'],m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
    mats[name]=m

meshes={}
def pos(label,x,y,z=0,ang=0):
    global group,base
    group=label
    base=Matrix.Translation((x,y,z)) @ Matrix.Rotation(radians(ang),4,'Z')

def add(mat,verts,faces,smooth=False,bevel=0,uv=None):
    key=group+'_'+mat
    parts=meshes.setdefault(key,([],[],[],[]))
    v,f,s,u=parts
    if bevel:
        bm=bmesh.new()
        points=[bm.verts.new(p) for p in verts]
        for face in faces: bm.faces.new([points[i] for i in face])
        bm.normal_update()
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=3,affect='EDGES')
        bm.verts.index_update()
        verts=[p.co.copy() for p in bm.verts]
        faces=[[p.index for p in face.verts] for face in bm.faces]
        bm.free()
    off=len(v)
    v.extend(base @ Vector(p) for p in verts)
    f.extend([tuple(off+i for i in face) for face in faces])
    s.extend([smooth]*len(faces))
    u.extend(uv if uv else [None]*len(verts))

def shell(mat,rings,closed=False,smooth=True,bevel=0,uv=None):
    n=len(rings[0])
    m=len(rings)
    faces=[]
    for j in range(m if closed else m-1):
        a,b=n*j,n*((j+1)%m)
        for i in range(n):
            k=(i+1)%n
            faces.append((a+i,a+k,b+k,b+i))
    if not closed:
        faces += [list(reversed(range(n))),list(range((m-1)*n,m*n))]
    add(mat,[p for r in rings for p in r],faces,smooth,bevel,uv)

def block(mat,x,y,z,w,d,h,a=0,b=.006):
    rot=Matrix.Rotation(radians(a),3,'Z')
    shell(mat,[[Vector((x,y,z))+rot@Vector((i*w*.5,j*d*.5,k*h*.5))
        for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for k in [-1,1]],smooth=False,bevel=b)

def lathe(mat,profile,x=0,y=0,n=36,closed=False):
    shell(mat,[[(x+r*cos(i*2*pi/n),y+r*sin(i*2*pi/n),z) for i in range(n)]
        for r,z in profile],closed)
def disc(mat,x,y,z,r,h,n=32):
    e=min(h*.15,r*.09)
    lathe(mat,[(r-e,z),(r,z+e),(r,z+h-e),(r-e,z+h)],x,y,n)
def hoop(mat,z,r,t,x=0,y=0,n=36):
    lathe(mat,[(r+t*cos(i*pi/4),z+t*sin(i*pi/4)) for i in range(8)],x,y,n,True)
def wire(mat,pts,r,n=10):
    pts=[Vector(p) for p in pts]
    rings=[]
    for i,p in enumerate(pts):
        tangent=(pts[min(len(pts)-1,i+1)]-pts[max(0,i-1)]).normalized()
        if not i: side=tangent.orthogonal().normalized()
        cross=tangent.cross(side).normalized()
        side=cross.cross(tangent).normalized()
        rings.append([p+r*(side*cos(a*2*pi/n)+cross*sin(a*2*pi/n)) for a in range(n)])
    shell(mat,rings)
def print_sheet(mat,w,d,cx,cy,folds,xy):
    # A single folded sheet with a continuous print across its creases.
    rings=[]; uv=[]
    for i,z in enumerate(folds):
        u=i/(len(folds)-1)
        rings.append([(cx+w*(u-.5),cy+d*(v-.5),z+t) for v,t in ((0,-.012),(1,-.012),(1,0),(0,0))])
        uv.extend([(xy[0]+u*.481,xy[1]+v*.481) for v in (0,1,1,0)])
    shell(mat,rings,smooth=False,uv=uv)

# A pressure lantern: crimped tank, cap, knurled regulator, enamel hood,
# two upright air tubes and a spring bail, with a frosted mantle.
pos("Lamp",-2.16,1.15,0,-13)
lathe("Red",[(.372,.012),(.422,.032),(.424,.093),(.404,.12),(.395,.301),(.365,.356),(.251,.388),(.196,.394)])
hoop("Iron",.046,.418,.023)
disc("Iron",0,0,.39,.219,.13)
disc("Tin",0,0,.488,.39,.055)
lathe("Glass",[(.254,.533),(.297,.598),(.329,.762),(.311,1.083),(.282,1.174)])
for t in [.585,1.11]: hoop("Brass",t,.336,.015)
for s in [-1,1]:
    wire("Red",[(s*.218,0,.329),(s*.367,0,.439),(s*.43,0,.603),(s*.43,0,1.115),(s*.369,0,1.227),(s*.25,0,1.281)],.052)
    wire("Tin",[(s*.433,0,1.05),(s*.507,0,1.11),(s*.503,0,1.506)],.019)
    for d in (-1,1):
        wire("Iron",[(s*.233,d*.207,.539),(s*.216,d*.298,.773),(s*.19,d*.292,1.173)],.016)
wire("Tin",[(.504*cos(i*pi/18),0,1.501+.339*sin(i*pi/18)) for i in range(19)],.019)
lathe("Red",[(.279,1.147),(.431,1.179),(.441,1.209),(.41,1.248),(.268,1.32),(.256,1.405),(.115,1.451)])
hoop("Iron",1.198,.437,.012)
disc("Brass",0,0,1.447,.075,.057)
for k in range(12):
    a=k*pi/6
    block("Iron",.265*cos(a),.265*sin(a),1.355,.019,.062,.068,k*30)
disc("Brass",-.19,-.22,.355,.071,.071)
wire("Iron",[(0,-.385,.221),(0,-.453,.221)],.09,16)
wire("Brass",[(0,-.438,.221),(0,-.473,.221)],.052)

# Enamel stockpot. The hollow inner wall continues down behind the moving soup.
pos("Pot",.36,.31,0,-8)
disc("Leather",0,0,0,.828,.057,48)
hoop("Iron",.054,.766,.019)
lathe("Enamel",[(.633,.059),(.717,.079),(.763,.151),(.788,.241),(.81,.794),(.834,.835),(.835,.874),(.773,.873),(.735,.19),(.67,.158)],n=56)
disc("Iron",0,0,.121,.72,.041)
hoop("Ivory",.868,.806,.039,n=56)
hoop("Ivory",.775,.81,.015,n=56)
for s in [-1,1]:
    wire("Enamel",[(s*.736,-.245,.618),(s*.975,-.258,.68),(s*1.095,-.187,.712),(s*1.099,.187,.712),(s*.975,.258,.68),(s*.736,.245,.618)],.059,14)
    wire("Iron",[(s*1.097,-.171,.717),(s*1.097,.171,.717)],.074)
    for b in [-1,1]:wire("Tin",[(s*.736,b*.235,.616),(s*.801,b*.235,.616)],.043)
wire("Tin",[(.341,.128,.204),(.61,.424,.864),(.876,.62,1.287)],.036)
wire("Leather",[(.71,.495,1.02),(.935,.661,1.387)],.064,14)
pos("Soup",.36,.31,.715,0)
disc("Stew",0,0,-.03,.773,.044,56)
for i in range(28):
    a=i*2.399+.15*sin(i*14)
    r=.119*(i+.2)**.5+.042*sin(i*7)
    x,y=r*cos(a),r*sin(a)
    if i%4==0:
        disc("Pea",x,y,-.014,.058,.071,10)
    else:
        block(["Potato","Meat","Carrot"][i%3],x,y,.008,.132,.104,.087,i*41,.024)

# Numbered tins disappear from top to bottom, never leaving a floating can.
for i,(x,y,z) in enumerate([(2.047,1.34,0),(2.72,1.339,0),(2.387,.75,0),(2.051,1.34,.647),(2.718,1.34,.647),(2.384,1.34,1.294)]):
    pos("Tin%d"%(i+1),x,y,z,-16+i*17)
    disc("Tin",0,0,.011,.296,.622)
    for h in [.023,.615]:hoop("Tin",h,.295,.019)
    hoop("Iron",.633,.237,.009)
    hoop("Iron",.633,.119,.007)
    block("Tin",0,-.104,.646,.071,.127,.018,b=.005)
    label=['Red','Olive','Blue'][i%3]
    disc(label,0,0,.119,.301,.399)
    for h in [.143,.493]:hoop("Ivory",h,.301,.011)
    for side in (-1,1):
        wire("Ivory",[(0,side*.297,.317),(0,side*.313,.317)],.111,20)
        if label=='Blue':
            wire(label,[(-.059,side*.322,.309),(.045,side*.322,.321)],.039)
            block(label,.055,side*.322,.327,.027,.017,.118,b=.006)
        elif label=='Olive':
            for k in (-1,0,1):
                wire(label,[(k*.046,side*.316,.308),(k*.046,side*.331,.308)],.021,10)
        else:
            wire(label,[(0,side*.313,.3),(0,side*.33,.3)],.054,16)
            block(label,-.015,side*.324,.373,.073,.019,.023,b=.006)
# Pocket opener with a bent claw and hinge.
pos("Opener",2.62,.064,.044,-32)
block("Iron",0,0,0,.667,.117,.077,b=.023)
block("Red",.085,0,0,.551,.139,.086,b=.022)
wire("Tin",[(-.363,-.043,0),(-.413,.021,.059),(-.328,.058,.149),(-.244,.056,.088)],.026)
disc("Tin",-.242,0,.036,.048,.027)

pos("Map",-1.916,-.811,0,9)
print_sheet("Print",2.456,2.13,0,0,[.031,.082,.024,.066,.028],(.511,.009))
pos("Compass",-2.805,-1.547,.063,18)
disc("Brass",0,0,0,.266,.089)
disc("Ivory",0,0,.08,.226,.018)
hoop("Iron",.104,.23,.017)
hoop("Brass",.052,.064,.019,0,.297,16)
for i in range(16):
    a=i*pi/8
    block("Ink",.182*sin(a),.182*cos(a),.105,.018,.059 if i%4==0 else .032,.009,-i*22.5,0)
for s,c in [(-1,'Iron'),(1,'Red')]:
    shell(c,[[(x,y,z) for x,y in [(-.044,0),(0,s*.188),(.044,0)]] for z in (.109,.124)],smooth=False)
disc("Brass",0,0,.127,.028,.019)

# Hand-bound log with two page blocks, seam, cloth bookmark and a sharpened pencil.
pos("Log",1.993,-1.213,0,-9)
block("Leather",0,0,.038,1.897,1.369,.076,b=.032)
for s in [-1,1]:
    block("Paper",s*.451,0,.129,.875,1.273,.132,b=.026)
    block("Ivory",s*.451,0,.199,.87,1.27,.013,b=.005)
    for i in range(8):
        block("Tape",s*.452,.393-.119*i,.208,.731,.006,.004,b=0)
block("Red",-.746,.49,.212,.131,.035,.006,b=0)
block("Red",.116,-.486,.212,.066,.563,.012,5,0)
for i in range(5):
    wire("Leather",[(-.068,.477-i*.223,.208),(0,.477-i*.223,.236),(.068,.477-i*.223,.208)],.013)
pos("Pencil",.86,-1.425,.053,68)
wire("Brass",[(-.512,0,0),(.421,0,0)],.051,6)
wire("Tin",[(-.487,0,0),(-.401,0,0)],.054)
wire("Red",[(-.581,0,0),(-.488,0,0)],.049)
shell("Paper",[[(x,r*cos(i*pi/3),r*sin(i*pi/3)) for i in range(6)] for x,r in ((.419,.051),(.542,.012))])
wire("Ink",[(.526,0,0),(.569,0,0)],.014,6)

# Three instant prints in one wall display; asymmetrical bottom margins.
for i,(x,y,ang,uv) in enumerate([(-1.856,4.68,8,(.009,.509)),(0,4.415,-4,(.509,.509)),(1.853,4.79,-10,(.009,.009))]):
    pos("Photo",x,y,0,ang)
    block("White",0,-.118,0,1.624,1.86,.036,b=.014)
    print_sheet("Print",1.431,1.431,0,0,[.034,.034],uv)
    block("Tape",.065,.811,.039,.565,.217,.029,-13+i*9,.006)
    for k in range(7):
        block("Tape",-.211+k*.072,.897,.037,.035,.051,.022,k*9,0)


def main():
    total=0
    for name,(verts,faces,smooth,coords) in meshes.items():
        data=bpy.data.meshes.new(name)
        data.from_pydata(verts,[],faces)
        for f,s in zip(data.polygons,smooth): f.use_smooth=s
        bm=bmesh.new()
        bm.from_mesh(data)
        assert all(e.is_manifold for e in bm.edges),name
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bmesh.ops.triangulate(bm,faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
        data.update()
        assert 0<len(data.polygons)<=20000 and all(f.area>1e-11 for f in data.polygons),name
        total+=len(data.polygons)
        uv=data.uv_layers.new(name="UV")
        for f in data.polygons:
            drop=max(range(3),key=lambda k:abs(f.normal[k]))
            for idx in f.loop_indices:
                i=data.loops[idx].vertex_index
                v=data.vertices[i].co
                uv.data[idx].uv=coords[i] or [.42+v[k]*.08 for k in range(3) if k!=drop]
        obj=bpy.data.objects.new(name,data)
        data.materials.append(mats[name.split('_')[1]])
        scene.collection.objects.link(obj)
        box=list(zip(*verts))
        center=Vector([(max(k)+min(k))*.5 for k in box])
        data.transform(Matrix.Translation(-center))
        obj.location=center
        print('PART',name,len(data.polygons),tuple(round(x,4) for x in center))
    print('TABLE',len(meshes),total)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/export/MessTable.glb'),export_format='GLB',export_yup=True,export_animations=False)
    scene.render.engine='BLENDER_WORKBENCH'
    scene.display.shading.color_type='TEXTURE'
    scene.display.shading.light='STUDIO'
    scene.display.shading.show_cavity=True
    scene.display.shading.cavity_type='WORLD'
    scene.view_settings.view_transform='Standard'
    scene.world=bpy.data.worlds.new('Backdrop')
    scene.world.color=(.171,.122,.09)
    camera=bpy.data.objects.new('Preview',bpy.data.cameras.new('Preview'))
    camera.data.type='ORTHO'
    scene.camera=camera
    scene.collection.objects.link(camera)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            view=area.spaces.active
            view.shading.color_type='TEXTURE'
            view.region_3d.view_distance=8
            view.region_3d.view_location=(0,1.55,0)
            view.region_3d.view_rotation=Vector((.07,1,-1.85)).to_track_quat('-Z','Y')
    scene.render.resolution_percentage=100
    for key,target,eye,width,height in [('table',(0,0,.45),(1,-11,11),7.9,625),('prints',(0,4.49,0),(0,4.49,11),6.2,459)]:
        camera.location=eye
        camera.rotation_euler=(Vector(target)-camera.location).to_track_quat('-Z','Y').to_euler()
        camera.data.ortho_scale=width
        scene.render.resolution_x=1000
        scene.render.resolution_y=height
        scene.render.filepath=str(ROOT/'build'/('mess-'+key+'.png'))
        if key=='table':
            bpy.context.preferences.filepaths.save_version=0
            bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/MessTable.blend'),compress=True)
        bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    main()

