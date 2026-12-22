extends Node3D
var smoke=[]
var mist=[]
var lights=[]
var marks=[]
var flare_nodes=[]
var time=0.
var hole:QuadMesh
var tracer_mesh=BoxMesh.new()
var ally_mat=StandardMaterial3D.new()
var enemy_mat=StandardMaterial3D.new()
var fleck=BoxMesh.new()
const PLUME=preload("res://level/plume.gdshader")
func _ready():
    for m in [ally_mat,enemy_mat]:
        m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    ally_mat.albedo_color=Color(1.,.92,.61,.65)
    enemy_mat.albedo_color=Color(1.,.46,.15,.91)
    fleck.size=Vector3(.017,.018,.036)
    fleck.material=StandardMaterial3D.new()
    fleck.material.albedo_color=Color(.34,.29,.25)
    hole=QuadMesh.new()
    hole.size=Vector2(.138,.138)
    var m=StandardMaterial3D.new()
    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    m.roughness=1.
    var tex=GradientTexture2D.new()
    tex.gradient=Gradient.new()
    tex.gradient.colors=PackedColorArray([Color("070605"),Color("211a19"),Color("8c8376"),Color(.32,.29,.28,.32),Color(.25,.2,.19,0.)])
    tex.gradient.offsets=PackedFloat32Array([0.,.18,.27,.42,1.])
    tex.fill=GradientTexture2D.FILL_RADIAL
    tex.fill_from=Vector2(.5,.5)
    tex.fill_to=Vector2(1.,.5)
    tex.width=64
    tex.height=64
    m.albedo_texture=tex
    hole.material=m

func _wisp(center:Vector3,d:Vector2,mode:int,tint:Color):
    var n=MeshInstance3D.new()
    n.mesh=QuadMesh.new()
    n.mesh.size=d
    var mat=ShaderMaterial.new()
    mat.shader=PLUME
    mat.set_shader_parameter("mode",mode)
    mat.set_shader_parameter("phase",randf())
    mat.set_shader_parameter("noise_map",preload("res://surface/variance.png"))
    mat.set_shader_parameter("hue",Vector3(tint.r,tint.g,tint.b))
    n.material_override=mat
    n.position=center
    n.cast_shadow=0
    add_child(n)
    return n

func site(s):
    # Flames from the ruptured drum and fuel leaking onto the tarmac.
    var source=Vector3(-10.4,-.105,12.81)
    for i in 7:
        var large=i<4
        var height=[2.56,1.61,1.9,1.24,.63,.83,.46][i]
        var p=source+Vector3([-.13,-.57,.43,.74,1.04,.56,-.19][i],.06+height*.41,1.52 if large else 1.87+i*.049)
        _wisp(p,Vector2(height*.77,height),1,Color.WHITE)
        if large:
            _wisp(p-Vector3.UP*.16,Vector2(2.39,2.4),2,Color("ff7c12"))
        if i<2:lights.append(s.light(p+Vector3(.12,.03,.37),Color("ff7720"),7.,5.3))
    for i in 25:
        var t=float(i)/25.
        var c=Color("342f2d").lerp(Color("5a5b60"),t).lerp(Color("fa7727"),pow(1.-t,19.)*.78)
        var p=source+Vector3(-t*t*12.,1.29+t*11.,1.43)
        var m=_wisp(p,Vector2.ONE*(2.13+8.7*t),0,c)
        smoke.append([m,p,i*.55])
    for i in 11:
        var pt=Vector3(-18.+i*3.7,1.65+randf_range(-.3,.3),randf_range(-19.,-8.))
        var fog=_wisp(pt,Vector2(13.,6.1),0,Color("a6b0aa"))
        fog.material_override.set_shader_parameter("opacity",.17)
        mist.append([fog,pt])
    # Short ribbons of sea spray skim the deck, fading before the player
    # can walk through a billboard. Keep the upper sightline clear.
    for i in 9:
        var pt=Vector3(i*5.-20.,.24+sin(i*4.)*.12,[2.,-4.,8.][i%3])
        var haze=_wisp(pt,Vector2(8.6+cos(i)*2.5,1.54+sin(i)*.37),3,Color("b5c6cf"))
        haze.material_override.set_shader_parameter("opacity",.34)
        mist.append([haze,pt])
    for i in 12:
        var p=Vector3(-14.5-i*.123,.28+i*.34,22.)
        flare_nodes.append(_wisp(p,Vector2.ONE*(1.18+i*.32),0,Color("55ce9a")))
    flare_nodes.append(_wisp(Vector3(-14.5,.12,22.),Vector2(1.91,1.91),2,Color("74ffc2")))
    flare(false)
    var embers=CPUParticles3D.new()
    embers.position=source+Vector3(0,.64,1.45)
    embers.amount=44
    embers.lifetime=1.42
    embers.spread=34
    embers.direction=Vector3.UP
    embers.gravity=Vector3(-1.5,1.4,0.)
    embers.initial_velocity_min=.82
    embers.initial_velocity_max=3.88
    embers.mesh=BoxMesh.new()
    embers.mesh.size=Vector3(.013,.051,.012)
    embers.mesh.material=enemy_mat
    embers.cast_shadow=0
    embers.scale_amount_min=.34
    embers.scale_amount_max=1.27
    add_child(embers)

