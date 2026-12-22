extends Node3D

const Player=preload("res://player.gd")
const Guard=preload("res://actors/guard.gd")
const Station=preload("res://level/station.gd")
const HUD=preload("res://ui/overlay.gd")
const Effects=preload("res://level/effects.gd")
const RELAY=Vector3(6.,1.25,-12.65)
const EXIT=Vector3(-14.5,0.,22.1)
const FIRST=[Vector3(-2.,0.,12.),Vector3(3.02,0.,12.17),Vector3(-9.,0.,1.5),Vector3(-2.57,0.,3.72),Vector3(7.,0.,-9.)]
const SECOND=[Vector3(-7.,0.,9.5),Vector3(14.,0.,5.),Vector3(-13.,0.,17.),Vector3(.36,0.,21.86)]
var station=Station.new()
var player=Player.new()
var fx=Effects.new()
var ordnance=preload("res://ordnance/ordnance.gd").new()
var hud=HUD.new()
var audio
var guards=[]
var state="menu"
var phase=0
var kills=0
var rounds=0
var hits=0
var headshots=0
var score=0
var uplink=0.
var difficulty=1
var quality=1
var quality_names=["Performance","Balanced","High"]
var desktop
var native_windows=false
var prefs_file="user://preferences.cfg"
var muted=false
var active_time=0.
var timer=0.
var hit_timer=0.
var score_timer=0.
var hit_fatal=false
var score_note=""
var hurt_dir=0.
var banner=""
var banner_time=0.
var auto_test=false
var mouse_armed=false
var show_stats=false
var exit_light
var lock_check=0.
var _scened=false

func _ready():
    native_windows=OS.has_feature("windows") and not OS.has_feature("web") and DisplayServer.get_name()!="headless"
    if native_windows:
        prefs_file="user://desktop.cfg"
        if RenderingServer.get_current_rendering_method()=="forward_plus":
            desktop=load("res://desktop/graphics.gd").new()
            quality_names.append("Ultra")
            quality=desktop.default_quality()
    add_child(station)
    station.build()
    add_child(player)
    add_child(fx)
    add_child(ordnance)
    ordnance.setup(self)
    player.cue.connect(sound)
    player.fired.connect(_player_fire)
    var canvas=CanvasLayer.new()
    add_child(canvas)
    hud.game=self
    canvas.add_child(hud)
    if ResourceLoader.exists("res://sound/mix.gd"):
        audio=load("res://sound/mix.gd").new()
        add_child(audio)
    fx.site(station)
    if desktop:
        desktop.prepare(station,fx,player)
    exit_light=station.light(EXIT+Vector3.UP*.35,Color("73ffc7"),5.,5.)
    exit_light.visible=false
    player.rifle.visible=false
    player.cam.current=true
    _title(0.)
    read_preferences()
    set_quality(quality)
    AudioServer.set_bus_mute(0,muted)
    if OS.has_feature("web"):
        # Compile skinned and first-person shaders behind the loading screen.
        player.reset()
        player.rifle.visible=true
        var stand=Guard.new()
        add_child(stand)
        stand.position=FIRST[0]
        stand.setup(player,station.waypoints,.45)
        stand.set_physics_process(false)
        await RenderingServer.frame_post_draw
        stand.queue_free()
        player.rifle.visible=false
        _title(0.)
        await RenderingServer.frame_post_draw
    _scened=true
    print("BREAKWATER READY")
    if native_windows and OS.get_cmdline_user_args().has("--benchmark"):
        var bench=load("res://desktop/benchmark.gd").new()
        await bench.run(self)
        return
    if OS.has_feature("web"):
        JavaScriptBridge.eval("if (typeof complete === 'function') complete()",true)

func read_preferences():
    var cfg=ConfigFile.new()
    if cfg.load(prefs_file)==OK:
        difficulty=clampi(cfg.get_value("options","skill",1),0,2)
        quality=clampi(cfg.get_value("options","quality",quality),0,quality_names.size()-1)
        muted=cfg.get_value("options","mute",false)
        player.sensitivity=clampf(cfg.get_value("options","sensitivity",.0023),.0008,.0044)
func save_preferences():
    var cfg=ConfigFile.new()
    cfg.set_value("options","skill",difficulty)
    cfg.set_value("options","quality",quality)
    cfg.set_value("options","mute",muted)
    cfg.set_value("options","sensitivity",player.sensitivity)
    cfg.save(prefs_file)

