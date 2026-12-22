extends SceneTree
## Run with --headless --fixed-fps 60 --script ../checks/ordnance_test.gd
var game
var grenades
var failures:=0

func _initialize():
    call_deferred("run")

func wait(count:int):
    for i in count:await physics_frame

func check(ok:bool,description:String):
    print("PASS " if ok else "FAIL ",description)
    if not ok:failures+=1

func run():
    game=load("res://main.tscn").instantiate()
    root.add_child(game)
    game.auto_test=true
    game.muted=true
    grenades=game.ordnance
    check(not grenades.throw_frag(),"menu cannot throw")
    game.deploy()
    for g in game.guards:g.set_meta("standby",90.)
    await wait(2)
    var throw_event=InputEventKey.new()
    throw_event.pressed=true
    throw_event.physical_keycode=KEY_G
    throw_event.keycode=KEY_G
    Input.parse_input_event(throw_event)
    Input.flush_buffered_events()
    check(grenades.stock==1 and grenades._flight.size()==1,"G casts a projectile and consumes one frag")
    if grenades._flight.is_empty():
        quit(1)
        return
    check(not grenades.throw_frag(),"cooldown prevents overlapping throws")
    await wait(13)
    var paused=grenades._flight[0].body.global_position
    game.change("paused")
    await wait(15)
    check(grenades._flight[0].body.global_position==paused,"pause preserves projectile position")
    game.change("live")
    for g in game.guards:g.set_meta("standby",90.)
    var bounced=false
    for i in range(90):
        await wait(1)
        if not grenades._flight.is_empty() and grenades._flight[0].body.velocity.y>0 and grenades._flight[0].body.position.y<.3:
            bounced=true
    check(bounced,"pavement redirects downward velocity")
    check(grenades._blasts.is_empty(),"fuse remains live after pause")
    await wait(14)
    check(grenades._flight.is_empty() and grenades._blasts.size()==1,"delayed explosion consumes projectile")
    check(game.kills==1 and game.score==100,"blast credits guard kill once")
    check(grenades.throw_frag(),"second frag can be thrown")
    await wait(40)
    check(grenades.stock==0 and not grenades.throw_frag(),"empty stock denies throw")
    grenades.reset()
    await wait(2)
    check(grenades.stock==2 and grenades.get_child_count()==0,"reset clears all ordnance")
    var behind=game.guards[3]
    behind.global_position=Vector3(-9.1,0,14.9)
    var health=behind.health
    var origin=Vector3(-9.1,.82,10.1)
    grenades._explode(origin,false)
    check(behind.health==health,"solid cargo absorbs blast")
    var exposed=game.guards[4]
    exposed.global_position=Vector3(2.,0.,-1.)
    grenades._explode(Vector3(2.,.82,-.3),false)
    check(exposed.dead,"unobstructed target takes radial damage")
    var d=game.station.red_drums[0]
    check(grenades.bullet_impact(d+Vector3.BACK*.265) and not grenades.bullet_impact(d),"red drum triggers once")
    check(not grenades.bullet_impact(Vector3(0,0,0)),"unrelated wall impact ignored")
    game.player.hp=10.
    grenades._explode(game.player.eye_position()-Vector3.UP*.4,false)
    check(game.player.hp==1. and game.state=="live","splash leaves player alive")
    game.deploy()
    await wait(2)
    check(grenades._used.is_empty() and grenades._blasts.is_empty() and grenades.stock==2,"redeploy clears drum and blast state")
    game.queue_free()
    await wait(4)
    print("Ordnance failures ",failures)
    quit(1 if failures else 0)

