extends SceneTree
## Run from the workspace with the portable engine's --path game option:
## --headless --script ../checks/mission_test.gd --fixed-fps 60
## All movement, shooting, reloading and interaction pass through Godot input.
## The bot can turn instantly but never teleports or changes ammo, hits or HP.

var game
var player
var failed := 0
var seed_id := 414
var cues: Array[String] = []
var tick := 0

func _initialize():
    call_deferred("run")

func check(condition: bool, label: String):
    print("PASS " if condition else "FAIL ", label)
    if not condition:
        failed += 1

func key(k: Key, down: bool):
    var event := InputEventKey.new()
    event.pressed = down
    event.physical_keycode = k
    event.keycode = k
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func mouse(button: MouseButton, down: bool):
    var event := InputEventMouseButton.new()
    event.pressed = down
    event.button_index = button
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func tap(k: Key):
    key(k,true)
    key(k,false)

func wait_ticks(count: int):
    for i in count:
        await physics_frame
        tick += 1

func seed_guards():
    for i in game.guards.size():
        var g = game.guards[i]
        g._rng.seed = 501 + i
        g._body.rng.seed = 201 + i

func vacant(pos: Vector3) -> bool:
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = player.hull.shape
    query.transform = Transform3D(Basis.IDENTITY, Vector3(pos.x,.93,pos.z))
    query.collision_mask = 1
    return game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func can_see(g, point: Vector3) -> bool:
    var q := PhysicsRayQueryParameters3D.create(player.eye_position(),point,3,[player.get_rid()])
    var result = game.get_world_3d().direct_space_state.intersect_ray(q)
    return result.get("collider") == g

func aim_at(point: Vector3):
    var dir: Vector3 = player.eye_position().direction_to(point)
    player.rotation.y = atan2(-dir.x,-dir.z) - player._kick.y
    player.pitch = asin(dir.y) - player._kick.x

func visible_guard(torso := false):
    var found = null
    var dist := INF
    for g in game.guards:
        if g.dead:
            continue
        var point: Vector3 = g.global_position+Vector3.UP if torso else g._head.global_position
        var d: float = player.global_position.distance_to(g.global_position)
        if d<dist and can_see(g,point):
            dist = d
            found = g
    return found

func shoot(g, torso := false):
    var point: Vector3 = g.global_position+Vector3.UP if torso else g._head.global_position
    aim_at(point)
    mouse(MOUSE_BUTTON_LEFT,true)
    await wait_ticks(1)
    mouse(MOUSE_BUTTON_LEFT,false)
    await wait_ticks(7)

func clear_wave(count: int) -> bool:
    var start := tick
    mouse(MOUSE_BUTTON_RIGHT,true)
    await wait_ticks(14)
    while game.kills < count and tick-start<750 and game.state=="live":
        var g = visible_guard()
        if g and player.ammo>0 and player.reload_progress<0:
            await shoot(g)
        else:
            await wait_ticks(4)
    mouse(MOUSE_BUTTON_RIGHT,false)
    print("Wave result ",game.kills," kills, ",game.headshots," headshots, ",game.rounds," rounds, HP ",player.hp)
    if game.kills < count:
        for g in game.guards:
            if not g.dead:
                print("Remaining guard ",g.global_position," path ",g._path," sight ",g._sight)
    return game.kills >= count

func route_to(destination: Vector3):
    var graph = game.guards[0]._nav
    var space = game.get_world_3d().direct_space_state
    var route = graph.route(space, player.global_position,destination)
    print("Planned route ",route)
    if route.is_empty() or route[-1].distance_to(destination)>.2:
        return false
    var from = player.global_position
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = player.hull.shape
    query.collision_mask = 1
    for point in route:
        query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x,.925,from.z))
        query.motion = point-from
        query.motion.y = 0
        var fraction = space.cast_motion(query)
        if fraction.size()<1 or fraction[0]<.997:
            print("Blocked capsule sweep ", from," to ",point," fraction ",fraction)
            return false
        from = point
    key(KEY_W,true)
    for point in route:
        var elapsed := 0
        while player.global_position.distance_to(point)>.42:
            var dir: Vector3 = point - player.global_position
            player.rotation.y = atan2(-dir.x,-dir.z)
            player.pitch = 0
            await wait_ticks(1)
            elapsed += 1
            if game.state=="won":
                key(KEY_W,false)
                return true
            if elapsed > 270 or game.state!="live":
                key(KEY_W,false)
                print("Blocked at ",player.global_position," toward ",point)
                return false
    key(KEY_W,false)
    await wait_ticks(14)
    print("Player walked to ",player.global_position)
    return true

func finish():
    game.queue_free()
    # The native dummy audio thread runs in real time even at --fixed-fps.
    for i in 40:
        OS.delay_msec(10)
        await process_frame
    print("Mission test completed with ",failed," failure(s)")
    quit(1 if failed else 0)

