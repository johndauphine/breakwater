extends SceneTree
## godot --path game --fixed-fps 60 --script ../checks/native_capture.gd -- --quality=2 --label=win
## godot --path game --script ../checks/native_capture.gd -- --quality=2 --label=win --bench
## Benchmark and capture are separate so image readback never affects frame timings.

const SHOTS := ["menu", "play", "optic", "fight", "cover", "near", "extract"]
var game
var player
var quality := 2
var label := "native"
var folder := ""
var failed := false
var drill := preload("res://desktop/benchmark.gd").new()

func _initialize():
    call_deferred("run")

func run():
    var args := OS.get_cmdline_user_args()
    for arg in args:
        if arg.begins_with("--quality="): quality = arg.trim_prefix("--quality=").to_int()
        if arg.begins_with("--label="): label = arg.trim_prefix("--label=")
    if DisplayServer.get_name() == "headless" or not label.is_valid_filename() or quality < 0:
        push_error("Provide a real display, a valid filename label and a supported graphics preset.")
        quit(1)
        return
    if args.has("--bench") and OS.get_cmdline_args().has("--fixed-fps"):
        push_error("Remove --fixed-fps when measuring real-time performance.")
        quit(1)
        return
    seed(414)
    game = preload("res://main.tscn").instantiate()
    game.auto_test = true
    root.add_child(game)
    game.set_process_input(false) # Menu clicks cannot change saved options.
    game.difficulty = 1
    game.muted = false
    AudioServer.set_bus_mute(0, true)
    game.set_quality(quality)
    if game.quality != quality:
        push_error("Requested graphics preset is unavailable on this renderer.")
        failed = true
    player = game.player
    drill.game = game
    print("NATIVE ", label, " preset=", game.quality, " size=", root.size, " scale=", root.scaling_3d_scale,
        " renderer=", RenderingServer.get_current_rendering_method(), " driver=", RenderingServer.get_current_rendering_driver_name(),
        " gpu=", RenderingServer.get_video_adapter_name(), " vsync=", DisplayServer.window_get_vsync_mode())
    if args.has("--bench"):
        var passed := await drill.measure(game,label)
        if not passed: failed = true
    else:
        await capture()
    game.queue_free()
    # The dummy audio thread drains in real time, even at --fixed-fps.
    for i in 40:
        OS.delay_msec(10)
        await process_frame
    quit(1 if failed else 0)

func viewpoint(at: Vector3, target: Vector3):
    player.global_position = at
    player.velocity = Vector3.ZERO
    var dir := (at + Vector3.UP * 1.612).direction_to(target)
    player.rotation.y = atan2(-dir.x, -dir.z)
    player.pitch = asin(dir.y)
    player.cam.reset_physics_interpolation()

func capture():
    folder = ProjectSettings.globalize_path("res://project.godot").get_base_dir().path_join("../checks").simplify_path()
    if not OS.has_feature("editor"):
        folder = OS.get_user_data_dir().path_join("checks")
    if DirAccess.make_dir_recursive_absolute(folder) != OK:
        failed = true
        push_error("Cannot create " + folder)
        return
    var base := label
    var n := 1
    while SHOTS.any(func(s): return FileAccess.file_exists(output(s))):
        n += 1
        label = base + "_" + str(n)
    print("CAPTURE ", folder.path_join(label), "_*.png")
    await shot("menu", 10)
    drill.start_match()
    await shot("play", 31)
    drill.aim(true)
    await shot("optic", 17)
    drill.aim(false)
    for i in 3:
        player._click = true
        for j in 8: await RenderingServer.frame_post_draw
    await shot("fight", 18)
    viewpoint(Vector3(-3.35, .014, 22.46), Vector3(-2.1, 1.5, 12.))
    await shot("cover", 9)
    viewpoint(Vector3(-.8, .014, -.15), Vector3(4., 3.1, -14.))
    await shot("near", 9)
    # Stage the return leg using the real reinforcements and extraction flare.
    for g in game.guards: g.queue_free()
    game.guards.clear()
    game.complete_link()
    viewpoint(Vector3(-1., .014, -8.), Vector3(-6., 1.8, 12.))
    await shot("extract", 12)

func output(tag: String) -> String:
    return folder.path_join(label + "_" + tag + ".png")

func shot(tag: String, frames: int):
    for i in frames: await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image == null or image.is_empty() or image.save_png(output(tag)) != OK:
        failed = true
        push_error("Failed to capture " + tag)
    print("SHOT ", tag, " state=", game.state, " draws=", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
        " primitives=", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