func _process(dt):
    time+=dt
    for i in lights.size():lights[i].light_energy=7.4+sin(time*16.+i)+.75*sin(time*31.)
    for obj in mist:
        obj[0].position.x=fposmod(obj[1].x-time*.93+22.,44.)-22.
    for obj in smoke:
        obj[0].position=obj[1]+Vector3(cos(time*.81+obj[2])*.42,sin(time*1.45+obj[2])*.25,.0)
func flare(visible_now:bool):
    for x in flare_nodes:x.visible=visible_now
func reset():
    for mark in marks:mark.queue_free()
    marks.clear()
    flare(false)
func tracer(a:Vector3,b:Vector3,enemy):
    if a.distance_to(b)<1.1:return
    var n=MeshInstance3D.new()
    n.mesh=tracer_mesh
    n.material_override=enemy_mat if enemy else ally_mat
    n.cast_shadow=0
    var length=minf(a.distance_to(b)*.71,5.6)
    var thickness=.013 if enemy else .006
    add_child(n)
    n.global_position=a.lerp(b,.43)
    n.look_at(b,Vector3.RIGHT if abs(a.direction_to(b).y)>.98 else Vector3.UP)
    n.scale=Vector3(thickness,thickness,length)
    var tw=create_tween()
    tw.tween_property(n,"position",b-a.direction_to(b)*length*.5,.047)
    tw.tween_callback(n.queue_free)

func impact(p:Vector3,n:Vector3):
    if p.distance_squared_to(get_viewport().get_camera_3d().position)>5400.:return
    var mark=MeshInstance3D.new()
    mark.mesh=hole
    mark.cast_shadow=0
    add_child(mark)
    mark.position=p+n*.009
    mark.look_at(p+n,Vector3.RIGHT if abs(n.y)>.95 else Vector3.UP,true)
    mark.rotate_object_local(Vector3.BACK,randf()*TAU)
    marks.append(mark)
    if marks.size()>50:marks.pop_front().queue_free()
    chips(p,n,true)
func chips(p:Vector3,n:Vector3,flash:bool):
    var d=CPUParticles3D.new()
    d.emitting=false
    d.one_shot=true
    d.amount=10 if flash else 6
    d.lifetime=.32
    d.explosiveness=.995
    d.direction=n
    d.spread=66.
    d.initial_velocity_min=1.6
    d.initial_velocity_max=4.7
    d.gravity=Vector3(0,-11.,0)
    d.mesh=fleck
    d.angular_velocity_max=520.
    d.scale_amount_min=.34
    d.cast_shadow=0
    d.position=p
    add_child(d)
    d.finished.connect(d.queue_free)
    d.emitting=true
    var puff=_wisp(p+n*.15,Vector2(.75,.74),0,Color("b6ab99"))
    var tw=create_tween().set_parallel()
    tw.tween_property(puff,"position",p+n*.38+Vector3.UP*.36,.49)
    tw.tween_method(func(a): puff.material_override.set_shader_parameter("opacity",a),.92,0.,.49)
    tw.chain().tween_callback(puff.queue_free)


