"""blender --background --factory-startup --python tools/wardrobe.py
R15 reference in studs. X = character left, -Y = front, Z = up.
Objects are grouped by style, joint and dye channel. All silhouettes are closed.
"""
import bpy, bmesh
from math import cos, sin, pi, copysign
from mathutils import Vector, Matrix
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'NONE'
palette = dict(Skin="EEB68D", Ink="30232A", Rose="CB725D", Ivory="FFF4D3",
               Hair="583631", Strand="75463A", Tie="E8A338", Shirt="B94C39",
               Rib="82352F", Pants="394F67", Fold="293B50", Stitch="8FA5B4",
               Sole="252931", Boot="714532", Brass="EDB057")
def color(h):
    return tuple(((k/255+.055)/1.055)**2.4 for k in bytes.fromhex(h))+(1,)
materials={}
for name,h in palette.items():
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=color(h)
    mat.roughness=.72
    materials[name]=mat

# Each vertex strip belongs to a separate continuous volume. Merge volumes only
# within one rigid attachment and one dye, so knees and elbows stay articulated.
pieces={}
def group(style, joint="Head"):
    global key
    key=(style,joint)
def strip(dye, rings, loop=False, smooth=True):
    vs, fs, shading=pieces.setdefault((*key,dye),([],[],[]))
    n=len(rings[0])
    off=len(vs)
    for ring in rings:
        assert len(ring)==n
        vs.extend(ring)
    for j in range(len(rings) if loop else len(rings)-1):
        a=off+n*j
        b=off+n*((j+1)%len(rings))
        for i in range(n):
            k=(i+1)%n
            fs.append((a+i,a+k,b+k,b+i))
            shading.append(smooth)
    if not loop:
        for i in (off,off+n*(len(rings)-1)):
            fs.append(tuple(range(i,i+n)))
            shading.append(False)
def power(a,p):
    return copysign(abs(a)**p,a)
def cut(dye, rows, p=.82, n=24, shape=None, loop=False, smooth=True):
    rings=[]
    for j,(z,w,d,*shift) in enumerate(rows):
        x,y=(shift+[0,0])[:2]
        ring=[]
        for i in range(n):
            u=i*2*pi/n
            point=(x+w*power(sin(u),p),y-d*power(cos(u),p),z)
            ring.append(shape(*point,u,j) if shape else point)
        rings.append(ring)
    strip(dye,rings,loop,smooth)
def oval(dye,x,y,z,w,d,h,tilt=0,n=16):
    rings=[]
    for j in range(-5,6):
        t=j*pi/10.3
        ring=[]
        for i in range(n):
            a=i*2*pi/n
            X=w*cos(t)*cos(a)
            Z=h*sin(t)
            ring.append((x+X*cos(tilt)-Z*sin(tilt),y+d*cos(t)*sin(a),z+Z*cos(tilt)+X*sin(tilt)))
        rings.append(ring)
    strip(dye,rings)
def path(dye, pts, radius=None, flat=1, axis=(0,1,0), n=10):
    # Parallel transported frame keeps the wide side of a lock on the scalp.
    rings=[]
    side=Vector(axis)
    for i,pt in enumerate(pts):
        tangent=(Vector(pts[min(i+1,len(pts)-1)][:3])-Vector(pts[max(0,i-1)][:3])).normalized()
        cross=side.cross(tangent).normalized()
        side=tangent.cross(cross).normalized()
        r=radius or pt[3]
        rings.append([Vector(pt[:3])+r*(cross*cos(a*2*pi/n)+side*(flat*sin(a*2*pi/n))) for a in range(n)])
    strip(dye,rings)
def patch(dye, points, thickness=.035):
    strip(dye,[[(x,y+delta,z) for x,y,z in points] for delta in (0,thickness)],smooth=False)
def band(dye,z,w,d,h,p=.77,x=0,y=0):
    cut(dye,[(z,w*.97,d*.97,x,y),(z+.012,w,d,x,y),(z+h-.012,w,d,x,y),(z+h,w*.97,d*.97,x,y)],p)
