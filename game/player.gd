extends CharacterBody3D
## Simulation and presentation are independent. Firing rays start at the eye,
## tracers originate at the barrel, and player movement stays on the physics clock.
signal fired(a:Vector3,b:Vector3,n:Vector3,target:Object)
signal cue(id:String)
const Rifle=preload("res://weapon/rifle.gd")
const CAPACITY=30
const RELOAD_TIME=2.15
var cam=Camera3D.new()
var rifle=Rifle.new()
var hull=CollisionShape3D.new()
var active=false
var hp=100.
var ammo=30
var reserve=150
var elapsed=0.
var aim=0.
var sprint=0.
var shot_heat=0.
var last_hit=100.
var pain=0.
var sensitivity=.0023
var pitch=0.
var reload_progress=-1.
var air_time=0.
var _queued_jump=0.
var _click=false
var suppress_until_release=false
var throw_timer=0.
var _delay=0.
var _look=Vector2.ZERO
var _cycle=0.
var _slide=0.
var _crouch=0.
var _step=0.
var _kick=Vector2.ZERO
var _kick_speed=Vector2.ZERO
var _land=0.
var _lean=0.

func _ready():
    collision_layer=4
    collision_mask=3
    floor_snap_length=.26
    hull.shape=CapsuleShape3D.new()
    hull.shape.radius=.318
    add_child(hull)
    add_child(cam)
    cam.near=.025
    cam.far=610.
    cam.add_child(rifle)
    reset()

func reset():
    position=Vector3(-1.96,.012,26.4)
    rotation.y=-.071
    cam.position=Vector3(0.,1.612,0.)
    pitch=-.028
    cam.rotation=Vector3(pitch,0.,0.)
    cam.fov=68.
    hull.shape.height=1.8
    hull.position.y=.9
    hp=100.
    ammo=30
    reserve=150
    elapsed=0.
    last_hit=100.
    aim=0.
    pain=0.
    sprint=0.
    shot_heat=0.
    reload_progress=-1.
    _crouch=0.
    _cycle=0.
    _land=0.
    _delay=0.
    _step=0.
    _lean=0.
    _slide=0.
    _click=false
    throw_timer=0.
    rifle.rotation=Vector3.ZERO
    suppress_until_release=false
    _look=Vector2.ZERO
    _queued_jump=0.
    _kick=Vector2.ZERO
    _kick_speed=Vector2.ZERO
    velocity=Vector3.ZERO
    rifle.pose(.016,0,0,0,true,-1.,Vector2.ZERO)

func eye_position()->Vector3:
    return cam.global_position

func controls(e:InputEvent):
    if e is InputEventMouseMotion:
        var motion=e.screen_relative
        var mouse=sensitivity*(1.-.34*aim)
        rotation.y-=motion.x*mouse
        pitch=clampf(pitch-motion.y*mouse,-1.42,1.42)
        _look+=motion
    if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
        _click=true
    if e is InputEventKey and e.pressed and not e.echo:
        match e.physical_keycode:
            KEY_SPACE:_queued_jump=.12
            KEY_R:reload_weapon()
            KEY_C,KEY_CTRL:
                if sprint>.5 and is_on_floor():_slide=.58

func reload_weapon():
    if ammo<CAPACITY and reserve>0 and reload_progress<0.:
        reload_progress=0.
        _click=false

func damage(d:float):
    hp=maxf(0.,hp-d)
    last_hit=0.
    pain=minf(1.,pain+.58)
    _kick_speed.y+=randf_range(-.23,.23)
    _kick_speed.x+=.28
    cue.emit("damage")

func _down(k:Key)->float:
    return 1. if Input.is_physical_key_pressed(k) else 0.
