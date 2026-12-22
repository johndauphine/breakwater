extends Node3D
## World-space physics and effects. Only the mission clock advances the fuse.
const CLOUD = preload("res://ordnance/blast.gdshader")
const CHAR = preload("res://ordnance/char.gdshader")
const NOISE = preload("res://surface/variance.png")
const FUSE:=1.85
const COUNT:=2
var stock:int=COUNT
var _game
var _flight: Array[Dictionary]=[]
var _blasts: Array[Dictionary]=[]
var _used: Dictionary={}
var _cooldown:=0.
var _chip:=BoxMesh.new()
var _spark:=BoxMesh.new()
var _soot:=ShaderMaterial.new()
var _blackened:=ShaderMaterial.new()
var _samples: Dictionary={}

func setup(game:Node3D):
    _game=game
    _spark.size=Vector3(.017,.016,.09)
    _chip.size=Vector3(.038,.062,.027)
    for mesh in [_spark,_chip]:
        var m=StandardMaterial3D.new()
        m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        m.vertex_color_use_as_albedo=true
        mesh.material=m
    for m in [_soot,_blackened]:
        m.shader=CHAR
        m.set_shader_parameter("noise_tex",NOISE)
    _soot.set_shader_parameter("floor_mark",true)
    for key in ["clink","blast"]:
        if ResourceLoader.exists("res://ordnance/"+key+".wav"):
            _samples[key]=load("res://ordnance/"+key+".wav")
    reset()

func reset():
    _flight.clear()
    _blasts.clear()
    _used.clear()
    _cooldown=0.
    stock=COUNT
    for c in get_children():
        if c is AudioStreamPlayer3D:c.stop()
        if c is CharacterBody3D:c.collision_mask=0
        c.queue_free()

func _tone(key:String,at:Vector3,db:float,rate:float):
    if _game.muted or not _samples.has(key):return
    var s=AudioStreamPlayer3D.new()
    s.stream=_samples[key]
    s.pitch_scale=rate
    s.volume_db=db
    s.max_db=db
    s.unit_size=9. if key=="blast" else 3.
    s.max_distance=75.
    add_child(s)
    s.global_position=at
    s.finished.connect(s.queue_free)
    s.play()

func _piece(parent:Node3D,mesh:Mesh,offset:Vector3,paint:Color,glow:=false):
    var n=MeshInstance3D.new()
    var m=StandardMaterial3D.new()
    m.albedo_color=paint
    m.metallic=.41
    m.roughness=.53
    if glow:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    n.mesh=mesh
    n.material_override=m
    n.position=offset
    parent.add_child(n)

func throw_frag()->bool:
    if not _game or _game.state!="live" or _cooldown>0. or stock<=0 or _game.player.reload_progress>=0.:return false
    var camera:Camera3D=_game.player.cam
    var b=CharacterBody3D.new()
    b.collision_layer=0
    b.collision_mask=3
    var c=CollisionShape3D.new()
    c.shape=SphereShape3D.new()
    c.shape.radius=.069
    b.add_child(c)
    var shell=SphereMesh.new()
    shell.height=.133
    shell.radius=.061
    shell.radial_segments=14
    shell.rings=8
    _piece(b,shell,Vector3.ZERO,Color("494d33"))
    var neck=CylinderMesh.new()
    neck.height=.059
    neck.top_radius=.026
    neck.bottom_radius=.037
    neck.radial_segments=10
    _piece(b,neck,Vector3.UP*.062,Color("363935"))
    var stripe=CylinderMesh.new()
    stripe.height=.011
    stripe.top_radius=.0617
    stripe.bottom_radius=.0617
    stripe.radial_segments=14
    _piece(b,stripe,Vector3.ZERO,Color("ffba35"),true)
    add_child(b)
    # Launch from inside the player capsule. Layer 4 is excluded from collision.
    b.global_position=camera.global_position+camera.global_basis*Vector3(-.135,-.118,-.156)
    var dir=-camera.global_basis.z
    b.velocity=dir*14.2+Vector3.UP*2.58+_game.player.velocity*.33
    _flight.append({"body":b,"age":0.,"spin":Vector3(6.2,-1.6,3.5),"rest":false})
    stock-=1
    _cooldown=.58
    _tone("clink",b.global_position,-14.,1.21)
    return true

