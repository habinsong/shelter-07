"""Build the interior of the north pressure lock. Blender Z up, +Y toward the sealed hatch."""
import bpy, bmesh
from mathutils import Vector, Matrix
from math import pi, sin, cos, radians
from pathlib import Path
from collections import defaultdict

ROOT = Path(__file__).resolve().parents[1]
PAINT = dict(
    Concrete="536069", Iron="30414A", Steel="71838B", Zinc="B4C4C9",
    Black="19262D", Blue="163767", Indigo="234B78", Copper="B47348",
    Safety="E4AB45", Seal="0E171F", Red="A03828", White="E1E8E5",
    Glass="A1D1DF", Daylight="ECF7FF", Green="92BFB1", Light="FFEDCB",
    Teal="346365", Deck="41525B")
groups = defaultdict(lambda: ([], [], []))
basis = Matrix.Identity(4)
V = Vector
def frame(loc=(0,0,0), rx=0, ry=0, rz=0):
    global basis
    basis = Matrix.Translation(loc) @ Matrix.Rotation(radians(rz),4,'Z') @ Matrix.Rotation(radians(ry),4,'Y') @ Matrix.Rotation(radians(rx),4,'X')

def solid(name, verts, faces, bevel=0, smooth=False):
    vs,fs,ss = groups[name]
    if bevel:
        bm=bmesh.new()
        pts=[bm.verts.new(p) for p in verts]
        for f in faces:
            bm.faces.new([pts[i] for i in f])
        bm.normal_update()
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=2,affect='EDGES')
        bm.verts.index_update()
        verts=[p.co.copy() for p in bm.verts]
        faces=[[p.index for p in face.verts] for face in bm.faces]
        bm.free()
    offset=len(vs)
    vs.extend(basis @ V(p) for p in verts)
    fs.extend([tuple(offset+i for i in face) for face in faces])
    ss.extend([smooth]*len(faces))

def loft(name, sections, closed=False, bevel=0, smooth=False):
    n=len(sections[0]); k=len(sections)
    faces=[]
    for j in range(k if closed else k-1):
        for i in range(n):
            a,b=j*n,((j+1)%k)*n
            h=(i+1)%n
            faces.append((a+i,a+h,b+h,b+i))
    if not closed:
        faces.extend([list(reversed(range(n))),list(range((k-1)*n,k*n))])
    solid(name,[p for s in sections for p in s],faces,bevel,smooth)

def box(name,x,y,z,w,d,h,edge=0,angle=0):
    m=Matrix.Rotation(radians(angle),3,'Z')
    loft(name,[[V((x,y,z))+m@V((i*w/2,j*d/2,k*h/2)) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))] for k in (-1,1)],bevel=edge)

def turn(name,rz,x=0,y=0,n=56,closed=False):
    loft(name,[[(x+r*cos(i*2*pi/n),y+r*sin(i*2*pi/n),z) for i in range(n)] for r,z in rz],closed,smooth=True)
def ring(name,r,t,z,d,n=64):
    turn(name,[(r-t,z-d/2),(r,z-d/2),(r,z+d/2),(r-t,z+d/2)],n=n,closed=True)
def bolt(name,x,y,z,r=.065,h=.07,n=8):
    turn(name,[(r,z),(r,z+h*.78),(r*.85,z+h)],x,y,n)
def tube(name,path,r,n=10):
    path=[V(p) for p in path]
    loops=[]
    for i,p in enumerate(path):
        tangent=(path[min(i+1,len(path)-1)]-path[max(0,i-1)]).normalized()
        if i==0: side=tangent.orthogonal().normalized()
        other=tangent.cross(side).normalized()
        side=other.cross(tangent).normalized()
        loops.append([p+r*(side*cos(j*2*pi/n)+other*sin(j*2*pi/n)) for j in range(n)])
    loft(name,loops,smooth=True)

