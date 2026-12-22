extends Node3D
## North Atlantic coast relay, all distances in metres. Static geometry batches by material.
var mats = {}
var packed = {}
var batches = {}
var props = {}
var obstacles = []
var red_drums = []
var footprints = Image.create(1024,1024,false,Image.FORMAT_L8)
var env = Environment.new()
var sun = DirectionalLight3D.new()
var rng = RandomNumberGenerator.new()
var terminal_lamp
var world = StaticBody3D.new()
var waypoints = PackedVector3Array()

const WHITE=Color("edeae1")
const ORANGE=Color("f98c36")
const STEEL=Color("4d5757")

func build():
    rng.seed=54809
    footprints.fill(Color.WHITE)
    add_child(world)
    _atmosphere()
    _materials()
    _coast()
    _buildings()
    _equipment()
    _perimeter()
    _dress()
    _relay()
    _flush()
    _instances()
    footprints.generate_mipmaps()
    mats.road.set_shader_parameter("shadow_tex",ImageTexture.create_from_image(footprints))
    for z in range(-26,29,4):
        for x in range(-16,18,4):
            if clear_at(Vector3(x,0,z),.78):
                waypoints.append(Vector3(x,0,z))
    print("Navigation points ",waypoints.size())

func _atmosphere():
    var w = WorldEnvironment.new()
    env.background_mode=Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.radiance_size=Sky.RADIANCE_SIZE_256
    var s = ShaderMaterial.new()
    s.shader=preload("res://level/sky.gdshader")
    s.set_shader_parameter("pano",preload("res://surface/evening_road_01_puresky.hdr"))
    s.set_shader_parameter("terrain",preload("res://surface/variance.png"))
    env.sky.sky_material=s
    env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_color=Color("a6b8d1")
    env.ambient_light_sky_contribution=.74
    env.ambient_light_energy=.52
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=1.0
    env.tonemap_white=5.2
    env.fog_enabled=true
    env.fog_light_color=Color("abc3dd")
    env.fog_light_energy=.74
    env.fog_density=.0054
    env.fog_sky_affect=.05
    env.fog_sun_scatter=.075
    env.fog_aerial_perspective=.076
    env.adjustment_enabled=true
    env.adjustment_contrast=1.12
    env.adjustment_saturation=.89
    w.environment=env
    add_child(w)
    sun.light_color=Color("ffd099")
    sun.light_energy=2.24
    sun.shadow_enabled=true
    sun.shadow_bias=.054
    sun.shadow_normal_bias=1.08
    sun.directional_shadow_max_distance=66.
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_split_1=.26
    sun.directional_shadow_blend_splits=true
    sun.rotation_degrees=Vector3(-18,-135,0)
    add_child(sun)

func _solid(col:Color,met:float=0.,rough:float=.64,glow:float=0.) -> StandardMaterial3D:
    var m=StandardMaterial3D.new()
    m.albedo_color=col
    m.roughness=rough
    m.metallic=met
    if glow>0:
        m.emission_enabled=true
        m.emission=col
        m.emission_energy_multiplier=glow
    return m

func _pbr(key:String, tex:String, kind:int, tile:float, tint:Color):
    var m=ShaderMaterial.new()
    m.shader=preload("res://level/matter.gdshader")
    for pair in [["color_tex","d"],["nrm_tex","n"],["orm_tex","arm"]]:
        m.set_shader_parameter(pair[0], load("res://surface/"+tex+"_"+pair[1]+".jpg"))
    m.set_shader_parameter("noise_tex",preload("res://surface/variance.png"))
    m.set_shader_parameter("tile",tile)
    m.set_shader_parameter("kind",kind)
    m.set_shader_parameter("tint",tint)
    mats[key]=m

func _materials():
    _pbr("road","asphalt_04",1,4.8,Color("bdc2cb"))
    _pbr("wall","concrete_wall_007",3,4.8,Color("e1e5ed"))
    _pbr("stone","concrete_wall_009",2,4.6,Color("cbd0d4"))
    _pbr("iron","concrete_wall_007",0,2.2,Color("839396"))
    _pbr("bone","concrete_wall_009",0,4.,Color("fbfffc"))
    _pbr("red","rusty_painted_metal",0,2.45,Color(2.05,.69,.29))
    _pbr("teal","rusty_painted_metal",0,2.45,Color(.49,1.12,1.22))
    _pbr("tread","metal_plate",0,1.1,Color("ebf6f8"))
    var barrier=ShaderMaterial.new()
    barrier.shader=preload("res://level/concrete.gdshader")
    var folder="res://scans/concrete_road_barrier_02/textures/concrete_road_barrier_02_"
    barrier.set_shader_parameter("base",load(folder+"diff_2k.jpg"))
    barrier.set_shader_parameter("detail_n",load(folder+"nor_gl_2k.jpg"))
    barrier.set_shader_parameter("rust",load(folder+"arm_2k.jpg"))
    barrier.set_shader_parameter("grit",preload("res://surface/variance.png"))
    barrier.set_shader_parameter("scars",preload("res://surface/spalling.png"))
    mats.barrier=barrier
    mats.black=_solid(Color("1d2426"),.35,.45)
    mats.sign=_solid(Color("222826"),.02,.88)
    mats.steel=_solid(STEEL,.68,.43)
    mats.bright=_solid(Color("b2b8b8"),.68,.38)
    mats.cable=_solid(Color("242527"),.22,.68)
    mats.strip=_solid(Color("c2642f"),.44,.48)
    mats.yellow=_solid(Color("f3aa37"),.4,.47)
    mats.glass=_solid(Color("26343a"),.66,.11)
    mats.amber=_solid(Color("ff6613"),0,.26,3.)
    mats.green=_solid(Color("92ffcc"),0,.3,2.)
    mats.lit=_solid(Color("ffe5bc"),0,.3,3.)
    mats.white=_solid(WHITE,.22,.59)

