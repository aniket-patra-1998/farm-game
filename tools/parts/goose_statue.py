import bpy, math, sys
from mathutils import Vector as V, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def spline(P,n):
    out=[]
    m=len(P)
    for i in range(m-1):
        a=P[max(i-1,0)];b=P[i];c=P[i+1];d=P[min(i+2,m-1)]
        for k in range(n):
            t=k/n; out.append(tuple(0.5*((2*b[j])+(-a[j]+c[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(-a[j]+3*b[j]-3*c[j]+d[j])*t**3) for j in range(len(b))))
    out.append(tuple(P[-1])); return out
objs=[]
def mesh(name,vs,fs):
    me=bpy.data.meshes.new(name); me.from_pydata(vs,[],fs); me.update()
    for p in me.polygons: p.use_smooth=True
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); objs.append(o); return o
def loft(name,P,n=5,sides=16):
    # P: x (forward), z (up), half width, half height ; in the plane y=y0
    S=spline(P,n); vs=[];fs=[]
    for i,(x,z,w,h) in enumerate(S):
        a=S[max(i-1,0)];b=S[min(i+1,len(S)-1)]
        t=V((b[0]-a[0],0,b[1]-a[1])).normalized(); up=V((-t.z,0,t.x))
        for k in range(sides):
            q=2*math.pi*k/sides
            vs.append(V((x,0,z))+V((0,1,0))*math.cos(q)*max(w,.0015)+up*math.sin(q)*max(h,.0015))
    r=len(S)
    for i in range(r-1):
        for k in range(sides):
            fs.append((i*sides+k,i*sides+(k+1)%sides,(i+1)*sides+(k+1)%sides,(i+1)*sides+k))
    fs.append(tuple(range(sides-1,-1,-1))); fs.append(tuple((r-1)*sides+k for k in range(sides)))
    return mesh(name,vs,fs)
def feather(root,tip,face,width,bend,thick=.016,n=8):
    # a blade from root to tip, broad side facing `face`, arched by bend along `face`
    ax=(tip-root); L=ax.length; ax.normalize(); face=(face-ax*face.dot(ax)).normalized(); side=ax.cross(face)
    vs=[];fs=[]
    for i in range(n+1):
        t=i/n; w=width*(.55+.45*math.sin(min(t*1.5,1)*math.pi/2))*math.sqrt(max(1-(max(t-.55,0)/.45)**2,0))+.001
        c=root+ax*L*t+face*bend*math.sin(t*math.pi*.5)**2*L
        for (s,f) in [(-1,0),(-.5,.75),(0,1),(.5,.75),(1,0),(0,-.4)]:
            vs.append(c+side*w*s+face*thick*f*(1-.5*t))
    for i in range(n):
        for k in range(6): fs.append((i*6+k,i*6+(k+1)%6,(i+1)*6+(k+1)%6,(i+1)*6+k))
    fs.append((5,4,3,2,1,0)); fs.append(tuple(n*6+k for k in range(6)))
    return mesh("f",vs,fs)
# body + neck + head + bill: one flowing line (x forward, z up)
loft("body",[(-.40,.33,.012,.008),(-.33,.325,.06,.022),(-.22,.31,.115,.075),(-.08,.30,.15,.125),(.06,.325,.15,.14),(.17,.385,.115,.115),(.225,.47,.07,.072),(.225,.56,.048,.05),(.205,.645,.041,.043),(.215,.725,.041,.044),(.262,.782,.05,.052),(.322,.795,.05,.046),(.365,.782,.034,.03),(.41,.767,.03,.019),(.455,.757,.022,.011),(.468,.754,.006,.004)],4,14)
# tail fan
for k in range(-3,4):
    a=k*.17
    feather(V((-.28,k*.014,.335)),V((-.28-.2*math.cos(a),.2*math.sin(a),.385-.012*abs(k))),V((0,0,1)),.032,.05)
# wings, lifted
flat=lambda d,o:(d-o*d.dot(o)*.9).normalized()
for s in (-1,1):
    sh=V((.09,s*.115,.40)); el=V((.03,s*.27,.60)); wr=V((.09,s*.41,.77))   # shoulder, elbow, wrist
    out=V((.75,s*.8,-.1)).normalized()
    N=9
    def arm(t):
        return (sh.lerp(el,t*2) if t<.5 else el.lerp(wr,t*2-1))
    # long flight feathers, fanned from low and back to high and up
    for i in range(11):
        t=i/10; r=arm(.12+.88*t)
        ang=math.radians(-12+92*t**1.15); L=.27+.17*math.sin(t*math.pi*.62)
        d=flat(V((-math.cos(ang)*.72,s*(.62+.12*t)*(1-.35*t),math.sin(ang))).normalized(),out)
        feather(r-out*.012,r+d*L-out*.004,out,.05,-.07)
    for i in range(9):
        t=i/8; r=arm(.08+.9*t); ang=math.radians(-6+84*t**1.15)
        d=flat(V((-math.cos(ang)*.72,s*(.62+.12*t)*(1-.35*t),math.sin(ang))).normalized(),out)
        feather(r+out*.012,r+d*(.17+.05*t)+out*.014,out,.042,-.05)
    for i in range(7):
        t=i/6; r=arm(.04+.9*t); ang=math.radians(0+76*t**1.15)
        d=flat(V((-math.cos(ang)*.72,s*(.62+.12*t)*(1-.35*t),math.sin(ang))).normalized(),out)
        feather(r+out*.03,r+d*(.10+.03*t)+out*.032,out,.04,-.04)
    # the arm: a smooth tapering tube
    pts=[sh+V((-.03,-s*.05,-.06)),sh,sh.lerp(el,.55),el,el.lerp(wr,.5),wr,wr+V((.0,s*.012,.035))]
    rad=[.05,.052,.042,.036,.032,.027,.006]
    S=spline([tuple(p)+(q,) for p,q in zip(pts,rad)],5); vs=[];fs=[]
    for i,p in enumerate(S):
        a=V(S[max(i-1,0)][:3]);b=V(S[min(i+1,len(S)-1)][:3]); t=(b-a).normalized(); u=t.cross(V((1,0,0))).normalized(); w=t.cross(u)
        for k in range(10):
            q=2*math.pi*k/10; vs.append(V(p[:3])+(u*math.cos(q)+w*math.sin(q))*max(p[3],.003))
    for i in range(len(S)-1):
        for k in range(10): fs.append((i*10+k,i*10+(k+1)%10,(i+1)*10+(k+1)%10,(i+1)*10+k))
    mesh("arm",vs,fs)
    # leg and webbed foot
    y=s*.06; fx=.02
    bpy.ops.mesh.primitive_cone_add(vertices=10,radius1=.017,radius2=.034,depth=.19,location=(fx,y,.12)); objs.append(bpy.context.object)
    toes=[V((fx+.12,y+s*.055,.008)),V((fx+.15,y,.008)),V((fx+.12,y-s*.045,.008))]
    h=V((fx-.03,y,.008)); up=V((0,0,.026))
    vs=[h,h+up]+[q for t in toes for q in (t,t+V((0,0,.008)))]+[V((fx,y,.045))]
    fs=[(8,3,5),(8,5,7),(8,1,3),(8,7,1),(1,0,2,3),(3,2,4,5),(5,4,6,7),(7,6,0,1),(0,6,4,2)]
    mesh("foot",vs,fs)
for o in objs:
    bpy.context.view_layer.objects.active=o; o.select_set(True)
bpy.ops.object.join(); g=bpy.context.object; g.name="golden_goose_statue"
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
# cast in one piece: every feather welded into one skin with soft edges, so nothing thin or overlapping flickers
for kind,kw in (("REMESH",dict(mode="VOXEL",voxel_size=.0075,use_smooth_shade=True)),("SMOOTH",dict(factor=.5,iterations=4)),("DECIMATE",dict(ratio=.026))):
    m=g.modifiers.new(kind,kind)
    for k,v in kw.items(): setattr(m,k,v)
    bpy.ops.object.modifier_apply(modifier=m.name)
for p in g.data.polygons: p.use_smooth=True
print("TRIS",sum(len(p.vertices)-2 for p in g.data.polygons), [round(x,3) for x in g.dimensions])
bpy.ops.export_scene.gltf(filepath="/tmp/scratch/goose/goose_statue.glb",use_selection=True,export_yup=True,export_materials="NONE")
# preview
m=bpy.data.materials.new("g"); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(.85,.46,.07,1); b.inputs["Metallic"].default_value=.75; b.inputs["Roughness"].default_value=.33
g.data.materials.clear(); g.data.materials.append(m)
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(.75,.82,.9,1); w.node_tree.nodes["Background"].inputs[1].default_value=.8
l=bpy.data.lights.new("s","SUN"); l.energy=3.5; lo=bpy.data.objects.new("s",l); lo.rotation_euler=(.7,.3,.5); sc.collection.objects.link(lo)
sc.render.engine="CYCLES"; sc.cycles.samples=16; sc.cycles.use_denoising=False; sc.render.resolution_x=420; sc.render.resolution_y=460
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type="ORTHO"; cam.data.ortho_scale=1.45
for i,a in enumerate((35,100,-20)):
    r=math.radians(a); d=V((math.cos(r)*.85,-math.sin(r)*.85,.52)).normalized(); c=V((0,0,.52)); cam.location=c+d*5; cam.rotation_euler=(-d).to_track_quat("-Z","Y").to_euler()
    sc.render.filepath=f"/tmp/scratch/goose/p{i}.png"; bpy.ops.render.render(write_still=True)