def cord(dye,points,r):
    path(dye,points,r,n=8)

# Head, scalloped ears, small projecting nose. Face marks follow the cheek arc.
group("Base")
cut("Skin",[(-.548,.17,.24,0,-.06),(-.515,.354,.388,0,-.05),(-.442,.475,.474,0,-.035),(-.29,.555,.534,0,-.015),(-.08,.588,.559),( .20,.591,.552),(.38,.54,.507),(.507,.413,.389),(.575,.22,.229),(.592,.07,.07)],.83,32)
oval("Skin",0,-.553,-.151,.055,.044,.046)
for s in (-1,1):
    oval("Skin",s*.578,.008,-.117,.108,.098,.153,-s*.24)
    oval("Rose",s*.616,-.073,-.116,.046,.023,.079,-s*.24)
    for k in range(3):
        oval("Rose",s*(.287+k*.046),-.508+k*.025,-.18+(k%2)*.038,.014,.015,.013,n=8)
for i in range(1,7):
    group("Face"+str(i))
    for s in (-1,1):
        x=s*.206
        if i==3 or (i==5 and s==1):
            cord("Ink",[(x-.087,-.548-s*.022,-.06),(x,-.553,-.047 if i==3 else -.008),(x+.087,-.548+s*.022,-.06)],.021)
        else:
            oval("Ink",x,-.547,-.055,.069 if i==4 else .05,.031,.102 if i==4 else .078)
            oval("Ivory",x-.012,-.576,-.023,.016,.008,.02,n=10)
        lift=[0,0,-.014,.09,.038,.03][i-1]
        slope=[0,-.02,.012,.023,.01,.064][i-1]
        cord("Ink",[(s*.135,-.556,.12+lift+slope),(s*.213,-.547,.144+lift),(s*.279,-.526,.135+lift-slope)],.014)
    if i==4:
        oval("Ink",0,-.555,-.275,.071,.024,.077)
    else:
        curve=[.07,0,-.008,0,.088,-.056][i-1]
        cord("Ink",[(t*.14,-.546+.009*t*t,-.283+curve*t*t) for t in (-1,-.72,-.4,0,.4,.72,1)],.019)

# Crown with swept hairline, shaped nape and separately combed fringe.
def capline(x,y,z,u,j):
    f=(1-cos(u))/2
    return x,y,z-(.62*f+.09*sin(u*2))*(1,.87,.53,.24,.07,0,0)[j]
def lock(points,tone="Hair",width=.56):
    path(tone,points,flat=width,n=12)