def enclosure():
    frame()
    box("Bay_Datum",0,0,.06,5.4,19.9,.08)
    # North wall breaks around the circular collector. No opaque wall or roof behind the apertures.
    for i in (-1,1):
        box("Bay_Concrete",12.21*i,0,5.4,.42,20.8,10.8)
        box("Bay_Concrete",7.7*i,-10.21,5.4,9.4,.42,10.8)
    box("Bay_Concrete",0,-10.21,9.4,6,.42,2.8)
    for x,z,w,h in [(-4.5,5.4,15.8,10.8),(11.4,5.4,2,10.8),(6.9,1,7,2),(6.9,9.9,7,1.8)]:
        box("Bay_Concrete",x,10.21,z,w,.42,h)
    for x,y,w,d in [(-11.66,0,1.52,20.84),(4.91,0,15.02,20.84),(-6.75,8.71,8.3,3.42),(-6.75,-7.96,8.3,4.92)]:
        box("Bay_Iron",x,y,10.98,w,d,.36)
    # Laminated roof light with a recessed, diffusing upper pane.
    box("Roof_Glass",-6.75,.75,10.89,8.34,12.52,.115)
    box("Roof_Daylight",-6.75,.75,13.44,8.34,12.52,.10)
    for x in (-10.91,-2.59):
        box("Roof_Steel",x,.75,12.1,.18,12.65,2.64)
        box("Roof_Iron",x,.75,10.6,.38,12.95,.44,.04)
    for y in (-5.51,7.01):
        box("Roof_Steel",-6.75,y,12.1,8.3,.18,2.64)
    for i in range(5):
        y=-5.5+3.125*i
        box("Roof_Iron",-6.75,y,10.63,8.6,.16,.36,.015)
        box("Roof_Zinc",-6.75,y,10.45,8.6,.26,.05)
        for x in (-10.5,-3.0):
            box("Roof_Steel",x,y,10.3,.75,.52,.22,.035)
    for x in (-8.13,-5.37):
        box("Roof_Steel",x,.75,10.76,.13,12.55,.16,.012)
    for x in (-2.5,2.65,10.8):
        box("Bay_Steel",x,0,10.4,.18,20,.78)
        for z in (10.04,10.75): box("Bay_Iron",x,0,z,.54,20,.12,.02)
        for y in (-9.8,9.8): box("Bay_Steel",x,y,5.15,.42,.38,10.3,.03)
    for i in (-1,1):
        for y in (-8,-4,0,4,8):
            box("Bay_Iron",11.86*i,y,5.25,.24,.2,10.5)
            box("Bay_Steel",11.72*i,y,5.2,.16,.46,10.3,.02)
        for z in (.55,8.85):
            box("Bay_Iron",11.82*i,0,z,.33,19.98,.5,.04)
        for z in (7.72,8.12):
            tube("Bay_Copper",[(11.55*i,-9,z),(11.55*i,8.58,z),(11.48*i,9,z),(11.15*i,9.42,z),(10.76*i,9.5,z),(10.56*i,9.5,z)],.124,16)
            for y in (-7,-2,2,7): box("Bay_Steel",11.58*i,y,z,.46,.19,.42,.04)
        # recessed service strips flanking the central aisle
        x=i*2.86
        box("Deck_Seal",x,0,.074,.46,19.96,.07)
        box("Deck_Safety",i*2.46,0,.107,.103,19.9,.018)
        for j in range(87):
            box("Deck_Steel",x,-9.81+j*.228,.118,.47,.131,.025)
        for y in (-8,-4,0,4,8):
            box("Deck_Iron",0,y,.109,4.78,.032,.014)
            for a in (-2.22,2.22): bolt("Deck_Zinc",a,y,.116,.047,.015)
    for x in (-3.45,3.45):
        box("Door_Teal",x,9.75,4.8,.56,.46,9.6,.05)
        for z in (1.1,3.64,6.0,8.45): box("Door_Zinc",x,9.69,z,.62,.62,.14,.02)
        box("Door_Light",x,9.49,5.54,.18,.08,3.6,.022)
    box("Door_Iron",0,9.65,9.4,7.42,.66,.77,.06)
    for i in range(-7,8):
        box("Door_Safety",i*.43,9.31,9.4,.24,.044,.46)
    # wall inverters, disconnect switches and insulated cables
    for i in (-1,1):
        x = 11.32*i
        for j in range(3):
            y=-6.9+j*1.36
            box("Cab_Teal",x,y,2.95,1.06,1.32,5.66,.07)
            box("Cab_Iron",x-.53*i,y,3.00,.11,1.18,5.22,.03)
            box("Cab_Green",x-.615*i,y,3.29,.085,1.09,4.36,.016)
            box("Cab_Black",x-.685*i,y,4.37,.08,.77,.62,.025)
            box("Cab_Safety",x-.744*i,y,4.37,.065,.18,.43,.025)
            for k in range(6): box("Cab_Iron",x-.68*i,y,1.45+k*.13,.08,.8,.065)
            tube("Cab_Black",[(x,y,5.73),(x,y,6.4),(x+.1*i,y,6.6),(x+.56*i,y,6.78),(x+.62*i,y,7.72)],.065)