func bullet_impact(point:Vector3)->bool:
    if not _game or _game.state!="live":return false
    for d in _game.station.red_drums:
        var off:Vector3=(point-d).abs()
        if off.y<.47 and maxf(off.x,off.z)<.282 and not _used.has(d):
            _ignite(d)
            return true
    return false

func _ignite(center:Vector3):
    if _used.has(center):return
    _used[center]=true
    var n=MeshInstance3D.new()
    var metal=CylinderMesh.new()
    metal.radial_segments=32
    metal.top_radius=.301
    metal.bottom_radius=.301
    metal.height=.922
    n.mesh=metal
    n.material_override=_blackened
    add_child(n)
    n.global_position=center
    _explode(center,true)

func _physics_process(dt:float):
    if not _game or _game.state!="live":return
    _cooldown=maxf(0.,_cooldown-dt)
    for i in range(_flight.size()-1,-1,-1):
        var shell=_flight[i]
        var b:CharacterBody3D=shell.body
        shell.age+=dt
        if not shell.rest:
            b.velocity.y-=12.8*dt
            b.rotate(Vector3(shell.spin).normalized(),shell.spin.length()*dt)
            var contact=b.move_and_collide(b.velocity*dt)
            if contact:
                var normal=contact.get_normal()
                var speed=-normal.dot(b.velocity)
                if speed>1.5:_tone("clink",b.global_position,-10.,randf_range(.72,.91))
                b.velocity=b.velocity.slide(normal)*.57+normal*maxf(speed,0.)*.34
                shell.spin=normal.cross(b.velocity)*2.
                if shell.spin.length_squared()<.01:shell.spin=Vector3.RIGHT*.1
                if normal.y>.72 and b.velocity.length_squared()<.33:shell.rest=true
        if shell.age>=FUSE:
            var p=b.global_position
            _flight.remove_at(i)
            b.queue_free()
            _explode(p,false)
    for i in range(_blasts.size()-1,-1,-1):
        var blast=_blasts[i]
        blast.age+=dt
        var t:float=blast.age
        if t>1.97:
            blast.node.queue_free()
            _blasts.remove_at(i)
            continue
        blast.flash.light_energy=(1.-smoothstep(.026,.44,t))*23.
        for patch in blast.smoke:
            var cloud:MeshInstance3D=patch[0]
            var age=t*patch[2]
            cloud.position=patch[1]*(1.-exp(-age*5.1))+Vector3(-.7,1.45,0.)*age
            cloud.mesh.size=Vector2.ONE*patch[3]*(.41+.56*(1.-exp(-age*8.))+.49*age)
            cloud.material_override.set_shader_parameter("age",age)