func _batch(mesh:Mesh,xf:Transform3D,mat:String):
    # Cull independently in 20m cells.
    var key = mat+str(floori(xf.origin.x/20.))+","+str(floori(xf.origin.z/20.))
    if not batches.has(key):
        var st=SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(mats[mat])
        batches[key]=st
    batches[key].append_from(mesh,0,xf)
func _flush():
    for st in batches.values():
        var n=MeshInstance3D.new()
        n.mesh=st.commit()
        add_child(n)
    batches.clear()

func box(p:Vector3,sz:Vector3,m:String,collision=false,yaw:float=0):
    var mesh=BoxMesh.new()
    mesh.size=sz
    _batch(mesh,Transform3D(Basis(Vector3.UP,yaw),p),m)
    if collision: solid(p,sz,yaw)
func solid(p:Vector3,sz:Vector3,yaw:float=0.,block=true):
    var c=CollisionShape3D.new()
    c.shape=BoxShape3D.new()
    c.shape.size=sz
    c.position=p
    c.rotation.y=yaw
    world.add_child(c)
    if block and p.y-sz.y*.5<.5:
        obstacles.append([p,sz*.5,yaw])
        var center=Vector2(p.x,p.z)
        var half=Vector2(sz.x,sz.z)*.5
        var ext=Vector2(abs(cos(yaw))*half.x+abs(sin(yaw))*half.y,abs(cos(yaw))*half.y+abs(sin(yaw))*half.x)
        var a=Vector2i((center-ext)*12.8)+Vector2i(512,512)
        var b=Vector2i((center+ext)*12.8)+Vector2i(513,513)
        if abs(sin(yaw*2))<.02:
            footprints.fill_rect(Rect2i(a,b-a),Color.BLACK)
        else:
            for x in range(max(0,a.x),min(1024,b.x)):
                for y in range(max(0,a.y),min(1024,b.y)):
                    var r=((Vector2(x,y)-Vector2(512,512))/12.8-center).rotated(yaw).abs()
                    if r.x<=half.x and r.y<=half.y: footprints.set_pixel(x,y,Color.BLACK)
func clear_at(p:Vector3,r=.6):
    for o in obstacles:
        var Vector3=(p-o[0]).rotated(Vector3.UP,-o[2]).abs()
        if Vector3.x<o[1].x+r and Vector3.z<o[1].z+r:return false
    return true
func pipe(a:Vector3,b:Vector3,r:float,m:String="steel",sides:int=8,r2:float=-1.):
    if a.distance_squared_to(b)<.000001:return
    var cy=CylinderMesh.new()
    cy.top_radius=r if r2<0 else r2
    cy.bottom_radius=r
    cy.height=a.distance_to(b)
    cy.radial_segments=sides
    cy.rings=0
    var up=a.direction_to(b)
    var right=up.cross(Vector3.FORWARD if abs(up.z)<.94 else Vector3.RIGHT).normalized()
    _batch(cy,Transform3D(Basis(right,up,right.cross(up)),a.lerp(b,.5)),m)

func wire(a:Vector3,b:Vector3,sag:float=.5,r:float=.022,mat="cable"):
    var prev=a
    for i in range(1,13):
        var t=i/12.
        var here=a.lerp(b,t)+Vector3.DOWN*(4.*t*(1.-t)*sag)
        pipe(prev,here,r,mat,5)
        prev=here

func label(txt:String,p:Vector3,size:float,yaw:float=0.,col:Color=WHITE,mono=false):
    var n=Label3D.new()
    n.text=txt
    n.font=preload("res://ui/IBMPlexMono-Medium.ttf") if mono else preload("res://ui/BarlowCondensed-ExtraBold.ttf")
    n.font_size=100
    n.pixel_size=size/73.
    n.modulate=col
    n.outline_size=0
    n.shaded=true
    n.rotation.y=yaw
    n.position=p
    n.double_sided=false
    n.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    n.alpha_scissor_threshold=.45
    add_child(n)
    return n
