extends SceneTree
## Exercise ADS alignment, muzzle range and pooled effect lifetimes.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.near = 0.025
	camera.current = true
	camera.fov = 49.0
	camera.position = Vector3(-2,1.61,26)
	camera.rotation = Vector3(-0.028,-0.071,0)
	var frames := 0
	var rounds := 0
	for fps in [20,30,60,90,120,144]:
		var rifle := preload("res://weapon/rifle.gd").new()
		camera.add_child(rifle)
		var dt := 1.0 / float(fps)
		var delay := 0.5
		var shot_count := 0
		for i in range(7 * fps):
			var t := i * dt
			var ads := smoothstep(0.5,0.69,t)-smoothstep(2.95,3.0,t)+smoothstep(5.47,5.69,t)
			var reload_t := (t-3.0)/2.15 if t>=3.0 and t<=5.15 else -1.0
			if t>=delay and shot_count<30:
				rifle.fire()
				shot_count += 1
				delay = 0.5 + 0.08*shot_count
				rounds += 1
			rifle.pose(dt,ads,0.8,1.0-smoothstep(0.1,0.44,t),t<1.4 or t>1.83,reload_t,Vector2(20,-10))
			frames += 1
			var muzzle := rifle.muzzle_position()
			assert(muzzle.is_finite() and camera.global_position.distance_to(muzzle) < 0.36)
			assert(rifle._left_arm.transform.is_finite() and rifle._right_arm.transform.is_finite())
			if ads > 0.999:
				var center := camera.to_local(rifle._body.to_global(Vector3(0,0,0.012)))
				assert(absf(center.x) < 0.007 and absf(center.y) < 0.006)
		var center := camera.unproject_position(rifle._body.to_global(Vector3(0,0,0.012)))
		assert(center.distance_to(root.get_visible_rect().size * 0.5) < 0.15)
		assert(rifle._mag.position.is_equal_approx(rifle.MAG_SEAT))
		assert(shot_count==30)
		for node in rifle._brass + rifle._ejecta:
			assert(not node.visible)
		rifle.free()
	print("Rifle verified over %d frames and %d shots" % [frames,rounds])
	quit()