for style in ("Crop","Cascade","Pony","Knot","Visor"):
    group(style)
    cut("Hair",[(.257,.552,.55),(.289,.625,.599),(.4,.65,.62),(.533,.593,.566),(.625,.451,.455),(.693,.268,.26),(.711,.078,.08)],.87,36,capline)
    for s in (-1,1):
        lock([(s*.452,-.24,.46,.155),(s*.55,-.264,.266,.131),(s*.571,-.26,.054,.081),(s*.547,-.278,-.114,.009)])
    if style=="Visor":
        cut("Hair",[(.184,.673,.662),(.29,.681,.679),(.452,.633,.631),(.608,.533,.53),(.716,.312,.32),(.75,.082,.072)],.91,32)
        band("Strand",.177,.692,.68,.085,.91)
        cut("Strand",[(.154,.588,.352,0,-.616),(.212,.59,.36,0,-.61)],.78,32,lambda x,y,z,u,j:(x,y,z-.26*x*x+.088*(y+.6)))
        for s in (-1,1):
            cord("Strand",[(s*.338,-.606,.264),(s*.296,-.56,.461),(s*.219,-.476,.615),(0,0,.754)],.014)
        oval("Tie",0,-.67,.38,.118,.033,.105)
        oval("Strand",0,0,.753,.072,.071,.039)
        continue
    if style=="Crop":
        lock([(.397,-.245,.495,.112),(.172,-.397,.568,.227),(-.11,-.491,.487,.236),(-.331,-.537,.301,.155),(-.427,-.536,.096,.01)])
        lock([(.264,-.467,.58,.092),(.12,-.59,.443,.161),(-.1,-.593,.28,.124),(-.219,-.569,.157,.01)],"Strand")
        lock([(.228,-.45,.504,.13),(.411,-.478,.396,.158),(.519,-.388,.175,.06),(.496,-.39,.088,.006)])
        lock([(.12,-.11,.64,.118),(-.08,-.174,.731,.106),(-.258,-.201,.76,.063),(-.376,-.214,.721,.006)])
    else:
        for s in (-1,1):
            lock([(-.076,-.385,.58,.105),(s*.15,-.49,.506,.181),(s*.373,-.506,.366,.172),(s*.531,-.39,.132,.095),(s*.50,-.421,-.054,.009)],"Strand" if s<0 else "Hair")
            if style=="Cascade":
                lock([(s*.415,-.145,.43,.13),(s*.552,-.206,.202,.187),(s*.601,-.269,-.209,.181),(s*.56,-.337,-.527,.142),(s*.611,-.357,-.836,.09),(s*.522,-.361,-.97,.007)])
                lock([(s*.569,-.371,.199,.036),(s*.626,-.383,-.158,.052),(s*.576,-.441,-.512,.031),(s*.626,-.459,-.72,.004)],"Strand")
        if style=="Cascade":
            for k in range(-4,5):
                x=k*.144
                y=.53-.022*k*k
                end=-1.21+.018*k*k+.074*sin(k*2)
                lock([(x*.67,y*.61,.426,.132),(x,y,.073,.21),(x*1.09,y+.055,-.368,.196),(x*.99,y+.113,end+.278,.175),(x*1.13,y+.146,end+.071,.098),(x*1.16-.044,y+.132,end,.014)],"Strand" if k%3==0 else "Hair",.82)
        if style=="Pony":
            oval("Tie",0,.533,.421,.236,.177,.219)
            for k in (-1,0,1):
                lock([(0,.571,.427,.126),(k*.112,.762,.593,.159),(k*.153,.99,.414,.185),(k*.125,1.096,.054,.167),(k*.117+.06,1.064,-.311,.122),(.228+k*.121,1.011,-.612+.11*k,.012)],"Strand" if k==0 else "Hair",.91)
        if style=="Knot":
            band("Tie",.601,.308,.293,.102,x=0,y=.135)
            oval("Hair",0,.165,.861,.364,.334,.284)
            lock([(-.26,.114,.685,.061),(-.29,-.022,.851,.077),(-.152,-.112,1.011,.096),(.094,-.086,1.083,.073),(.283,.065,.963,.008)],"Strand",.66)