def solar(index,y):
    x=-6.73
    pref="PV"+str(index)+"_"
    frame((x,y,0))
    box("Rails_Deck",0,0,.135,6.86,4.42,.16,.044)
    for k in (-1,1):
        box("Rails_Steel",k*2.46,0,.31,.32,4.22,.22,.024)
        for b in (-1,1):
            bolt("Rails_Zinc",k*2.46,1.94*b,.42,.086)
        tube("Rails_Black",[(k*2.46,0,.45),(k*2.46,0,1.28),(k*2.46,.27,1.63),(k*2.46,.5,1.68)],.06)
        for a in (-1,1):
            h=1.83+a*.59
            box(pref+"Stand",k*2.46,a*1.33,.42+h/2,.21,.23,h,.02)
            tube(pref+"Zinc",[(k*2.46,-1.33,.51),(k*2.46,1.33,2.65)],.076)
    frame((x,y,2.45),rx=24)
    box(pref+"Iron",0,0,0,6.62,4.36,.152,.032)
    for i in (-1,1):
        box(pref+"Zinc",3.31*i,0,.04,.095,4.51,.2,.015)
        box(pref+"Zinc",0,2.21*i,.04,6.6,.09,.2,.015)
    box(pref+"Steel",0,0,.08,6.48,4.25,.024)
    for i in range(8):
        for j in range(5):
            cx,cy=(i-3.5)*.806,(j-2)*.846
            pts=[(-.326,-.413),(.326,-.413),(.392,-.347),(.392,.347),(.326,.413),(-.326,.413),(-.392,.347),(-.392,-.347)]
            loft(pref+("Blue" if (i+j*2)%3 else "Indigo"),[[(cx+a,cy+b,h) for a,b in pts] for h in (.093,.118)])
            for off in (-.16,.16): box(pref+"Bus",cx+off,cy,.121,.013,.815,.006)
    for i in (-1,1):
        box(pref+"Zinc",i*1.612,0,.13,.034,4.29,.026)
    box(pref+"Zinc",0,0,.13,.048,4.29,.026)
    frame((x,y,0))
    box(pref+"Black",0,-1.66,.81,1.4,.57,.76,.07)
    box(pref+"Safety",0,-1.952,.81,.62,.05,.43,.014)
    for i in (-1,1):
        tube(pref+"Copper",[(i*.59,-1.73,.77),(i*.96,-1.71,.75),(i*1.21,-1.62,.5),(i*1.38,-1.35,.43),(i*2.4,-1.29,.42)],.04)

