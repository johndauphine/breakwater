extends SceneTree
## Generate registration and animation review stills in a sky-lit studio.
func _initialize() -> void:
	build.call_deferred()

func build() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var setup := env.environment
	scene.add_child(env)
	setup.background_mode = Environment.BG_SKY
	setup.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("#98acc2")
	sky.sky_horizon_color = Color("#dcdfda")
	sky.ground_bottom_color = Color("#474d48")
	sky.ground_horizon_color = Color("#a6abae")
	setup.sky.sky_material = sky
	setup.tonemap_mode = Environment.TONE_MAPPER_ACES
	setup.ssao_enabled = true
	setup.ssao_radius = 0.26
	setup.ssao_intensity = 1.5
	var sun := DirectionalLight3D.new()
	scene.add_child(sun)
	sun.position = Vector3(-1,0.8,-0.7)
	sun.look_at(Vector3.ZERO)
	sun.light_color = Color("#ffddaf")
	sun.light_energy = 2.1
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.near = .025
	cam.fov = 68
	cam.current = true
	var gun := preload("res://weapon/rifle.gd").new()
	cam.add_child(gun)
	DirAccess.make_dir_recursive_absolute("res://weapon/.review")
	for shot in [["aim",1.0,0.0,-1.0],["hip",0.0,0.0,-1.0],["load",0.0,0.0,0.25],["load2",0.0,0.0,0.64],["catch",0.0,0.0,0.844],["run",0.0,1.0,-1.0],["fire",0.0,0.0,-1.0],["smoke",0.0,0.0,-1.0]]:
		cam.fov = 49 if shot[1] == 1.0 else 68
		if shot[0] == "fire":
			gun.fire()
		gun.pose(0.05 if shot[0] == "smoke" else 0.016,shot[1],0.0,shot[2],true,shot[3],Vector2.ZERO)
		for i in range(10):
			await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.save_png("res://weapon/.review/" + str(shot[0]) + ".png")
		print("Rendered ",shot[0])
	quit()