# Top patterns share the same waist and neckline, but vary the ease,
# shoulder curve, sleeve construction and pocket openings.
group("Base","Chest")
cut("Skin",[(1.46,.235,.24),(1.79,.226,.209),(1.91,.283,.26)])
for style in ("Tee","Henley","Hood","Field"):
    group(style,"Chest")
    loose=style in ("Hood","Field")
    a=.046 if loose else 0
    cut("Shirt",[(.235,.637+a,.407+a),(.263,.669+a,.424+a),(.371,.673+a,.421+a),(.441,.66+a,.408+a),(.633,.615+a,.39+a),(.912,.649+a,.413+a),(1.26,.709+a,.437+a),(1.408,.692+a,.422+a),(1.472,.573+a,.37+a),(1.55,.315,.277),(1.563,.245,.226)],.764,32)
    if style=="Hood":
        cut("Rib",[(1.017,.26,.088,0,.391),(1.24,.555,.251,0,.427),(1.517,.666,.361,0,.351),(1.71,.596,.368,0,.332),(1.787,.444,.318,0,.305)],.85)
        for s in (-1,1):
            lock([(s*.53,.36,1.652,.153),(s*.423,-.065,1.637,.173),(s*.286,-.311,1.508,.126),(-s*.062,-.471,1.382,.04)],"Shirt",.92)
            cord("Ivory",[(s*.214,-.449,1.496),(s*.187,-.52,1.39),(s*.193,-.529,1.185),(s*.224,-.505,1.028+.06*s)],.023)
            band("Brass",.976+.06*s,.032,.03,.074,x=s*.224,y=-.512)
        patch("Rib",[(-.47,-.471,.433),(-.474,-.472,.606),(-.296,-.482,.842),(.296,-.482,.842),(.474,-.472,.606),(.47,-.471,.433)],.11)
        band("Rib",.228,.718,.482,.12)
    elif style=="Field":
        for s in (-1,1):
            patch("Rib",[(s*.035,-.471,1.343),(s*.264,-.495,1.176),(s*.487,-.335,1.49),(s*.275,-.275,1.669)],.111)
            patch("Rib",[(s*.146,-.511,1.21),(s*.528,-.423,1.21),(s*.513,-.416,.941),(s*.339,-.491,.881),(s*.146,-.504,.944)],.12)
            patch("Shirt",[(s*.134,-.529,1.238),(s*.539,-.44,1.238),(s*.526,-.446,1.127),(s*.315,-.52,1.082),(s*.138,-.531,1.131)],.067)
            oval("Brass",s*.325,-.526,1.14,.035,.021,.035,n=10)
            cord("Rib",[(s*.333,-.447,.502),(s*.581,-.366,.764)],.029)
        cord("Ivory",[(0,-.491,.257),(0,-.47,.587),(0,-.503,1.295)],.025)
        band("Brass",1.229,.042,.034,.115,x=0,y=-.534)
    else:
        band("Rib",1.517,.356,.334,.078)
        if style=="Henley":
            patch("Rib",[(-.074,-.406,1.524),(.074,-.406,1.524),(.067,-.462,1.161),(-.067,-.462,1.161)],.13)
            for k in range(3):
                oval("Ivory",0,-.461+k*.013,1.22+.103*k,.027,.018,.027,n=10)
            band("Rib",.235,.678,.435,.072)
        else:
            patch("Rib",[(.166,-.445,1.255),(.488,-.381,1.255),(.476,-.38,1.017),(.327,-.429,.964),(.166,-.442,1.013)],.061)
            cord("Ivory",[(.165,-.45,1.236),(.33,-.437,1.236),(.49,-.392,1.236)],.014)
    for s,side in [(-1,"R"),(1,"L")]:
        group(style,side+"Arm")
        length=.405 if style=="Tee" else .756
        size=.308+a
        cut("Shirt",[(-length,size,.3+a),(-length+.051,size+.012,.314+a),(-.283,.327+a,.337+a),(-.069,.344+a,.358+a),(.095,.317+a,.329+a),(.185,.261+a,.286+a),(.235,.14,.187),(.243,.05,.074)])
        if style=="Tee":
            band("Rib",-.431,.328,.326,.061)
        else:
            group(style,side+"Fore")
            cut("Shirt",[(-.867,.218,.223),(-.781,.239,.247),(-.729,.283+a,.276+a),(-.622,.278+a,.283+a),(-.291,.312+a,.308+a),(-.016,.303+a,.292+a),(.087,.249,.241),(.139,.141,.138)])
            band("Rib",-.862,.253,.26,.137)
for s,side in [(-1,"R"),(1,"L")]:
    group("Tee",side+"Arm")
    cut("Skin",[(-.831,.165,.161),(-.723,.237,.22),(-.58,.251,.238),(-.303,.266,.256)])
    group("Tee",side+"Fore")
    cut("Skin",[(-.874,.173,.168),(-.714,.184,.183),(-.356,.236,.228),(-.152,.247,.239),(.013,.221,.228),(.103,.141,.136)])
    group("Base",side+"Hand")
    oval("Skin",0,-.044,-.151,.197,.204,.296,s*.19)
    oval("Skin",-s*.141,-.157,-.154,.099,.101,.173,-s*.39)
    group("Base",side+"Shoe")
    cut("Boot",[(-.257,.303,.45,0,-.135),(-.186,.316,.475,0,-.14),(-.089,.32,.456,0,-.143),(-.014,.299,.404,0,-.124),(.073,.273,.311,0,-.033),(.217,.262,.269)],.746)
    band("Sole",-.315,.33,.493,.11,.701,y=-.14)
    band("Sole",.117,.277,.284,.085)
    for i in range(3):
        cord("Ivory",[(-.156,-.31-.048*i,.079-.043*i),(0,-.348-.055*i,.105-.043*i),(.156,-.31-.048*i,.079-.043*i)],.019)