func scan(id:String,p:Vector3,yaw:float=0.,scale_by:float=1.,variant:int=-1):
    if not packed.has(id):packed[id]=load("res://scans/"+id+"/"+id+".gltf")
    var obj=packed[id].instantiate()
    if id=="old_military_crate":
        for c in obj.get_children():
            if c.name.ends_with("_b"):c.free()
    if variant>=0:
        var kids=obj.get_children()
        var which=variant%kids.size()
        for i in kids.size():
            if i!=which:kids[i].free()
    var bounds=AABB()
    for c in obj.get_children():
        if c is MeshInstance3D:
            var a=c.transform*c.get_aabb()
            bounds=a if not bounds.has_surface() else bounds.merge(a)
    var root=Node3D.new()
    add_child(root)
    root.add_child(obj)
    obj.position=-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
    root.position=p
    root.scale=Vector3.ONE*scale_by
    root.rotation.y=yaw
    for c in obj.get_children():
        if not c is MeshInstance3D:continue
        if id=="concrete_road_barrier_02":
            c.material_override=mats.barrier
        if id in ["coast_rocks_03","coastal_cliff_02","coastal_cliff_04","rock_moss_set_01","grass_medium_02","shrub_02"]:
            c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            c.lod_bias=.25 if id.begins_with("coast") else .49
            if id.begins_with("coast"):
                var mat=c.get_active_material(0)
                if mat is BaseMaterial3D:
                    mat.albedo_color=Color("758185")
                    mat.metallic=0.
                    mat.roughness=1.
                    mat.metallic_specular=.12
                    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
        if id=="shrub_02":c.visibility_range_end=24
        if id=="grass_medium_02":c.visibility_range_end=19
        if id in ["grass_medium_02","wooden_military_crate","metal_jerrycan_green","barrel_03","Barrel_01","concrete_road_barrier_02"]:
            var key=[c.mesh,c.get_active_material(0),floori(p.x/22.),floori(p.z/22.)]
            if not props.has(key):props[key]=[]
            props[key].append(c)
    return root

func _instances():
    for group in props.values():
        if group.size()<2:continue
        var mm=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.mesh=group[0].mesh
        mm.instance_count=group.size()
        var n=MultiMeshInstance3D.new()
        n.multimesh=mm
        n.material_override=group[0].material_override
        n.cast_shadow=group[0].cast_shadow
        n.visibility_range_end=group[0].visibility_range_end
        n.lod_bias=group[0].lod_bias
        add_child(n)
        for i in group.size():
            mm.set_instance_transform(i,group[i].global_transform)
            group[i].free()
    props.clear()

func light(p:Vector3,col:Color,strength:float,r:float):
    var lamp=OmniLight3D.new()
    lamp.position=p
    lamp.light_color=col
    lamp.light_energy=strength
    lamp.omni_range=r
    add_child(lamp)
    return lamp

func _coast():
    box(Vector3(0,-.61,0),Vector3(39,1.2,61),"road")
    solid(Vector3(0,-.65,0),Vector3(39,1.3,61),0.,false)
    box(Vector3(0,-2.7,0),Vector3(38.9,4.75,60.9),"stone")
    var sea=MeshInstance3D.new()
    sea.mesh=PlaneMesh.new()
    sea.mesh.size=Vector2(1100,1100)
    sea.mesh.subdivide_width=112
    sea.mesh.subdivide_depth=112
    var surf=ShaderMaterial.new()
    surf.shader=preload("res://level/sea.gdshader")
    surf.set_shader_parameter("chop",preload("res://surface/variance.png"))
    sea.material_override=surf
    sea.position.y=-4.9
    sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sea)
    scan("coastal_cliff_04",Vector3(35,-5.8,0),PI*.5,.96)
    scan("coastal_cliff_02",Vector3(4,-5.4,-45),.03,1.23)
    scan("coastal_cliff_04",Vector3(6,-5.5,47),PI,.85)
    scan("coastal_cliff_02",Vector3(-67,-5.9,-39),1.1,1.47)
    scan("coastal_cliff_04",Vector3(-126,-6.,5),2.,2.4)
    scan("coast_rocks_03",Vector3(-35,-5.85,-13),1.7,1.28)
    scan("coast_rocks_03",Vector3(-29,-5.77,19),2.3,.83)
    # Background silhouettes are part of the sky shader.
    for i in range(24):
        var x=-21.5 if i<12 else 21.7
        scan("rock_moss_set_01",Vector3(x,-3.9,rng.randf_range(-29.,29.)),i*2.23,rng.randf_range(1.,2.7),i)