func _unobstructed(a:Vector3,b:Vector3)->bool:
    var ray=PhysicsRayQueryParameters3D.create(a,b,1)
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _explode(at:Vector3,fuel:bool):
    _tone("blast",at,-6.8 if fuel else -7.4,randf_range(.79,.89) if fuel else randf_range(.94,1.05))
    _fireball(at,fuel)
    var reach=5.85 if fuel else 6.7
    var count=0
    var tags=0
    for g in _game.guards:
        if not is_instance_valid(g) or g.dead:continue
        var center:Vector3=g.global_position+Vector3.UP*.97
        var dist=at.distance_to(center)
        if dist>=reach:continue
        var exposure=0.
        for h in [-.55,.02,.55]:
            if _unobstructed(at,center+Vector3.UP*h):exposure+=1./3.
        if exposure<=0.:continue
        var damage=165.*(1.-smoothstep(1.65,reach,dist))*exposure
        if damage<1.:continue
        g.set_physics_process(true)
        g.take_hit(damage,center,at.direction_to(center))
        tags+=1
        if g.dead:count+=1
    if tags>0:
        _game.hit_timer=.21
        _game.hit_fatal=count>0
        _game.sound("hit")
    if count>0:
        var points=count*100
        _game.score+=points
        _game.score_note="+%d    %s"%[points,"FUEL BLAST" if fuel else "FRAG"]
        _game.score_timer=1.36
    var p=_game.player
    var torso:Vector3=p.eye_position()-Vector3.UP*.44
    var d=at.distance_to(torso)
    if d<reach and _unobstructed(at,torso):
        var power=1.-smoothstep(.35,reach,d)
        var local:Vector3=p.global_basis.inverse()*(at-p.global_position)
        _game.hurt_dir=atan2(local.x,-local.z)
        if p.hp>1.:p.damage(minf(p.hp-1.,41.*power))
        p._kick_speed.x+=power*1.46
    # A nearby drum vents once. A wall prevents sympathetic ignition.
    for drum in _game.station.red_drums:
        if not _used.has(drum) and at.distance_to(drum)<2.12:
            var edge:Vector3=drum+drum.direction_to(at)*.55
            if _unobstructed(at,edge):_ignite(drum)

func _fireball(at:Vector3,fuel:bool):
    var root=Node3D.new()
    add_child(root)
    root.global_position=at
    var lamp=OmniLight3D.new()
    lamp.omni_range=8.85
    lamp.light_color=Color("ff983c")
    lamp.light_energy=28.
    lamp.position.y=.54
    root.add_child(lamp)
    var smoke=[]
    for j in range(8 if fuel else 6):
        var q=MeshInstance3D.new()
        var m=ShaderMaterial.new()
        m.shader=CLOUD
        m.set_shader_parameter("cloud",NOISE)
        m.set_shader_parameter("phase",randf())
        m.set_shader_parameter("fuel",1. if fuel else 0.)
        q.mesh=QuadMesh.new()
        q.mesh.size=Vector2.ONE*1.8
        q.material_override=m
        q.cast_shadow=0
        root.add_child(q)
        var drift=Vector3(cos(j*2.4),randf_range(.01,1.25),sin(j*2.4))*randf_range(.24,1.36)
        smoke.append([q,drift,randf_range(1.,1.29),randf_range(2.5,4.)])
    _blasts.append({"node":root,"smoke":smoke,"flash":lamp,"age":0.})
    for hot in [true,false]:
        var bits=CPUParticles3D.new()
        bits.emitting=false
        bits.one_shot=true
        bits.explosiveness=.96
        bits.cast_shadow=0
        bits.amount=60 if hot else 28
        bits.mesh=_spark if hot else _chip
        bits.direction=Vector3.UP
        bits.spread=94.
        bits.gravity=Vector3(0,-15.,0)
        bits.initial_velocity_min=3.1
        bits.initial_velocity_max=12. if hot else 8.
        bits.lifetime=.61 if hot else .87
        bits.angular_velocity_max=630.
        bits.scale_amount_min=.26
        bits.scale_amount_max=1.72
        bits.color_ramp=Gradient.new()
        bits.color_ramp.colors=PackedColorArray([Color("ffe7ab"),Color("ff841c"),Color("9a3211")]) if hot else PackedColorArray([Color("493e30"),Color("332b25"),Color("645a52")])
        root.add_child(bits)
        bits.emitting=true
    var contact=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+Vector3.DOWN*2.,1))
    if not contact.is_empty() and contact.normal.y>.92 and contact.position.y<.06:
        var stain=MeshInstance3D.new()
        stain.mesh=PlaneMesh.new()
        stain.mesh.size=Vector2.ONE*(3.88 if fuel else 3.15)
        stain.material_override=_soot
        stain.cast_shadow=0
        add_child(stain)
        stain.global_position=contact.position+Vector3.UP*randf_range(.004,.008)
        stain.rotation.y=randf()*TAU