func set_quality(i:int):
    i=clampi(i,0,quality_names.size()-1)
    quality=i
    var vp=get_viewport()
    if desktop:
        desktop.apply(vp,station,i)
        return
    var actual=DisplayServer.window_get_size()
    var target=[960.,1380.,2080.][i]
    vp.scaling_3d_scale=clampf(target/maxf(1.,actual.x),.42,1.)
    vp.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][i]
    vp.mesh_lod_threshold=[6.,4.2,2.1][i]
    station.sun.directional_shadow_max_distance=[28.,41.,64.][i]
    station.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if i<2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    RenderingServer.directional_shadow_atlas_set_size([2048,3072,4096][i],true)

func sound(id:String,at=Vector3.ZERO):
    if audio and not muted:audio.play(id,at)
func _title(t:float):
    player.cam.global_position=Vector3(-8.5+sin(t*.12)*.65,3.92+sin(t*.2)*.15,20.33)
    player.cam.look_at(Vector3(-7.4,4.91,-5.6+cos(t*.11)*.66))
    player.cam.fov=51.
func _process(dt):
    if not _scened:return
    timer+=dt
    if state=="menu":_title(timer)
    if state=="live":
        active_time+=dt
        hit_timer=maxf(0.,hit_timer-dt)
        score_timer=maxf(0.,score_timer-dt)
        banner_time=maxf(0.,banner_time-dt)
        if OS.has_feature("web"):
            lock_check-=dt
            if lock_check<=0.:
                var locked=JavaScriptBridge.eval("!!document.pointerLockElement",true)
                if locked:mouse_armed=true
                elif mouse_armed and active_time>.35:change("paused")
                lock_check=.1
        else:mouse_armed=true
    hud.queue_redraw()

func _physics_process(dt):
    if state!="live":return
    for dropped in guards:
        if dropped.dead and not dropped.has_meta("scavenged") and player.reserve<=120 and dropped.position.distance_squared_to(player.position)<3.25:
            player.reserve+=30
            dropped.set_meta("scavenged",true)
            sound("in")
            score_note="+30     ROUNDS"
            score_timer=1.14
    if phase==0:
        for g in guards:
            if g.dead or not g.has_meta("standby"):continue
            var delay=g.get_meta("standby")
            if player.elapsed>delay or g.health<100. or g.position.distance_to(player.position)<8.:
                g.remove_meta("standby")
                g._next_burst=.55
                g.set_physics_process(true)
            else:g.set_physics_process(false)
    if phase==0 and kills>=FIRST.size():
        phase=1
        notice("PIER CLEAR   /   ACCESS THE RELAY")
    if phase==1:
        var near=player.global_position.distance_to(RELAY)<2.58
        if near and Input.is_physical_key_pressed(KEY_E):
            uplink+=dt/1.65
            if uplink>=1.:complete_link()
        else:uplink=maxf(0.,uplink-dt*.92)
    elif phase==2 and player.global_position.distance_to(EXIT)<2.45:
        score+=500
        change("won")
        sound("win")

func complete_link():
    uplink=1.
    phase=2
    score+=350
    player.reserve=150
    player.hp=100.
    exit_light.visible=true
    station.terminal_lamp.light_color=Color("64ffbc")
    fx.flare(true)
    notice("DATA SECURED   /   REACH THE GREEN FLARE")
    spawn_wave(SECOND)
func notice(msg:String):
    banner=msg
    banner_time=3.1
    sound("confirm")
func change(next:String):
    state=next
    active_time=0.
    var live=state=="live"
    player.active=live
    player.rifle.visible=state!="menu"
    for g in guards:
        if is_instance_valid(g):
            g.process_mode=PROCESS_MODE_INHERIT if live else PROCESS_MODE_DISABLED
    fx.process_mode=PROCESS_MODE_INHERIT if live or state=="menu" else PROCESS_MODE_DISABLED
    ordnance.process_mode=PROCESS_MODE_INHERIT if live else PROCESS_MODE_DISABLED
    mouse_armed=false
    player.suppress_until_release=live and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
    player._click=false
    if not auto_test:
        if OS.has_feature("web"):
            if live:JavaScriptBridge.eval("window.bwCapture && window.bwCapture()",true)
            else:JavaScriptBridge.eval("window.bwRelease && window.bwRelease()",true)
        else:
            Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if live else Input.MOUSE_MODE_VISIBLE
    if audio:audio.ambient(live and not muted)
    if state=="menu":_title(timer)
    hud.queue_redraw()