func _buildings():
    # The open central road connects the battery to the array. Side alleys have deep cover.
    building(Vector3(13.25,0,19.5),Vector3(12.5,6.6,21.),"04",true)
    building(Vector3(6.,0,-19.5),Vector3(16.,7.5,11.),"07",true)
    building(Vector3(-14.5,0,-10.7),Vector3(8.,4.2,12.),"03",false)
    building(Vector3(16.,0,-3.),Vector3(7.,4.35,11.),"05",false)
    building(Vector3(-10.,0,33.),Vector3(17.,4.8,6.),"01",false)
    building(Vector3(-7.,0,-33.5),Vector3(23.,5.8,7.5),"02",false)
    # Long face of the deployment hangar.
    var side=-PI/2.
    box(Vector3(6.94,2.31,18.),Vector3(.11,4.6,5.6),"black")
    for j in 24:box(Vector3(6.87,.105+j*.182,18.),Vector3(.07,.17,5.28),"iron")
    for z in [15.23,20.77]:
        box(Vector3(6.83,2.22,z),Vector3(.24,4.45,.16),"strip")
        bollard(Vector3(6.35,0,z))
    label("04",Vector3(6.82,2.,18.),1.6,side)
    box(Vector3(6.84,4.98,18.),Vector3(.108,.64,5.88),"sign")
    label("EQUIPMENT    /    04",Vector3(6.77,4.98,18.),.32,side,WHITE,true)
    box(Vector3(6.849,3.061,24.52),Vector3(.08,.73,3.78),"black")
    label("NORTH PIER",Vector3(6.79,3.062,24.5),.27,side,WHITE,true)
    for gate in [10.64,21.72]:
        var loc=Vector3(6.58,1.87,gate+.31)
        box(loc,Vector3(.076,.695,.91),"black")
        box(loc+Vector3(-.055,.18,0),Vector3(.04,.21,.85),"yellow")
        label("CAUTION",loc+Vector3(-.09,.188,0),.11,side,Color("181717"))
        label("HIGH VOLTAGE",loc+Vector3(-.09,-.111,0),.078,side,WHITE,true)
    for z in [11.2,12.7,22.2,26.8]:
        scan("exterior_aircon_unit",Vector3(6.61,3.8,z),side,1.22,int(z)%2)
        pipe(Vector3(6.65,.15,z-.45),Vector3(6.65,4.,z-.45),.055,"steel")
        scan("power_box_01",Vector3(6.73,1.3,z),side)
    for h in [5.69,6.04]:
        pipe(Vector3(6.74,h,9.28),Vector3(6.74,h,29.84),.105,"strip",12)
        for z in range(10,31,3):pipe(Vector3(6.74,h,z),Vector3(6.74,h,z+.075),.148,"steel",12)
    # Long observation ribbon across the control building.
    box(Vector3(6,5.85,-13.94),Vector3(15.25,1.52,.14),"black")
    for i in range(12):
        box(Vector3(-.94+1.26*i,5.88,-13.85),Vector3(1.18,1.37,.05),"glass")
        if i in [1,2,6,10]:box(Vector3(-.94+1.26*i,6.32,-13.8),Vector3(.92,.042,.021),"lit")
    box(Vector3(6,6.93,-13.73),Vector3(16.3,.27,.88),"stone")
    label("SIGNAL   STATION",Vector3(6.1,4.4,-13.91),.43,0.,WHITE,true)
    label("07",Vector3(10.92,2.44,-13.94),1.82)
    for x in [0.,.39,.8,11.8,12.2,12.6]:
        pipe(Vector3(x,0,-13.7),Vector3(x,4.8,-13.7),.128,"iron",12)
        for y in [1.2,3.98]:pipe(Vector3(x,y,-13.7),Vector3(x,y+.08,-13.7),.17,"strip",12)
    for x in [-7.,-6.,-5.]:
        scan("exterior_aircon_unit",Vector3(x,3.2,-29.46),0.,1.,int(abs(x))%2)
    # Suspended fuel lines between service wings.
    for z in [4.55,7.]:
        for x in [9.38,18.1]:
            box(Vector3(x,2.48,z),Vector3(.19,5.,.22),"iron",true)
            box(Vector3(x,.58,z),Vector3(.46,1.16,.49),"stone",true)
            box(Vector3(x,4.73,z),Vector3(1.2,.21,.28),"strip")
        box(Vector3(13.8,4.68,z),Vector3(9.32,.2,.26),"steel")
    for x in [9.02,9.6,10.18]:
        pipe(Vector3(x,5.,1.6),Vector3(x,5.,9.29),.204,"iron",14)
    dish(Vector3(5.4,7.9,-19.5),6.15,-.64,.41)
    dish(Vector3(-12.9,4.75,-11.),2.75,.39,.51)
    mast(Vector3(-14.9,0.,1.52),17.)
    mast(Vector3(15.8,4.9,-3.),11.)
    mast(Vector3(-20,2.,-54.),22.)
    wire(Vector3(-14.9,10,1.52),Vector3(-12.7,5.7,-10.7),1.4,.035)
    wire(Vector3(-14.9,9.8,1.52),Vector3(-12.45,5.8,-10.7),1.55,.025)
    wire(Vector3(-14.9,9.6,1.52),Vector3(7.2,7.12,9.23),2.75,.039)
    wire(Vector3(-14.9,9.49,1.52),Vector3(7.2,7.21,9.3),2.5,.023)
    wire(Vector3(15.8,11.,-3.),Vector3(12.8,8.6,-19.),1.95)
    wire(Vector3(-13.21,6.8,-11.),Vector3(3.8,9.,-19.5),2.)