def turbine():
    # Axial collector opens through the rear wall. Local Z runs towards the observer.
    frame((6.9,9.94,5.5),rx=90)
    box("Duct_Seal",0,0,-3,7.6,7.6,.2)
    turn("Duct_Black",[(3.59,-3),(3.64,-3),(3.64,.48),(3.14,1.27),(3.04,1.2),(3.51,.4)],n=72,closed=True)
    for i in range(-6,7):
        y=i*.495
        box("Duct_Steel",0,y,-1.55,2*(3.45**2-y*y)**.5,.14,.68,.024)
    for a in (0,1.42,3.52,5.63):
        ring("Duct_Steel",3.68,.36,a,.18)
        ring("Duct_Iron",3.39,.11,a+.13,.15)
    turn("Duct_Iron",[(3.42,.58),(3.57,.58),(3.57,1.3),(3.28,5.7),(3.14,5.7),(3.14,1.32)],n=80,closed=True)
    for i in range(16):
        a=2*pi*i/16
        tube("Duct_Zinc",[(3.55*cos(a),3.55*sin(a),.3),(3.29*cos(a),3.29*sin(a),5.7)],.062)
        bolt("Duct_Black",3.5*cos(a),3.5*sin(a),5.72,.094,.095)
    ring("Duct_Teal",3.59,.44,5.98,.51)
    ring("Duct_Safety",3.61,.18,6.26,.105)
    ring("Duct_Black",3.28,.16,6.61,.82)
    for i in range(8):
        a=i*pi/4
        tube("Duct_Steel",[(.47*cos(a),.47*sin(a),5.49),(3.3*cos(a),3.3*sin(a),5.49)],.062)
    # Twisted, swept airfoil sections on a balanced eight-blade rotor.
    frame((6.9,3.37,5.5),rx=90)
    for blade in range(8):
        loops=[]
        for j in range(10):
            t=j/9
            r=.56+2.43*t
            a=blade*pi/4+t*t*.23
            chord=.29+.65*sin(t*pi*.75)+.06*t
            twist=.86-.58*t
            section=[]
            for k in range(16):
                th=k*pi/8
                u=.5*chord*cos(th)
                v=.078*sin(th)*(1-.35*cos(th))+.046*sin(th)**2
                tangent=u*cos(twist)-v*sin(twist)
                z=u*sin(twist)+v*cos(twist)
                section.append((r*cos(a)-tangent*sin(a),r*sin(a)+tangent*cos(a),z))
            loops.append(section)
        loft("Axial_Rotor",loops,smooth=True)
    turn("Axial_Rotor",[(.54,-.42),(.81,-.31),(.81,.25),(.66,.43),(.55,.49)])
    turn("Axial_Nacelle",[(.48,.47),(.55,.52),(.52,.68),(.31,.81),(.17,.83)])
    ring("Axial_Safety",.57,.09,.57,.14)
    for i in range(8):
        a=pi*i/4
        bolt("Axial_Zinc",.41*cos(a),.41*sin(a),.755,.045,.035)
    ring("Duct_Zinc",3.36,.25,.78,.22)
    for i in range(24):
        a=pi*i/12
        bolt("Duct_Black",3.236*cos(a),3.236*sin(a),.89,.068,.065)
    for r in (1.24,1.86,2.48,3.1):
        ring("Guard_Iron",r,.032,.944,.04)
    for i in range(8):
        a=pi*i/4
        tube("Guard_Iron",[(.56*cos(a),.56*sin(a),.92),(3.24*cos(a),3.24*sin(a),.92)],.035)
    frame((6.9,3.37,0))
    box("Axial_Base",0,0,.29,6.82,2.18,.43,.07)
    for s in (-1,1):
        box("Axial_Tower",s*2.4,0,1.84,.6,1.1,2.8,.08)
        box("Axial_Safety",s*2.4,0,1.64,.65,1.16,.32,.025)
        box("Duct_Iron",s*2.45,3.2,1.91,.52,.74,3.83,.033)
    box("Duct_Teal",0,-.36,1.31,3.55,1.12,1.72,.09)
    box("Duct_Black",0,-.96,1.31,3.23,.12,1.44,.018)
    for i in range(10): box("Duct_Steel",-.65,-1.04,.8+i*.114,1.58,.06,.045)
    frame((7.61,2.26,1.33),rx=90)
    bolt("Axial_Safety",0,0,0,.435,.094,40)
    bolt("Axial_Red",0,0,.06,.282,.22,40)
    for x in (5.52,8.52):
        frame((x,1.64,0))
        box("Foot_Iron",0,0,.16,.66,.66,.21,.025)
        bolt("Foot_Safety",0,0,.19,.155,1.19,20)
        bolt("Foot_Black",0,0,1.1,.161,.2,20)

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.unit_settings.system='NONE'
    enclosure()
    solar(1,-2.16)
    solar(2,3.55)
    turbine()
    colors={**PAINT,'Datum':'52636A','Rotor':'D1DAD9','Nacelle':'395159','Tower':'66818A','Base':'3B4B54','Stand':'819198','Bus':'85A0B1'}
    mats={}
    total=0
    for name,(verts,faces,shading) in groups.items():
        data=bpy.data.meshes.new(name)
        data.from_pydata(verts,[],faces)
        for f,s in zip(data.polygons,shading): f.use_smooth=s
        bm=bmesh.new()
        bm.from_mesh(data)
        assert all(e.is_manifold for e in bm.edges),name
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bmesh.ops.triangulate(bm,faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
        data.update()
        assert 0<len(data.polygons)<=20000 and all(f.area>1e-12 for f in data.polygons),name
        total+=len(data.polygons)
        uv=data.uv_layers.new(name='UV')
        for f in data.polygons:
            drop=max(range(3),key=lambda k:abs(f.normal[k]))
            for idx in f.loop_indices:
                v=data.vertices[data.loops[idx].vertex_index].co
                uv.data[idx].uv=[.5+v[k]*.03 for k in range(3) if k!=drop]
        key=name.split('_')[1]
        if key not in mats:
            mat=bpy.data.materials.new(key)
            mat.diffuse_color=tuple(((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(colors[key]))+(1,)
            mats[key]=mat
        data.materials.append(mats[key])
        obj=bpy.data.objects.new(name,data)
        scene.collection.objects.link(obj)
        center=V([(max(a)+min(a))*.5 for a in zip(*verts)])
        data.transform(Matrix.Translation(-center))
        obj.location=center
        print('PART',name,len(data.polygons))
    print('HATCH',len(groups),total)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/export/HatchWorks.glb'),export_format='GLB',export_yup=True,export_animations=False)
    scene.render.engine='BLENDER_WORKBENCH'
    scene.display.shading.color_type='MATERIAL'
    scene.display.shading.light='STUDIO'
    scene.display.shading.show_cavity=True
    scene.display.shading.cavity_type='BOTH'
    scene.view_settings.view_transform='Standard'
    camera=bpy.data.objects.new('Inspection',bpy.data.cameras.new('Inspection'))
    scene.camera=camera
    scene.collection.objects.link(camera)
    camera.location=(0,-9.9,5.6)
    camera.rotation_euler=(V((0,3,4.9))-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.lens=15.5
    scene.render.resolution_percentage=100
    scene.render.resolution_x=1120
    scene.render.resolution_y=630
    scene.render.filepath=str(ROOT/'build/hatch-works.png')
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/HatchWorks.blend'),compress=True)
    bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    main()