func _physics_process(dt:float):
    if not active:return
    elapsed+=dt
    last_hit+=dt
    pain=move_toward(pain,0.,dt*1.59)
    if last_hit>4.25:hp=minf(100.,hp+dt*24.)
    rotation.y+=dt*2.22*(_down(KEY_LEFT)-_down(KEY_RIGHT))
    pitch=clampf(pitch+dt*1.63*(_down(KEY_UP)-_down(KEY_DOWN)),-1.42,1.42)
    var axes=Vector2(_down(KEY_D)-_down(KEY_A),_down(KEY_S)-_down(KEY_W)).limit_length()
    var move=basis*Vector3(axes.x,0.,axes.y)
    if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):suppress_until_release=false
    throw_timer=maxf(0.,throw_timer-dt)
    var trigger=(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _click) and not suppress_until_release and throw_timer<=0.
    var scoped=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and reload_progress<0. and throw_timer<=0.
    var crouched=_down(KEY_C)+_down(KEY_CTRL)>.5 or _slide>0.
    var running=axes.y<0. and _down(KEY_SHIFT)>.5 and not crouched and not scoped and not trigger and reload_progress<0.
    _crouch=move_toward(_crouch,1. if crouched else 0.,dt*6.4)
    hull.shape.height=1.8-.69*_crouch
    hull.position.y=hull.shape.height*.5
    aim=move_toward(aim,1. if scoped else 0.,dt*5.57)
    sprint=move_toward(sprint,1. if running else 0.,dt*(4.7 if running else 9.6))
    var pace=lerpf(4.96,2.56,aim)*(1.-.46*_crouch)+2.55*sprint
    var old_floor=is_on_floor()
    var horiz=Vector3(velocity.x,0.,velocity.z)
    if _slide>0.:
        _slide-=dt
        horiz=horiz.move_toward(move*2.7,dt*7.3)
    else:
        horiz=horiz.move_toward(move*pace,dt*(39. if old_floor else 8.))
    if old_floor:air_time=0.
    else:air_time+=dt
    velocity=horiz+Vector3.UP*(velocity.y-20.*dt)
    if _queued_jump>0. and air_time<.1 and velocity.y<.2:
        velocity.y=5.96
        cue.emit("jump")
        _queued_jump=0.
        _slide=0.
        air_time=.2
    _queued_jump-=dt
    var vertical=velocity.y
    move_and_slide()
    if not old_floor and is_on_floor() and vertical< -3.:
        _land=minf(.13,-vertical*.013)
        cue.emit("land")
    _land=move_toward(_land,0.,dt*.63)
    var speed=Vector2(velocity.x,velocity.z).length()
    if is_on_floor() and speed>.2:
        _cycle+=dt*speed*(2.62-sprint*.46)
        _step-=speed*dt
        if _step<=0.:
            _step=1.56+sprint*.32
            cue.emit("step")
    var step_amount=minf(1.,speed/5.)*(1.-aim*.72) if is_on_floor() else 0.
    _lean=lerpf(_lean,axes.x*.017,minf(1.,dt*8.))
    _kick_speed+=(-_kick*176.-_kick_speed*21.)*dt
    _kick+=_kick_speed*dt
    cam.position.y=1.612-_crouch*.684-_land+sin(_cycle*2.)*.023*step_amount
    cam.position.x=cos(_cycle)*.019*step_amount
    cam.rotation=Vector3(pitch+_kick.x,_kick.y,-_lean+sin(_cycle)*step_amount*.006+_kick.y*.64)
    cam.fov=68.-19.*smoothstep(0.,1.,aim)+sprint*4.+_slide*4.
    shot_heat=move_toward(shot_heat,0.,dt*2.14)
    _delay=maxf(_delay-dt,-dt)
    if reload_progress>=0.:
        var before=reload_progress
        reload_progress+=dt/RELOAD_TIME
        if before<.12 and reload_progress>=.12:cue.emit("out")
        if before<.62 and reload_progress>=.62:cue.emit("in")
        if before<.85 and reload_progress>=.85:cue.emit("bolt")
        if reload_progress>=1.:
            var rounds=mini(CAPACITY-ammo,reserve)
            ammo+=rounds
            reserve-=rounds
            reload_progress=-1.
    elif trigger and _delay<=0. and sprint<.28:
        if ammo>0:
            _shoot(speed)
            _delay+=.08
        elif reserve>0:reload_weapon()
        _click=false
    elif ammo==0 and _delay<=0.:reload_weapon()
    var dip=sin(PI*throw_timer/.49)
    rifle.rotation=Vector3(-.29*dip,-.071*dip,-.19*dip)
    rifle.pose(dt,aim,minf(1.,speed/6.),sprint,is_on_floor(),reload_progress,_look.limit_length(100.))
    _look=Vector2.ZERO

func _shoot(speed:float):
    ammo-=1
    var direction=-cam.global_basis.z
    var spread=(.006+.006*shot_heat+.0012*speed+.012*minf(1.,air_time*5.))*(1.-.948*aim)
    var theta=randf()*TAU
    direction=(direction+spread*sqrt(randf())*(cam.global_basis.x*cos(theta)+cam.global_basis.y*sin(theta))).normalized()
    var src=eye_position()
    var end=src+direction*180.
    var result=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(src,end,3,[get_rid()]))
    rifle.fire()
    cue.emit("shot")
    shot_heat=minf(1.,shot_heat+.365)
    _kick_speed.x+=randf_range(.39,.54)*(1.-aim*.41)
    _kick_speed.y+=randf_range(-.226,.196)
    if not result.is_empty():fired.emit(rifle.muzzle_position(),result.position,result.normal,result.collider)
    else:fired.emit(rifle.muzzle_position(),end,Vector3.ZERO,null)