func building(p:Vector3,sz:Vector3,id:String,tall:bool):
    var h=sz.y
    var x=sz.x*.5
    var z=sz.z*.5
    box(p+Vector3.UP*h*.5,sz,"wall",true)
    box(p+Vector3.UP*.24,Vector3(sz.x+.12,.48,sz.z+.12),"stone")
    box(p+Vector3.UP*(h-.63),Vector3(sz.x+.12,.53,sz.z+.12),"iron")
    box(p+Vector3.UP*(h-.27),Vector3(sz.x+.16,.11,sz.z+.16),"strip")
    box(p+Vector3.UP*h,Vector3(sz.x+.5,.29,sz.z+.5),"stone")
    box(p+Vector3.UP*(h+.185),Vector3(sz.x+.58,.092,sz.z+.58),"steel")
    for side in [-1,1]:
        for end in [-1,1]:
            var post=p+Vector3(x*side,.0,z*end)
            pipe(post,post+Vector3.UP*h,.096,"steel",10)
        for i in range(floori(sz.z/4.5)):
            box(p+Vector3(x*side,h*.5,-z+.45+4.5*i),Vector3(.16,h,.14),"stone")
        for i in range(floori(sz.x/3.9)):
            box(p+Vector3(-x+.34+3.9*i,h*.5,z*side),Vector3(.15,h,.14),"stone")
    if id!="07":
        var d=p+Vector3(-x*.41,0.,z+.08)
        box(d+Vector3.UP*1.56,Vector3(3.49,3.12,.12),"black")
        box(d+Vector3(0,1.49,.09),Vector3(3.26,2.98,.07),"red")
        for j in range(15):box(d+Vector3(0,.145+j*.2,.14),Vector3(3.26,.026,.034),"steel")
        box(d+Vector3(0,3.18,.1),Vector3(3.77,.18,.64),"iron")
        box(d+Vector3(0,3.04,.22),Vector3(1.08,.075,.135),"lit")
        label(id,p+Vector3(x*.5,2.15,z+.122),1.3)
        label("SECURE   AREA",p+Vector3(x*.5,1.42,z+.13),.15,0.,ORANGE,true)
    if tall:
        rail(p+Vector3(-x,h+.24,z),p+Vector3(x,h+.24,z),true)
        rail(p+Vector3(-x,h+.24,-z),p+Vector3(-x,h+.24,z),true)
    for i in 3:
        var chimney=p+Vector3(x*.65+i*.55,h+.2,-.5)
        pipe(chimney,chimney+Vector3.UP*1.8,.19,"iron",12)
        pipe(chimney+Vector3.UP*1.7,chimney+Vector3.UP*1.84,.234,"bright",12)

func dish(p:Vector3,r:float,yaw:float,tilt:float):
    var o=p+Vector3.UP*(r+1.6)
    var ax=Vector3.FORWARD.rotated(Vector3.UP,yaw+PI)*cos(tilt)+Vector3.UP*sin(tilt)
    var rt=Vector3.UP.cross(ax).normalized()
    var up=ax.cross(rt)
    pipe(p,p+Vector3.UP*.84,r*.58,"stone",24)
    pipe(p+Vector3.UP*.82,o,r*.275,"iron",22,r*.16)
    for i in 4:
        pipe(p+Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)*r*.47,o,.115,"steel")
    pipe(o-ax*(r*.32),o+ax*.2,r*.245,"iron",20)
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(mats.bone)
    mats.bone.set_shader_parameter("tile",5.3)
    var rings=6
    var sectors=40
    for i in range(sectors):
        var angle=i*TAU/sectors
        var a=rt*cos(angle)+up*sin(angle)
        var b=rt*cos(angle+TAU/sectors)+up*sin(angle+TAU/sectors)
        for j in range(rings):
            var x=j/float(rings)
            var y=(j+1)/float(rings)
            var a1=o+a*x*r+ax*r*x*x*.29
            var a2=o+a*y*r+ax*r*y*y*.29
            var b1=o+b*x*r+ax*r*x*x*.29
            var b2=o+b*y*r+ax*r*y*y*.29
            for q in [a1,b1,b2,a1,b2,a2]:
                var off=q-o
                var normal=(ax-(off-ax*off.dot(ax))*.58/r).normalized()
                st.set_normal(normal)
                st.set_uv(Vector2(off.dot(rt),off.dot(up)))
                st.add_vertex(q)
            if i%2==0:
                pipe(a1+ax*.01,a2+ax*.01,.023,"steel",5)
                pipe(a1-ax*.144,a2-ax*.144,.055,"iron",5)
            if j in [2,4,5]: pipe(a2,b2,.063 if j==5 else .024,"bright",6)
        if i%10==0:
            pipe(o+a*r*.86+ax*r*.22,o+ax*r*.91,.066,"iron")
            pipe(o+a*r*.86+ax*r*.22,o+a*r*.86+ax*r*.29,.095,"strip")
        if i%4==0:pipe(o-ax*r*.21,o+a*r*.98+ax*r*.27,.081,"iron")
    st.generate_tangents()
    var surface=MeshInstance3D.new()
    surface.mesh=st.commit()
    mats.bone.shader=preload("res://level/matter.gdshader")
    add_child(surface)
    pipe(o+ax*.89*r,o+ax*1.06*r,.23,"strip",14,.36)
    pipe(o+ax*1.06*r,o+ax*1.12*r,.33,"steel",14)