# Gusset and waistband bridge both independent thigh shells.
for style in ("Cargo","Shorts","Pleat"):
    group(style,"Hip")
    cut("Pants",[(-.245,.281,.279),(-.161,.588,.345),(-.049,.706,.413),(.134,.707,.435),(.308,.657,.418)],.705,32)
    band("Fold",.086,.727,.462,.131,.715)
    patch("Brass",[(-.122,-.488,.089),(.122,-.488,.089),(.122,-.488,.21),(-.122,-.488,.21)],.043)
    for s in (-1,1):
        band("Pants",.064,.052,.039,.163,x=s*.384,y=-.425)
    for s,side in [(-1,"R"),(1,"L")]:
        group(style,side+"Thigh")
        if style=="Cargo":
            cut("Pants",[(-1.36,.192,.189),(-1.293,.301,.319),(-1.19,.336,.351),(-1.112,.342,.361),(-.99,.33,.318,0,.018),(-.923,.363,.378),(-.763,.366,.388),(-.516,.381,.39),(-.242,.387,.411),(-.077,.373,.405),(.049,.281,.328)],.765)
            # Bellow pocket and flap on the outseam; shaped knee reinforcement.
            cut("Fold",[(-.822,.079,.167,s*.381,0),(-.762,.095,.234,s*.385,0),(-.413,.092,.235,s*.379,0)],.475,16)
            cut("Pants",[(-.571,.076,.217,s*.438,0),(-.513,.084,.25,s*.426,0),(-.389,.082,.25,s*.421,0)],.507,16)
            oval("Brass",s*.511,0,-.495,.02,.044,.044,n=10)
            patch("Fold",[(-.222,-.355,-.96),(0,-.407,-.925),(.222,-.355,-.96),(.206,-.348,-1.203),(0,-.396,-1.263),(-.206,-.348,-1.203)],.093)
            group(style,side+"Shin")
            cut("Pants",[(-.591,.252,.25),(-.562,.283,.274),(-.51,.286,.28),(-.478,.316,.324),(-.412,.33,.337,0,.014),(-.346,.307,.314,0,.019),(-.119,.347,.348),(.012,.331,.346),(.093,.292,.311),(.183,.144,.188)],.813)
            band("Fold",-.575,.304,.311,.115)
            band("Stitch",-.493,.308,.318,.032)
        else:
            # Skin and fitted underlayer are separate; skirt never exposes the hip.
            cut("Skin",[(-1.358,.152,.156),(-1.284,.232,.231),(-1.154,.254,.257),(-.841,.277,.286),(-.452,.313,.318),(-.143,.304,.312)])
            if style=="Shorts":
                cut("Pants",[(-.742,.38,.387),(-.64,.379,.394),(-.455,.366,.379),(-.183,.385,.402),(-.062,.378,.397),(.056,.275,.327)],.756)
                band("Fold",-.781,.401,.413,.138)
                band("Stitch",-.676,.405,.416,.034)
                cord("Fold",[(s*.061,-.411,-.069),(s*.192,-.357,-.219),(s*.341,-.225,-.298)],.023)
                patch("Fold",[(-.194,.384,-.118),(.194,.384,-.118),(.183,.379,-.408),(0,.404,-.46),(-.183,.379,-.408)],-.085)
            else:
                cut("Fold",[(-.554,.341,.341),(-.502,.354,.359),(-.208,.369,.389),(.016,.339,.367)])
            group("Bare" if style=="Shorts" else "Stocking",side+"Shin")
            cut("Skin",[(-.636,.181,.184),(-.398,.211,.215),(-.189,.258,.267),(-.013,.248,.251),(.104,.194,.201),(.155,.116,.115)])
            high=style=="Pleat"
            h=-.164 if high else -.399
            cut("Ivory",[(-.65,.223,.224),(-.372,.241,.246),(h,.278,.289)])
            band("Fold",h-.055,.285,.293,.07)
