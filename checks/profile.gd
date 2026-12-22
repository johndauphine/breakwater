extends SceneTree
## Fixed-camera render cost attribution. Run from the game root using
## godot --script ../checks/profile.gd --rendering-driver opengl3_angle --resolution 1280x720
var game
var members := {}
var totals := {}
var baseline := Vector2.ZERO
var cache := {}
var shadow_defaults := {}
var instances := []
var hidden := []
const COAST=["scan/coast_rocks_03","scan/coastal_cliff_02","scan/coastal_cliff_04","scan/rock_moss_set_01"]
const FOLIAGE=["scan/grass_medium_02","scan/shrub_02"]
const BATCHABLE=["scan/grass_medium_02","scan/metal_jerrycan_green","scan/wooden_military_crate"]

func _initialize():
    call_deferred("run")

func category(n):
    if game.player.is_ancestor_of(n): return "weapon"
    if game.fx.is_ancestor_of(n): return "fx"
    if not game.station.is_ancestor_of(n): return "guards"
    if n is Label3D: return "labels"
    var ancestor=n
    while ancestor!=game.station:
        if ancestor.scene_file_path.begins_with("res://scans/"):
            return "scan/"+ancestor.scene_file_path.get_file().get_basename()
        ancestor=ancestor.get_parent()
    if n is MeshInstance3D and n.mesh:
        var filename=n.mesh.resource_path
        if filename.begins_with("res://scans/"):return "scan/"+filename.split("/")[3]
        var mat=n.get_active_material(0)
        for key in game.station.mats:
            if game.station.mats[key]==mat:return "batch/"+key
    return "other/"+n.get_class()

func collect():
    for n in game.find_children("*","GeometryInstance3D",true,false):
        if not n.is_visible_in_tree():continue
        var kind=category(n)
        if not members.has(kind):
            members[kind]=[]
            totals[kind]=Vector3.ZERO
        members[kind].append(n)
        shadow_defaults[n]=n.cast_shadow
        var tri=0
        var surfaces=0
        var mesh=null
        var copies=1
        if n is MeshInstance3D:mesh=n.mesh
        if n is MultiMeshInstance3D and n.multimesh:
            mesh=n.multimesh.mesh
            copies=n.multimesh.instance_count
        if mesh:
            surfaces=mesh.get_surface_count()
            if not cache.has(mesh):
                for i in surfaces:
                    var arr=mesh.surface_get_arrays(i)
                    if arr[Mesh.ARRAY_INDEX]!=null:tri+=arr[Mesh.ARRAY_INDEX].size()/3
                    elif arr[Mesh.ARRAY_VERTEX]!=null:tri+=arr[Mesh.ARRAY_VERTEX].size()/3
                cache[mesh]=tri
            tri=cache[mesh]*copies
        totals[kind]+=Vector3(1,surfaces,tri)
    var keys=totals.keys()
    keys.sort_custom(func(a,b):return totals[a].z>totals[b].z)
    print("INVENTORY     nodes/surfaces/full-resolution mesh triangles")
    for key in keys:print("  ",key," ",totals[key])
    return keys

func shadowless(keys):
    for n in shadow_defaults:n.cast_shadow=shadow_defaults[n]
    for key in keys:
        for n in members.get(key,[]):n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func merge_instances(keys,cell):
    for key in keys:
        var batches={}
        for n in members.get(key,[]):
            if not (n is MeshInstance3D) or not n.mesh:continue
            var at=n.global_position
            var id=[n.mesh,n.get_active_material(0),floori(at.x/cell),floori(at.z/cell)]
            if not batches.has(id):batches[id]=[]
            batches[id].append(n)
        for group in batches.values():
            if group.size()<2:continue
            var mm=MultiMesh.new()
            mm.transform_format=MultiMesh.TRANSFORM_3D
            mm.mesh=group[0].mesh
            mm.instance_count=group.size()
            for i in group.size():
                mm.set_instance_transform(i,group[i].global_transform)
                group[i].visible=false
                hidden.append(group[i])
            var inst=MultiMeshInstance3D.new()
            inst.multimesh=mm
            inst.material_override=group[0].material_override
            inst.cast_shadow=group[0].cast_shadow
            game.station.add_child(inst)
            instances.append(inst)
        print("  ",key," ",members[key].size()," originals in ",batches.size()," cells")

func restore_meshes():
    for n in instances:n.free()
    for n in hidden:n.visible=true
    hidden.clear()
    instances.clear()

func sample(tag,frames=4):
    for i in 2: await RenderingServer.frame_post_draw
    var start=Time.get_ticks_usec()
    for i in frames: await RenderingServer.frame_post_draw
    var ms=float(Time.get_ticks_usec()-start)/frames/1000.
    var now=Vector2(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    if tag=="baseline":baseline=now
    print("CASE %-37s %4d draws %8d primitives  saved %4d / %8d  %.2fms" % [tag,now.x,now.y,baseline.x-now.x,baseline.y-now.y,ms])

func run():
    game=preload("res://main.tscn").instantiate()
    game.auto_test=true
    root.add_child(game)
    game.muted=true
    game.set_quality(1)
    game.deploy()
    game.process_mode=Node.PROCESS_MODE_DISABLED
    var sun=game.station.sun
    var keys=collect()
    for i in 7:await RenderingServer.frame_post_draw
    await sample("baseline",8)
    for group in [COAST,FOLIAGE,["guards"],["scan/wooden_military_crate"],COAST+FOLIAGE]:
        shadowless(group)
        await sample("no shadows "+str(group.size())+" "+group[0])
    for cell in [12.,24.,100.]:
        merge_instances(BATCHABLE,cell)
        await sample("coast/grass shadows off + MM "+str(cell))
        restore_meshes()
    merge_instances(BATCHABLE,24.)
    root.mesh_lod_threshold=4.5
    await sample("coast/grass shadows off + MM24 + LOD4.5")
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
    await sample("above plus one cascade")
    restore_meshes()
    shadowless([])
    game.set_quality(1)
    sun.shadow_enabled=false
    await sample("no sun shadows",8)
    sun.shadow_enabled=true
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
    await sample("single sun cascade",8)
    game.set_quality(1)
    root.msaa_3d=Viewport.MSAA_DISABLED
    await sample("no MSAA",8)
    game.set_quality(1)
    root.mesh_lod_threshold=5.0
    await sample("LOD 5",8)
    game.set_quality(1)
    for prefix in ["scan/","batch/","guards","weapon","fx","labels"]:
        var group=[]
        for key in keys:
            if key.begins_with(prefix):group.append_array(members[key])
        for n in group:n.visible=false
        await sample("hide all "+prefix)
        for n in group:n.visible=true
    for key in keys:
        if key in ["guards","weapon","fx","labels"]:continue
        if totals[key].z<3000 and totals[key].x<8:continue
        for n in members[key]:n.visible=false
        await sample("hide "+key,2)
        for n in members[key]:n.visible=true
    game.set_quality(0)
    await sample("low preset",8)
    game.set_quality(1)
    await sample("baseline repeat",8)
    quit()
