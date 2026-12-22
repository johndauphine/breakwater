extends SceneTree
## Bake the static station once with the Forward+ renderer.
## godot --path game --rendering-method forward_plus --audio-driver Dummy --script ../checks/bake_station.gd
const VOLUME_SIZE := Vector3(64.,16.,64.)
const VOLUME_CENTER := Vector3(0.,6.125,0.)
const SUBDIV := VoxelGI.SUBDIV_256
const OUT := "res://desktop/bounce.res"

func _initialize():
    call_deferred("run")

func run():
    var dry := OS.get_cmdline_user_args().has("--dry-run")
    if not dry and RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("Use Forward+ with a display. The headless renderer discards the baked voxels.")
        quit(1)
        return
    var station = preload("res://level/station.gd").new()
    root.add_child(station)
    station.build()
    # Godot's CPU voxelizer needs a StandardMaterial3D to determine the
    # reflected color of surfaces that use custom world-space shaders.
    var proxies := {}
    var colors := {"road":"58585b", "wall":"b2afa9", "stone":"969393",
        "iron":"596568", "bone":"c1c2c2", "red":"ae4f34", "teal":"356575",
        "barrier":"797973", "tread":"6a777a"}
    for id in colors:
        var proxy := StandardMaterial3D.new()
        proxy.albedo_color = Color(colors[id])
        proxies[station.mats[id]] = proxy
    for mesh in station.find_children("*","MeshInstance3D",true,false):
        if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
        elif mesh.mesh and mesh.mesh.get_surface_count() > 0:
            var m = mesh.get_active_material(0)
            if proxies.has(m):
                mesh.material_override = proxies[m]
    for mm in station.find_children("*","MultiMeshInstance3D",true,false):
        if mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            mm.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    var probe := VoxelGI.new()
    probe.size = VOLUME_SIZE
    probe.position = VOLUME_CENTER
    probe.subdiv = SUBDIV
    station.add_child(probe)
    var start := Time.get_ticks_msec()
    probe.bake(station, dry)
    if dry:
        print("Occupied cells ",probe.get_child(0).multimesh.instance_count," timed ",Time.get_ticks_msec()-start," ms")
    else:
        var data := probe.data
        if not data or data.get_data_cells().is_empty() or data.get_level_counts().is_empty():
            push_error("Empty probe")
            quit(1)
            return
        print("Voxelized ",data.get_octree_size()," levels ",data.get_level_counts()," in ",Time.get_ticks_msec()-start," ms")
        data.energy = .78
        data.propagation = .47
        data.use_two_bounces = true
        data.interior = false
        data.dynamic_range = 4.
        data.bias = 1.3
        data.normal_bias = 1.5
        var path := ProjectSettings.globalize_path(OUT).simplify_path()
        if ResourceSaver.save(data,path,ResourceSaver.FLAG_COMPRESS) != OK:
            push_error("Cannot save " + path)
            quit(1)
            return
        var test := ResourceLoader.load(path,"VoxelGIData",ResourceLoader.CACHE_MODE_IGNORE) as VoxelGIData
        if not test or test.get_level_counts() != data.get_level_counts() or test.get_data_cells().size() != data.get_data_cells().size():
            push_error("Corrupt voxel data")
            quit(1)
            return
        print("Verified ",path," bytes ",FileAccess.open(path,FileAccess.READ).get_length())
    station.queue_free()
    await process_frame
    quit()