group("Pleat","Drape")
# Box pleats: two deep returns per repeat, progressively released from the yoke.
def pleat(x,y,z,u,j):
    phase=round(u*144/(2*pi))%8
    inset=(0,0,.065,.087,.087,.065,0,0)[phase]
    k=1-inset*min(1,max(0,(.063-z)*2.3))
    return x*k,y*k,z+.289*inset
cut("Pants",[(.089,.709,.452),(-.105,.783,.506),(-.343,.875,.606),(-.89,1.048,.753),(-.919,1.053,.759),(-.92,1.016,.72),(-.345,.831,.556),(-.101,.747,.464),(.089,.673,.403)],.83,144,pleat,True,False)
for z,h in ((-.877,.049),(-.789,.024)):
    def width(t):
        return 1.055+(t+.89)*-.316,.762+(t+.89)*-.269
    cut("Stitch",[(t,w-r,d-r) for t,r in ((z,0),(z+h,0),(z+h,.017),(z,.017)) for w,d in [width(t)]],.83,144,pleat,True,False)


# Reference pose. The same transforms are used by the wardrobe mannequins.
pose={"Head":(0,0,2.16,0),"Chest":(0,0,0,0),"Hip":(0,0,0,0),"Drape":(0,0,0,0)}
for s,side in [(-1,"R"),(1,"L")]:
    pose[side+"Arm"]=(.66*s,0,1.35,-s*.347)
    pose[side+"Fore"]=(.898*s,0,.692,-s*.27)
    pose[side+"Hand"]=(1.131*s,-.065,-.15,-s*.25)
    pose[side+"Thigh"]=(.353*s,0,0,-s*.055)
    pose[side+"Shin"]=(.418*s,0,-1.19,-s*.033)
    pose[side+"Shoe"]=(.44*s,0,-1.884,0)

def build():
    meshes=[]
    meta={}
    for (style,joint,dye),(vs,fs,smooth) in pieces.items():
        name='_'.join([style,joint,dye])
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(vs,[],fs)
        for f,v in zip(mesh.polygons,smooth):
            f.use_smooth=v
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        assert all(e.is_manifold for e in bm.edges),name
        bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        assert len(mesh.polygons)<=20000 and min(p.area for p in mesh.polygons)>1e-10,name
        uv=mesh.uv_layers.new(name="UV")
        obj=bpy.data.objects.new(name,mesh)
        obj.data.materials.append(materials[dye])
        box=list(zip(*vs))
        center=Vector([(max(k)+min(k))/2 for k in box])
        size=Vector([max(k)-min(k) for k in box])
        mesh.transform(Matrix.Translation(-center))
        for poly in mesh.polygons:
            drop=max(range(3),key=lambda k: abs(poly.normal[k]))
            for idx in poly.loop_indices:
                v=mesh.vertices[mesh.loops[idx].vertex_index].co
                uv.data[idx].uv=[.5+.998*v[k]/size[k] for k in range(3) if k!=drop]
        meta[name]=[*center,*size]
        meshes.append((style,joint,obj,center))
    return meshes,meta

def place(obj,joint,center,dx):
    x,y,z,ang=pose[joint]
    obj.matrix_world=Matrix.Translation((x+dx,y,z)) @ Matrix.Rotation(ang,4,'Y') @ Matrix.Translation(center)