func mast(p:Vector3,h:float):
    var prev=[]
    var slices=9
    for i in range(slices+1):
        var cur=[]
        for j in 3:
            var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/3.)*lerpf(.95,.245,i/float(slices))
            cur.append(p+a+Vector3.UP*h*i/slices)
        for j in 3:
            var k=(j+1)%3
            var col="strip" if floori(i*.5)%2 else "bone"
            pipe(cur[j],cur[k],.044,col)
            if i>0:
                pipe(prev[j],cur[j],.081,col)
                pipe(prev[j],cur[k],.034,col,5)
                pipe(prev[k],cur[j],.034,col,5)
        prev=cur
    pipe(p+Vector3.UP*h,p+Vector3.UP*(h+1.8),.059,"bright")
    pipe(p+Vector3.UP*(h+1.79),p+Vector3.UP*(h+2.03),.124,"amber")
    for i in 3:
        box(p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)*.53+Vector3.UP*(h-1.25),Vector3(.31,1.53,.2),"white",false,i*TAU/3.)
    if p.y<1.:solid(p+Vector3.UP*1.5,Vector3(1.65,3.,1.65))
func bollard(p:Vector3):
    pipe(p,p+Vector3.UP*1.05,.089,"yellow",12)
    pipe(p,p+Vector3.UP*.11,.15,"iron",12)
    for h in [.58,.81]:pipe(p+Vector3.UP*h,p+Vector3.UP*(h+.12),.091,"black",12)
    solid(p+Vector3.UP*.5,Vector3(.2,1.,.2))
func rail(a:Vector3,b:Vector3,painted=false):
    var steps=ceili(a.distance_to(b)/2.25)
    for i in range(steps+1):
        var c=a.lerp(b,float(i)/steps)
        pipe(c,c+Vector3.UP*1.08,.039,"steel")
        pipe(c,c+Vector3.UP*.12,.08,"iron")
    for h in [.48,1.06]:pipe(a+Vector3.UP*h,b+Vector3.UP*h,.044,"yellow" if painted else "steel")

func jersey(x:float,z:float,yaw:float,count:int=2):
    var axis=Vector3.RIGHT.rotated(Vector3.UP,yaw)
    for j in count:
        var p=Vector3(x,0,z)+axis*1.604*(j-(count-1)*.5)
        scan("concrete_road_barrier_02",p,yaw+(j%2)*PI,1.)
        solid(p+Vector3.UP*.535,Vector3(1.55,1.07,.44),yaw)
func crate(x:float,z:float,yaw:float,n:int=3):
    var p=Vector3(x,0,z)
    for j in n:
        scan("wooden_military_crate",p+Vector3.UP*.489*j,yaw+rng.randf_range(-.047,.047),1.055)
    solid(p+Vector3.UP*.244*n,Vector3(1.31,.488*n,.54),yaw)
func barrel(p:Vector3,red=false):
    if red:red_drums.append(p+Vector3.UP*.46)
    scan("Barrel_01" if red else "barrel_03",p,rng.randf_range(-2.,2.),1.03)
    solid(p+Vector3.UP*.45,Vector3(.53,.91,.53))
func cargo(p:Vector3,yaw:float,paint:String,id:String):
    var x=Vector3.RIGHT.rotated(Vector3.UP,yaw)
    var z=Vector3.BACK.rotated(Vector3.UP,yaw)
    box(p+Vector3.UP*1.31,Vector3(6.02,2.54,2.39),paint,true,yaw)
    for side in [-1,1]:
        var face=p+z*1.224*side
        for xoff in [-2.87,2.87]:
            for yoff in [.54,2.14]:
                var a=face+x*xoff+z*.087*side+Vector3.UP*yoff
                box(a,Vector3(.128,.38,.023),"yellow",false,yaw)
                for t in [-.132,.0,.132]:
                    box(a+Vector3.UP*t+z*.014*side,Vector3(.131,.046,.021),"black",false,yaw)
        for i in range(22):
            box(face+x*(-2.76+i*.263)+Vector3.UP*1.31,Vector3(.149,2.4,.058),paint,false,yaw)
        for y in [.097,2.54]:
            box(face+Vector3.UP*y,Vector3(6.12,.15,.136),"iron",false,yaw)
            box(p+x*3.022*side+Vector3.UP*y,Vector3(.11,.15,2.46),"iron",false,yaw)
        for a in [-1,1]:
            box(face+x*2.99*a+Vector3.UP*1.31,Vector3(.17,2.61,.163),"iron",false,yaw)
            var door=p+x*3.038*side+z*.581*a
            box(door+Vector3.UP*1.31,Vector3(.048,2.32,1.12),paint,false,yaw)
            for s in [-1,1]:
                var post=door+x*.075*side+z*.32*s
                pipe(post+Vector3.UP*.13,post+Vector3.UP*2.51,.039,"bright")
                for h in [.35,.99,1.91,2.4]:
                    box(post+Vector3.UP*h,Vector3(.12,.095,.132),"steel",false,yaw)
        var mark=p+x*(side*1.52)+z*1.273*side+Vector3.UP*1.86
        label(id,mark,.23,yaw+(PI if side==-1 else 0),WHITE,true)
        label("46 G1   /   22,630 KG",mark-Vector3.UP*.33,.117,yaw+(PI if side==-1 else 0),WHITE,true)