func run():
    seed(seed_id)
    game = load("res://main.tscn").instantiate()
    game.auto_test = true
    root.add_child(game)
    player = game.player
    player.cue.connect(func(id): cues.append(id))
    game.difficulty = 1
    await wait_ticks(4)
    check(game.state=="menu" and not player.active, "menu and inactive input")
    tap(KEY_ENTER)
    seed_guards()
    await wait_ticks(3)
    check(game.state=="live" and player.active and game.guards.size()==5, "deploy five active opponents")
    check(vacant(player.global_position), "player spawn clear for standing capsule")
    for spot in game.FIRST+game.SECOND:
        check(vacant(spot) and game.station.clear_at(spot,.35), "spawn clear "+str(spot))
    var last_pos: Array[Vector3] = []
    for g in game.guards:
        last_pos.append(g.global_position)
    var elapsed := 0
    var injured := false
    while game.state=="live" and elapsed<1800:
        await wait_ticks(1)
        injured = injured or player.hp<100
        elapsed += 1
    var responding := 0
    for i in game.guards.size():
        var g = game.guards[i]
        if g.global_position.distance_to(last_pos[i])>.5 or g._sight:
            responding += 1
    print("Unprotected initial contact ",elapsed/60.0," seconds, ",responding," guards responding")
    check(responding>=4, "guards approach or acquire player")
    check(injured and game.state=="lost" and player.hp==0 and not player.active, "enemy fire damages and defeats stationary player")
    tap(KEY_ENTER)
    seed_guards()
    await wait_ticks(3)
    check(game.state=="live" and player.hp==100 and game.rounds==0 and game.kills==0 and player.ammo==30, "fresh deployment after death")
    tap(KEY_P)
    var before = player.elapsed
    await wait_ticks(10)
    check(game.state=="paused" and before==player.elapsed,"pause freezes player")
    tap(KEY_ENTER)
    check(game.state=="live", "resume")
    mouse(MOUSE_BUTTON_RIGHT,true)
    await wait_ticks(14)
    check(player.aim>.99, "aim down sights")
    var g = visible_guard(true)
    check(g!=null, "initial torso target")
    if g:
        await shoot(g,true)
        check(is_equal_approx(g.health,63.) and player.ammo==29 and game.rounds==1 and game.hits==1, "body ray hits for 37 and consumes a round")
        await shoot(g)
        check(g.dead and game.kills==1 and game.headshots==1 and game.score==150 and g.collision_layer==0, "lethal helmet ray, points and corpse collision removal")
    mouse(MOUSE_BUTTON_RIGHT,false)
    var first_ok = await clear_wave(5)
    check(first_ok and game.phase==1,"secure pier and unlock uplink")
    if not first_ok:
        await finish()
        return
    var needed = 30-player.ammo
    var reserve = player.reserve
    tap(KEY_R)
    await wait_ticks(4)
    check(player.reload_progress>0., "manual reload starts")
    await wait_ticks(132)
    check(player.reload_progress<0 and player.ammo==30 and player.reserve==reserve-needed, "reload conserves ammunition")
    check(cues.has("out") and cues.has("in") and cues.has("bolt"), "reload foley sequence")
    # Empty a full magazine into the ground to exercise held input, impacts,
    # and the automatic reload branch before crossing the open apron.
    var before_rounds = game.rounds
    var before_reserve = player.reserve
    player.pitch = -1.12
    mouse(MOUSE_BUTTON_LEFT,true)
    var held := 0
    while player.ammo>0 and held<170:
        await wait_ticks(1)
        held += 1
    mouse(MOUSE_BUTTON_LEFT,false)
    await wait_ticks(8)
    check(game.rounds-before_rounds==30 and player.ammo==0 and player.reload_progress>=0., "held fire empties magazine and auto-reloads")
    check(game.fx.marks.size()>=25, "world impacts leave surface marks")
    await wait_ticks(140)
    check(player.ammo==30 and player.reserve==before_reserve-30, "automatic reload conserves reserve ammunition")
    player.pitch = 0
    tap(KEY_SPACE)
    await wait_ticks(15)
    check(player.global_position.y>.32, "jump clears ground")
    await wait_ticks(43)
    check(player.is_on_floor() and cues.has("land"), "landing and contact sound")
    var relay = Vector3(game.RELAY.x,0.,game.RELAY.z+1.25)
    var arrived = await route_to(relay)
    check(arrived and player.global_position.distance_to(game.RELAY)<2.58, "standing capsule and W input reach relay")
    if not arrived:
        await finish()
        return
    check(player.hp==100., "health recovers in safety")
    key(KEY_E,true)
    await wait_ticks(40)
    key(KEY_E,false)
    var progress = game.uplink
    await wait_ticks(10)
    check(progress>.2 and game.uplink<progress and game.phase==1,"partial E hold decays when released")
    key(KEY_E,true)
    await wait_ticks(106)
    key(KEY_E,false)
    seed_guards()
    check(game.phase==2 and game.uplink>=1. and game.exit_light.visible and game.guards.size()==9, "E hold secures link and spawns reinforcements")
    if game.phase!=2:
        await finish()
        return
    var second_ok = await clear_wave(9)
    check(second_ok, "reinforcements find player and can be eliminated")
    var extracted = await route_to(game.EXIT)
    check(extracted and game.state=="won" and not player.active, "walk to flare and trigger extraction victory")
    print("Final score ",game.score," in ",player.elapsed," seconds")
    tap(KEY_ENTER)
    await wait_ticks(4)
    check(game.state=="live" and game.score==0 and game.phase==0 and game.guards.size()==5 and not game.exit_light.visible,"restart after victory")
    await finish()