def main():
    meshes,meta=build()
    looks=[("Crop","Field","Cargo"),("Cascade","Tee","Shorts"),("Knot","Henley","Pleat"),("Pony","Hood","Cargo"),("Visor","Field","Shorts"),("Bald","Tee","Pleat")]
    for i,(hair,top,bottom) in enumerate(looks):
        coll=bpy.data.collections.new(f"{i+1}  {hair}  ·  {top}  ·  {bottom}")
        scene.collection.children.link(coll)
        for style,joint,src,center in meshes:
            if style not in ("Base",hair,top,bottom,"Face"+str(i+1),{"Shorts":"Bare","Pleat":"Stocking"}.get(bottom)): continue
            obj=src.copy() if src.users else src
            coll.objects.link(obj)
            place(obj,joint,center,(i-2.5)*3.4)
    bpy.context.view_layer.update()
    # One copy per mesh in the upload. Geometry stays local to the bone.
    bpy.ops.object.select_all(action='DESELECT')
    for _,_,obj,_ in meshes:
        assert obj.users>0,obj.name
        obj.select_set(True)
    for _,_,obj,_ in meshes:
        obj.rotation_euler=(0,0,0)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/export/Wear07.glb'),export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
    for style,joint,obj,center in meshes:
        place(obj,joint,center,(next(i for i,coll in enumerate(scene.collection.children) if obj.name in coll.objects)-2.5)*3.4)
    with (ROOT/'src/shared/Config/WearFit.luau').open('w') as fh:
        fh.write('--!strict\n-- tools/wardrobe.py · Blender local bounds and fitting pose (studs)\nreturn {\n')
        for label,data in [('pose',pose),('bounds',meta)]:
            fh.write('\t'+label+' = {\n')
            for name,vals in sorted(data.items()):
                fh.write('\t\t'+name+' = {'+', '.join(f'{v:.6g}' for v in vals)+'},\n')
            fh.write('\t},\n')
        fh.write('}\n')
    print('WEAR',len(meshes),'objects',sum(len(o.data.polygons) for _,_,o,_ in meshes),'triangles')
    cam=bpy.data.cameras.new('Fitting')
    cam.type='ORTHO'
    camera=bpy.data.objects.new('Fitting',cam)
    scene.collection.objects.link(camera)
    scene.camera=camera
    scene.render.engine='BLENDER_WORKBENCH'
    shade=scene.display.shading
    shade.color_type='MATERIAL'
    shade.light='STUDIO'
    shade.show_cavity=True
    shade.cavity_type='WORLD'
    shade.show_specular_highlight=False
    for i,coll in enumerate(scene.collection.children):
        for obj in coll.objects:
            channel=obj.data.materials[0].name
            hue=[{},dict(Shirt="F5D997",Rib="B85D39",Pants="697B61",Fold="3E584B",Stitch="EBC479",Skin="BB7951",Hair="301F29",Strand="4F3540"),dict(Shirt="E7E2CF",Rib="A54732",Hair="AE5A34",Strand="D67E41"),dict(Shirt="367170",Rib="235051",Skin="905131",Hair="261D24",Strand="453039",Pants="A78962",Fold="6F573E"),dict(Shirt="CE8936",Rib="894327",Hair="345469",Strand="213D4B"),dict(Shirt="3F596E",Pants="A54534",Fold="662A2B",Stitch="F1C98C")][i].get(channel)
            if hue:
                slot=obj.material_slots[0]
                slot.link='OBJECT'
                slot.material=materials[channel].copy()
                slot.material.diffuse_color=color(hue)
    scene.view_settings.view_transform='Standard'
    scene.world=bpy.data.worlds.new("Backdrop")
    scene.world.color=(.18,.235,.26)
    scene.render.resolution_percentage=100
    scene.render.resolution_x=1600
    scene.render.resolution_y=490
    bpy.ops.object.select_all(action='DESELECT')
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            view=area.spaces.active
            view.shading.color_type='MATERIAL'
            view.region_3d.view_distance=15
            view.region_3d.view_rotation=(Vector((0,1,-.08))).to_track_quat('-Z','Y')
            view.region_3d.view_perspective='ORTHO'
    for suffix,location in [('front',(4,-30,3)),('back',(-10,30,5))]:
        cam.ortho_scale=21
        camera.location=location
        camera.rotation_euler=(Vector((0,0,.42))-camera.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(ROOT/'build'/('wear-'+suffix+'.png'))
        if suffix=='front':
            bpy.context.preferences.filepaths.save_version=0
            bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/Wear07.blend'),compress=True)
        bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    main()

