extends RefCounted
## An optional combat benchmark for packaged Windows builds. Pass -- --benchmark.
## The run changes quality in memory only, reports frame times and closes.
var game

func run(current) -> void:
    var tree:SceneTree = current.get_tree()
    current.auto_test = true
    current.set_process_input(false)
    current.difficulty = 1
    current.show_stats = true
    current.muted = false
    AudioServer.set_bus_mute(0, true)
    var passed := true
    print("BENCH ", RenderingServer.get_video_adapter_name(), " ", tree.root.size,
        " ", RenderingServer.get_current_rendering_driver_name(), " vsync=", DisplayServer.window_get_vsync_mode())
    for q in current.quality_names.size():
        current.set_quality(q)
        var ok := await measure(current,current.quality_names[q])
        passed = passed and ok
    # Keep the node awaiting this coroutine alive until we request exit.
    current.change("paused")
    current.muted = true
    if current.audio:
        current.audio.queue_free()
        current.audio = null
    await tree.create_timer(.5).timeout
    tree.quit(0 if passed else 1)

func start_match():
    seed(414)
    game.deploy()
    for i in game.guards.size():
        var g = game.guards[i]
        g._rng.seed = 501 + i
        g._body.rng.seed = 201 + i
        g._body.phase = fmod(i * .235 + .15, 1.)
        g._body.clock = i * 1.74

func aim(pressed: bool):
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_RIGHT
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func measure(current, label:String) -> bool:
    game = current
    var player = game.player
    start_match()
    # Let the rendering pipelines compile before the timed pass.
    player._click = true
    for i in 20: await RenderingServer.frame_post_draw
    start_match()
    for i in 6: await RenderingServer.frame_post_draw
    var times := PackedFloat64Array()
    var start := Time.get_ticks_usec()
    var previous := start
    var next_shot := .3
    var scoped := false
    while previous - start < 6_000_000 and game.state == "live":
        # Sustain a full pass even if the stationary player takes fire.
        player.hp = 100.
        var t := (previous - start) * .000001
        player.rotation.y = -.071 + .23 * sin(t * 1.6)
        if t >= next_shot:
            player._click = true
            next_shot += .32
        if scoped != (t >= 2. and t < 3.4):
            scoped = not scoped
            aim(scoped)
        await RenderingServer.frame_post_draw
        var now := Time.get_ticks_usec()
        times.append((now - previous) * .001)
        previous = now
    aim(false)
    if times.is_empty():
        push_error("The live benchmark never started.")
        return false
    times.sort()
    var elapsed := (previous - start) * .000001
    var line := "BENCH %s preset=%d frames=%d seconds=%.3f avg=%.2f FPS median=%.2fms p95=%.2fms shots=%d state=%s" % [
        label, game.quality, times.size(), elapsed, times.size() / elapsed,
        times[floori(.5 * times.size())], times[ceili(.95 * times.size()) - 1], game.rounds, game.state]
    print(line)
    return game.rounds > 0 and elapsed >= 6.