func _equipment():
    cargo(Vector3(-9.1,0,12.),-.23,"red","NCLU  018634")
    cargo(Vector3(6.54,0,3.51),.14,"teal","SEAU  328132")
    cargo(Vector3(-6.6,0,-17.35),PI*.5,"teal","BAYU   591576")
    cargo(Vector3(13.8,0,-27.29),0.,"red","NCLU   674511")
    jersey(-4.85,20.,-.28,2)
    jersey(3.28,13.35,.345,1)
    scan("old_military_crate",Vector3(2.,0.,13.49),-.11,1.38)
    scan("old_military_crate",Vector3(2.12,.407,13.51),.074,1.28)
    solid(Vector3(2.,.382,13.49),Vector3(1.,.764,.64),-.11)
    scan("portable_searchlight",Vector3(2.28,.795,13.55),.26,1.36)
    barrel(Vector3(4.37,0.,12.84),true)
    jersey(-3.06,4.77,-.5,2)
    jersey(-12.37,6.23,-.51)
    jersey(6.62,-6.72,-.24,2)
    jersey(-5.1,-8.87,.51)
    jersey(12.,-10.94,-.23,2)
    jersey(-11.31,-22.2,-.35)
    jersey(1.2,-27.24,.12)
    for g in [[3.9,20.1,.26,3],[5.22,19.74,.26,2],[3.84,19.4,.16,2],[-7.6,14.,-.152,2],[-8.95,13.76,-.14,3],[-10.,3.2,.22,3],[2.22,-4.72,-.12,2],[3.51,-4.54,-.09,1],[2.09,-5.42,-.05,2],[8.45,-11.7,.27,3],[-14.,-3.42,.12,2],[-5.7,24.4,.23,2]]:
        crate(g[0],g[1],g[2],g[3])
    for g in [[-7.,20.],[-7.6,19.93],[5.5,20.78],[6.31,20.15],[-13.,12.],[-12.86,12.7],[2.72,4.],[-9.5,-6.1],[-9.55,-6.81],[-8.83,-6.52],[11.,-12.1],[14.,6.22],[-10.33,2.03],[-3.1,-22.32]]:
        barrel(Vector3(g[0],0,g[1]),rng.randf()>.5)
    for p in [Vector3(6.03,0,25.6),Vector3(-11.4,0,9.71),Vector3(-9.49,0,-12.68)]:
        scan("old_military_compressor",p,0,1.17)
        solid(p+Vector3.UP*.64,Vector3(.7,1.28,1.83))
    for p in [Vector3(-6.39,0,13.72),Vector3(2.53,0,19.65),Vector3(-13.1,0,-3.44)]:
        scan("metal_jerrycan_green",p,.27,1.1)
        scan("metal_jerrycan_green",p+Vector3(-.21,0,.39),-.12,1.1)
    scan("metal_toolbox",Vector3(4.98,.976,19.66),.18,1.3)
    for stack in [Vector3(-7.6,.975,14.),Vector3(1.6,0.,-3.68),Vector3(-5.73,.976,24.41),Vector3(5.82,0.,22.7)]:
        scan("old_military_crate",stack,.12,1.32)
        if stack.y<.3:solid(stack+Vector3.UP*.2,Vector3(1.04,.39,.64),.12)
    _wreck()
    scan("portable_generator",Vector3(3.91,0,-12.7),-.32,1.4)
    solid(Vector3(3.91,.36,-12.7),Vector3(1.15,.72,.76),-.32)
    scan("portable_searchlight",Vector3(5.31,.98,19.9),-.43,1.)
    for x in [-6.9,6.32]:
        for z in [-21.2,8.5,23.88]:
            if clear_at(Vector3(x,0,z),.29):scan("utility_box_02",Vector3(x,0,z),1.57,.9)
    for z in [-7.,13.,21.61]:
        var Vector3=Vector3(-3.,.013,z)
        for i in range(45):
            var x=i*.41-10.3
            var n=Vector3(x,.013,z-.47*sin(x*.89)-.18*sin(x*1.4)-.17*x)
            if i>0:pipe(Vector3,n,.026,"cable",6)
            Vector3=n
func _perimeter():
    for s in [-1,1]:
        var x=19.2*s
        box(Vector3(x,.275,0),Vector3(.58,.55,61.),"stone",true)
        rail(Vector3(x,.55,-30.),Vector3(x,.55,30.),true)
        solid(Vector3(x,1.72,0),Vector3(.16,2.7,60.))
        box(Vector3(0,1.04,30.16*s),Vector3(38.1,2.08,.59),"wall",true)
        rail(Vector3(-19.,2.08,30.16*s),Vector3(19.,2.08,30.16*s))
    var prev=Vector3.ZERO
    for z in [26.,14.,2.,-10.,-22.]:
        var p=Vector3(-17.57,0,z)
        pipe(p,p+Vector3.UP*7.,.104,"iron",10,.062)
        pipe(p,p+Vector3.UP*.63,.197,"black",10)
        solid(p+Vector3.UP*1.84,Vector3(.22,3.7,.22))
        pipe(p+Vector3.UP*6.2,p+Vector3(1.3,7.16,0),.06,"bright")
        box(p+Vector3(1.42,7.16,0),Vector3(.82,.21,.43),"black")
        box(p+Vector3(1.42,7.04,0),Vector3(.71,.038,.32),"lit")
        if prev!=Vector3.ZERO:
            wire(prev+Vector3.UP*6.39,p+Vector3.UP*6.39,1.05,.028)
            wire(prev+Vector3.UP*6.6,p+Vector3.UP*6.6,1.29,.016)
        prev=p
