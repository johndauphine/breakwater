extends RefCounted
## This resource is excluded from Web. Game state, level, actors and input
## stay in the same scene. Only Forward+ presentation is configured here.

var practicals: Array[Light3D] = []
var last_quality := -1
var bounce: VoxelGI

func default_quality() -> int:
    if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
        return 3
    return 2

func prepare(station, fx, player) -> void:
    _quay_details(station)
    for mat in [station.mats.road,station.mats.red,station.mats.teal]:
        var name := "asphalt_04" if mat == station.mats.road else "rusty_painted_metal"
        for slot in [["color_tex","d"],["nrm_tex","n"],["orm_tex","arm"]]:
            var path := "res://desktop/textures/%s_%s.jpg" % [name,slot[1]]
            mat.set_shader_parameter(slot[0], load(path))
    var env: Environment = station.env
    var panes := ShaderMaterial.new()
    panes.shader = preload("res://desktop/windows.gdshader")
    panes.set_shader_parameter("panorama",env.sky.sky_material.get_shader_parameter("pano"))
    panes.set_shader_parameter("weather",preload("res://surface/variance.png"))
    for mesh in station.find_children("*","MeshInstance3D",true,false):
        if mesh.mesh and mesh.mesh.get_surface_count()>0 and mesh.get_active_material(0)==station.mats.glass:
            mesh.material_override=panes
    env.sky.sky_material.set_shader_parameter("desktop",true)
    env.ambient_light_sky_contribution = .66
    env.ambient_light_color = Color("a4bddc")
    env.ambient_light_energy = .67
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = .97
    env.tonemap_white = 7.
    env.adjustment_contrast = 1.045
    env.adjustment_saturation = .97
    env.fog_light_color = Color("a6bbca")
    env.fog_sun_scatter = .17
    env.fog_aerial_perspective = .23
    env.fog_sky_affect = .015
    env.volumetric_fog_density = .0037
    env.volumetric_fog_albedo = Color("b4c1d5")
    env.volumetric_fog_anisotropy = .51
    env.volumetric_fog_length = 56.
    env.volumetric_fog_ambient_inject = .42
    env.volumetric_fog_gi_inject = 0.
    env.volumetric_fog_sky_affect = .19
    env.volumetric_fog_temporal_reprojection_amount = .78
    env.glow_enabled = true
    env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
    env.glow_normalized = true
    env.glow_intensity = .31
    env.glow_strength = .95
    env.glow_hdr_threshold = 1.19
    env.glow_hdr_scale = 1.47
    env.glow_hdr_luminance_cap = 5.
    for i in 7:env.set_glow_level(i,[.32,.9,1.,.81,.64,.2,0.][i])
    env.ssao_radius = 1.12
    env.ssao_intensity = 2.47
    env.ssao_power = 1.51
    env.ssao_detail = .81
    env.ssao_light_affect = .21
    env.ssao_sharpness = .92
    env.ssil_radius = 2.7
    env.ssil_intensity = 1.28
    env.ssil_normal_rejection = .91
    env.ssr_depth_tolerance = .17
    env.ssr_fade_in = .13
    env.ssr_fade_out = 1.51
    var sun: DirectionalLight3D = station.sun
    sun.light_color = Color("ffdbb3")
    sun.light_energy = 3.04
    sun.light_specular = .68
    sun.light_volumetric_fog_energy = .89
    sun.shadow_bias = .032
    sun.shadow_normal_bias = .86
    sun.shadow_blur = .94
    sun.directional_shadow_split_1 = .105
    sun.directional_shadow_split_2 = .29
    sun.directional_shadow_split_3 = .57
    sun.directional_shadow_fade_start = .88
    player.cam.far = 335.
    for lamp in fx.lights:
        lamp.light_volumetric_fog_energy = 1.19
        lamp.light_specular = .56
        lamp.omni_range = 6.42
        lamp.light_indirect_energy = .7
    station.terminal_lamp.light_volumetric_fog_energy = .61
    # Luminaires coincide with the lamps on the quay. Bake no player
    # geometry into the lighting, so carrying the rifle cannot leave a trail.
    for z in [26.,14.,2.,-10.,-22.]:
        _lamp(station,Vector3(-16.15,6.94,z),Vector3(-14.,0.,z),Color("ffdea4"),6.,10.,46.)
    _lamp(station,Vector3(6.,6.72,-13.16),Vector3(6.,.6,-11.64),Color("c1deff"),5.8,9.,39.)