func deploy():
    for g in guards:
        if is_instance_valid(g):g.queue_free()
    guards.clear()
    phase=0
    kills=0
    headshots=0
    hits=0
    rounds=0
    score=0
    uplink=0.
    hit_timer=0.
    score_timer=0.
    banner_time=0.
    station.terminal_lamp.light_color=Color("ffd395")
    exit_light.visible=false
    player.reset()
    fx.reset()
    ordnance.reset()
    spawn_wave(FIRST)
    change("live")
    sound("title")

func spawn_wave(positions:Array):
    for spot in positions:
        var g=Guard.new()
        add_child(g)
        g.global_position=spot+Vector3.UP*.014
        if not station.clear_at(spot,.35):push_warning("Guard spawn overlaps cover "+str(spot))
        g.setup(player,station.waypoints,[.1,.45,.88][difficulty])
        if phase==0:
            if guards.is_empty():g.cross_lane(Vector3(-4.88,0.,14.7))
            var stagger=[.13,1.8,3.4,5.3,7.3][guards.size()]*[1.35,1.,.56][difficulty]
            g.set_meta("standby",stagger)
            g._next_burst=stagger
            g._next_plan=.02
        g.fired.connect(_enemy_fire)
        g.died.connect(_on_death)
        guards.append(g)

func _on_death():kills+=1
func _enemy_fire(a:Vector3,b:Vector3,damage:float):
    if state!="live":return
    sound("enemy",a)
    fx.tracer(a,b,true)
    if damage>0.:
        var delta=player.global_basis.inverse()*(a-player.global_position)
        hurt_dir=atan2(delta.x,-delta.z)
        player.damage(damage*[.48,.79,1.22][difficulty])
        if player.hp<=0.:
            change("lost")
            sound("loss")
    elif b.distance_to(player.position)<11.:
        fx.chips(b,Vector3.UP,false)

func _player_fire(a:Vector3,b:Vector3,n:Vector3,target:Object):
    if state!="live":return
    rounds+=1
    var dir=(b-player.eye_position()).normalized()
    if target is Guard and not target.dead:
        var critical=target.is_headshot(b)
        target.take_hit(115. if critical else 37.,b,dir)
        hits+=1
        hit_timer=.173
        hit_fatal=target.dead
        if hit_fatal:
            score+=150 if critical else 100
            if critical:headshots+=1
            score_note="+150    HEADSHOT" if critical else "+100    ELIMINATION"
            score_timer=1.15
        sound("hit")
    elif n!=Vector3.ZERO:
        if not ordnance.bullet_impact(b):
            fx.impact(b,n)
            sound("impact",b)
    if rounds%3==1 and a.distance_to(b)>4.:fx.tracer(a,b,false)

func toggle(id:String):
    match id:
        "deploy":
            if state=="paused":change("live")
            else:deploy()
            return
        "difficulty":
            if state!="paused":difficulty=(difficulty+1)%3
        "graphics":set_quality((quality+1)%quality_names.size())
        "quit":
            if native_windows:get_tree().quit()
            return
        "volume":
            muted=not muted
            AudioServer.set_bus_mute(0,muted)
        "sensitivity":
            player.sensitivity+=.0005
            if player.sensitivity>.0044:player.sensitivity=.0008
        "menu":
            for g in guards:g.queue_free()
            guards.clear()
            fx.reset()
            ordnance.reset()
            exit_light.visible=false
            change("menu")
        "full":
            if DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
            else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    save_preferences()
    sound("confirm")

func _input(e):
    if not _scened:return
    if e is InputEventKey and e.pressed and not e.echo:
        if native_windows and (e.keycode==KEY_F11 or (e.alt_pressed and e.keycode==KEY_ENTER)):
            toggle("full")
            return
        if e.keycode==KEY_F3:
            show_stats=not show_stats
            get_viewport().set_input_as_handled()
            return
        if e.keycode==KEY_ESCAPE:
            if state=="live":change("paused")
            elif state=="paused" and not OS.has_feature("web"):change("live")
            return
        if e.physical_keycode==KEY_P and state=="live":
            change("paused")
            return
        if state!="live" and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
            toggle("deploy")
            return
    if state=="live":
        if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_G:
            if ordnance.throw_frag():player.throw_timer=.49
            return
        if e is InputEventMouseMotion and active_time<.20 and not auto_test:return
        if OS.has_feature("web") and not mouse_armed and e is InputEventMouseButton and e.pressed:
            JavaScriptBridge.eval("window.bwCapture && window.bwCapture()",true)
        player.controls(e)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
        var id=hud.hover()
        if id!="":toggle(id)

func _notification(what):
    if not _scened:return
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="live" and not auto_test:change("paused")
    if what==NOTIFICATION_WM_SIZE_CHANGED:set_quality(quality)