func _dress():
    for j in range(115):
        var p=Vector3(-18.57+rng.randf_range(0,.31),-.026,rng.randf_range(-29,29))
        if j>44:
            var spot=obstacles[rng.randi()%obstacles.size()]
            p=spot[0]+Vector3(spot[1].x*rng.randf_range(-.9,.9),0.,spot[1].z+.055).rotated(Vector3.UP,spot[2])
            p.y=-.02
        scan("grass_medium_02",p,j*.81,rng.randf_range(.6,1.4),j%5)
        if j%6==0:scan("shrub_02",p-Vector3.UP*.1,j*.78,rng.randf_range(.16,.44),j%4)
    _ruin()
    
    var mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    var gravel=SphereMesh.new()
    gravel.radius=.047
    gravel.height=.046
    gravel.radial_segments=5
    gravel.rings=2
    gravel.material=mats.iron
    mm.mesh=gravel
    mm.instance_count=225
    for j in 225:
        var p=Vector3(rng.randf_range(-18.8,18.8),.002,rng.randf_range(-30,30))
        if abs(p.x)<3.4 and j%3!=0:p.x+=3.7*sign(p.x)
        mm.set_instance_transform(j,Transform3D(Basis(Vector3.UP,float(j)).scaled(Vector3.ONE*rng.randf_range(.21,.98)),p))
    var scatter=MultiMeshInstance3D.new()
    scatter.multimesh=mm
    scatter.cast_shadow=0
    add_child(scatter)

func _relay():
    var p=Vector3(6.,0.,-13.1)
    box(p+Vector3.UP*.675,Vector3(1.4,1.35,.78),"tread",true)
    box(p+Vector3.UP*1.45,Vector3(1.5,.55,.59),"black")
    box(p+Vector3(0,1.47,.31),Vector3(1.24,.4,.032),"glass")
    label("RLY   /   07",p+Vector3(0,1.5,.334),.074,0.,Color("98ffcd"),true).shaded=false
    box(p+Vector3(0,1.063,.46),Vector3(1.47,.115,.39),"iron")
    for j in 9:
        box(p+Vector3(j*.114-.49,1.126,.49),Vector3(.088,.028,.19),"black")
    for x in [-.8,.8]:
        pipe(p+Vector3(x,0,0),p+Vector3(x,2.34,0),.053,"steel")
        pipe(p+Vector3(x,2.27,0),p+Vector3(x,2.41,0),.085,"amber")
    terminal_lamp=light(p+Vector3(.0,1.77,.45),Color("ffd395"),1.4,3.65)

func _ruin():
    # Clusters of debris gather at the bases of the barricades.
    for h in [[-5.,20.4],[3.3,13.5],[-10.,11.],[-1.83,5.2],[6.2,16.],[6.,-5.96],[-4.8,-8.3],[-13.3,-3.6],[-8.1,14.32]]:
        for i in 30:
            var pt=Vector3(h[0]+rng.randfn(0.,.81),.004,h[1]+rng.randfn(0.,.31))
            var sz=rng.randf_range(.026,.119)
            box(pt,Vector3(sz,.21*sz,sz*.74),"stone" if i%3==0 else "iron",false,i*1.44)
        for i in range(3):
            scan("grass_medium_02",Vector3(h[0]+rng.randfn(0,.71),-.033,h[1]+rng.randfn(0.,.08)),i*1.24,.85,i+2)





func _wreck():
    var drum=scan("barrel_03",Vector3(-10.39,.33,13.9),0.,1.09)
    drum.rotation.z=PI*.5
    drum.rotate_y(.22)
    drum.position.x+=.51
    solid(Vector3(-10.39,.31,13.94),Vector3(1.01,.57,.51),.22)
    for c in drum.get_child(0).get_children():
        if c is MeshInstance3D:
            c.material_override=c.get_active_material(0).duplicate()
            c.material_override.albedo_color=Color("635149")
    for i in range(42):
        var q=Vector3(-10.45+rng.randfn(.0,.54),.018,14.75+rng.randfn(.0,.44))
        var size=rng.randf_range(.049,.375)
        box(q,Vector3(size,.09*size,size*.34),"black" if i%3 else "iron",false,rng.randf_range(0.,PI))
    for i in range(16):
        var point=Vector3(-10.47+rng.randfn(.0,.89),.013,15.32+rng.randfn(.0,1.21))
        var shard=Vector3(rng.randf_range(.086,.21),rng.randf_range(.022,.091),rng.randf_range(.06,.24))
        box(point,shard,"iron" if i%2 else "black",false,i*2.81)
    for j in 4:
        var q=Vector3(-10.96+j*.24,.053,14.5)
        pipe(q,q+Vector3(rng.randf_range(-.42,.26),rng.randf_range(.05,.56),.32),.042,"black")
    scan("metal_jerrycan_green",Vector3(-11.28,0.,14.25),.34,1.12)