func _quay_details(station) -> void:
    # Surface dressing only. Keep the mission's collisions, navigation and
    # random sequence independent of these small pieces.
    var rng := RandomNumberGenerator.new()
    rng.seed = 1057
    for pair in [Vector2(-4.95,20.6),Vector2(-5.78,19.32),Vector2(3.65,20.64),
            Vector2(-8.82,15.32),Vector2(3.12,13.93),Vector2(-3.44,5.67),
            Vector2(-5.3,-8.26),Vector2(7.76,-11.17),Vector2(-13.1,18.4)]:
        for j in 34:
            var radius := rng.randf_range(.014,.116) * (1. if j < 7 else .45)
            var point := Vector3(pair.x+rng.randfn(0.,.77),0.,pair.y+rng.randfn(0.,.41))
            var tilt := Basis.from_euler(Vector3(rng.randfn(0.,.37),rng.randf()*TAU,rng.randfn(0.,.16)))
            var shard := BoxMesh.new()
            shard.size = Vector3(radius*1.84,radius*.44,radius*.93)
            station._batch(shard,Transform3D(tilt,point),["stone","iron","black"][j%3])
    for at in [Vector3(-3.05,0.,21.3),Vector3(2.36,0.,14.46),Vector3(-2.7,0.,5.6)]:
        for j in 16:
            var a:Vector3 = at + Vector3(rng.randfn(0.,.38),.006,rng.randfn(0.,.28))
            var end := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
            station.pipe(a,a+end*.052,.0057,"yellow",6,.0043)
    # Steel drainage grates on the two loading lanes.
    for at in [Vector3(-5.17,.006,22.57),Vector3(4.4,.006,16.18),Vector3(4.4,.006,-7.37)]:
        station.box(at,Vector3(.82,.012,.39),"black")
        for i in 18:
            station.box(at+Vector3(-.381+.045*i,.011,0.),Vector3(.019,.021,.38),"steel")
        for side in [-1.,1.]:
            station.box(at+Vector3(0.,.011,side*.18),Vector3(.82,.024,.032),"steel")
    station._flush()

func _lamp(parent,at:Vector3,target:Vector3,tint:Color,power:float,reach:float,cone:float) -> void:
    var light := SpotLight3D.new()
    parent.add_child(light)
    light.position = at
    light.look_at(target)
    light.light_color = tint
    light.light_energy = power
    light.light_volumetric_fog_energy = .67
    light.spot_range = reach
    light.spot_angle = cone
    light.spot_angle_attenuation = .54
    practicals.append(light)

func apply(vp:Viewport,station,q:int) -> void:
    # Keep the HUD at output resolution. Performance and Balanced use spatial
    # upscaling, High and Ultra use temporal AA at native resolution.
    var width_limit:float = [1152.,1600.,2560.,8192.][q]
    var width := maxf(DisplayServer.window_get_size().x,1.)
    var scale3 := minf([.80,.92,1.,1.][q],clampf(width_limit/width,.42,1.))
    vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale3<.999 else Viewport.SCALING_3D_MODE_BILINEAR
    vp.scaling_3d_scale = scale3
    if last_quality == q:return
    last_quality = q
    var env: Environment = station.env
    var sun: DirectionalLight3D = station.sun
    vp.msaa_3d = Viewport.MSAA_DISABLED
    vp.use_taa = q>=2
    vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if q>=2 else Viewport.SCREEN_SPACE_AA_SMAA
    vp.mesh_lod_threshold = [3.8,2.5,1.14,.62][q]
    vp.texture_mipmap_bias = [-.05,-.11,-.29,-.36][q]
    env.fog_density = .0021 if q>=2 else .0047
    env.ssao_enabled = q>=1
    env.ssil_enabled = q>=2
    env.ssr_enabled = q>=1
    env.ssr_max_steps = [32,46,76,128][q]
    env.volumetric_fog_enabled = q>=2
    if q==3 and not bounce:
        # Voxelize the fixed pier once, using checks/bake_station.gd.
        # Lights and indirect illumination still update during play.
        bounce = VoxelGI.new()
        bounce.position = Vector3(0.,6.125,0.)
        bounce.size = Vector3(64.,16.,64.)
        bounce.subdiv = VoxelGI.SUBDIV_256
        bounce.data = load("res://desktop/bounce.res")
        station.add_child(bounce)
    if bounce:bounce.visible = q==3
    sun.shadow_contact_shadows_allow = q>=2
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q>=2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_split_1 = .105 if q>=2 else .28
    sun.directional_shadow_max_distance = [36.,52.,68.,82.][q]
    sun.light_angular_distance = [0.,0.,.42,.56][q]
    for light in practicals:light.visible=q>=1
    RenderingServer.directional_shadow_atlas_set_size([2048,3072,4096,8192][q],q<3)
    print("DESKTOP ",RenderingServer.get_current_rendering_driver_name()," graphics=",q," scale=",scale3)
