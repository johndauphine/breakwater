extends Node3D
## VX-4 viewmodel. Mesh space is in metres; a uniform close-range layer keeps
## the weapon inside the bounds of the player's collision capsule.
const CLOSE := 0.385
const HIP := Vector3(0.136, -0.102, -0.318)
const SIGHT := Vector3(0, 0, -0.224)
const LEADING_GRIP := Vector3(0.0,-0.071,-0.222)
const LEADING_WRIST := Vector3(-0.054,-0.027,0.061)
const VERTICAL_WRIST := Vector3(-0.036,-0.011,0.061)
const SUPPORT_HAND = preload("res://weapon/support.res")
const MAG_HAND = preload("res://weapon/glove.res")
const MAG_SEAT := Vector3(0, -0.135, -0.067)
const MAG_GRIP := Vector3(0, -0.049, 0)
const BORE := Vector3(0, -0.068, -0.423)
const BOLT_CLOSED := Vector3(0.026, -0.067, -0.024)
const SURFACE = preload("res://weapon/alloy.gdshader")
const GLASS = preload("res://weapon/glass.gdshader")
const DISCHARGE = preload("res://weapon/discharge.gdshader")
const STOCK = preload("res://weapon/workshop.res")
const STAMPS = preload("res://weapon/stamps.res")
const SHELL = preload("res://weapon/casing.res")

var _steel := ShaderMaterial.new()
var _lens := ShaderMaterial.new()
var _body := Node3D.new()
var _mag : MeshInstance3D
var _bolt : MeshInstance3D
var _left : MeshInstance3D
var _right : MeshInstance3D
var _left_arm : MeshInstance3D
var _right_arm : MeshInstance3D
var _running := 0.0
var _cycle := 0.0
var _elapsed := 0.0
var _kick := 0.0
var _kick_rate := 0.0
var _drift := Vector2.ZERO
var _lateral := 0.0
var _lift := 0.0
var _land_velocity := 0.0
var _landing := 0.0
var _in_air := false
var _since_shot := 30.0
var _rnd := RandomNumberGenerator.new()
var _flash := Node3D.new()
var _spark := OmniLight3D.new()
var _brass : Array[MeshInstance3D] = []
var _shell_velocity : Array[Vector3] = []
var _shell_spin : Array[Vector3] = []
var _shell_life : Array[float] = []
var _next_case := 0
var _ejecta : Array[MeshInstance3D] = []
var _puff_age : Array[float] = []
var _next_puff := 0
var _new_fire := false

func _piece(parent: Node3D, source: Mesh, caption: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = caption
	part.mesh = source
	part.material_override = _steel
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.ignore_occlusion_culling = true
	part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(part)
	return part

func _ready() -> void:
	_rnd.randomize()
	_steel.shader = SURFACE
	_steel.set_shader_parameter("workshop", STOCK)
	_steel.set_shader_parameter("stamps", STAMPS)
	_body.name = "VX4"
	add_child(_body)
	_body.scale = Vector3.ONE * CLOSE
	_piece(_body, preload("res://weapon/vx4.res"), "Receiver")
	_bolt = _piece(_body, preload("res://weapon/bolt.res"), "Carrier")
	_mag = _piece(_body, preload("res://weapon/mag.res"), "Magazine")
	_left = _piece(_body, SUPPORT_HAND, "Support")
	_right = _piece(_body, preload("res://weapon/trigger.res"), "Trigger")
	_right.scale.x = -1
	_right.position = Vector3(0, -0.149, 0.053)
	_right.rotation.x = -0.32
	_left_arm = _piece(_body, preload("res://weapon/sleeve.res"), "LeadArm")
	_right_arm = _piece(_body, preload("res://weapon/off_sleeve.res"), "Arm")
	var pane := QuadMesh.new()
	pane.size = Vector2(0.046,0.0377)
	_lens.shader = GLASS
	_lens.set_shader_parameter("grain", STOCK)
	_lens.render_priority = 5
	var window := _piece(_body, pane, "Reflex")
	window.position.z = 0.012
	window.material_override = _lens
	_setup_effects()
	pose(0.0,0.0,0.0,0.0,true,-1.0,Vector2.ZERO)

func _setup_effects() -> void:
	_body.add_child(_flash)
	_flash.position = BORE
	_flash.visible = false
	_flash.add_child(_spark)
	_spark.omni_range = 1.56
	_spark.light_color = Color(1.0,0.55,0.21)
	_spark.light_energy = 1.06
	_spark.shadow_enabled = false
	var plume := QuadMesh.new()
	plume.size = Vector2(0.46,0.46)
	for i in range(5):
		var material := ShaderMaterial.new()
		material.shader = DISCHARGE
		material.set_shader_parameter("vapor",STOCK)
		var smoke := _piece(self,plume,"Discharge" + str(i))
		smoke.material_override = material
		smoke.top_level = true
		smoke.visible = false
		smoke.extra_cull_margin = 0.34
		_ejecta.append(smoke)
		_puff_age.append(1.0)
	for i in range(10):
		var case := _piece(self, SHELL, "Spent" + str(i))
		case.top_level = true
		case.visible = false
		_brass.append(case)
		_shell_velocity.append(Vector3.ZERO)
		_shell_spin.append(Vector3.ZERO)
		_shell_life.append(0)

func muzzle_position() -> Vector3:
	return _body.to_global(BORE)

func fire() -> void:
	if not is_node_ready():
		return
	_since_shot = 0.0
	_new_fire = true
	_kick_rate += 88.0
	_lateral = _rnd.randf_range(-1.0, 1.0)
	_flash.visible = true
	_flash.rotation.z = _rnd.randf() * TAU
	var plume := _ejecta[_next_puff]
	_puff_age[_next_puff] = 0.0
	plume.visible = true
	plume.global_transform = _flash.global_transform
	plume.material_override.set_shader_parameter("phase",0.0)
	plume.material_override.set_shader_parameter("seed",_rnd.randf())
	plume.material_override.set_shader_parameter("power",_rnd.randf_range(0.85,1.48))
	_next_puff = (_next_puff + 1) % _ejecta.size()
	var basis_world := _body.global_transform.basis.orthonormalized()
	var case := _brass[_next_case]
	case.visible = true
	case.global_transform = Transform3D(basis_world * Basis(Vector3.UP,0.18),_body.to_global(BOLT_CLOSED))
	case.scale = Vector3.ONE * CLOSE
	_shell_velocity[_next_case] = basis_world * Vector3(_rnd.randf_range(1.14,1.72),_rnd.randf_range(0.88,1.45),_rnd.randf_range(0.08,0.37))
	_shell_spin[_next_case] = Vector3(_rnd.randf_range(-24,16),_rnd.randf_range(24,49),_rnd.randf_range(-6,6))
	_shell_life[_next_case] = 0.54
	_next_case = (_next_case + 1) % _brass.size()

func _effects(dt: float) -> void:
	if not _new_fire:
		_since_shot += dt
	_flash.visible = _since_shot < 0.032
	for i in range(_ejecta.size()):
		if _puff_age[i] >= 1.0:
			continue
		var plume := _ejecta[i]
		if not _new_fire or _puff_age[i] > 0.0:
			_puff_age[i] += dt * 3.8
		if _puff_age[i] < 0.124:
			plume.global_transform = _flash.global_transform
		plume.material_override.set_shader_parameter("phase",_puff_age[i])
		plume.visible = _puff_age[i] < 1.0
	_new_fire = false
	_bolt.position = BOLT_CLOSED + Vector3.BACK * 0.058 * sin(PI * clampf(_since_shot / 0.067, 0, 1))
	for i in range(_brass.size()):
		if _shell_life[i] <= 0.0:
			continue
		_shell_life[i] -= dt
		_shell_velocity[i].y -= dt * 9.81
		_brass[i].global_position += dt * _shell_velocity[i]
		_brass[i].rotation += dt * _shell_spin[i]
		_brass[i].visible = _shell_life[i] > 0

func _grip_arm(arm: Node3D, grip: Node3D, elbow: Vector3, roll: float) -> void:
	var wrist := grip.transform * (LEADING_WRIST if grip.mesh == SUPPORT_HAND else VERTICAL_WRIST)
	var tail := _body.transform.affine_inverse() * (elbow * CLOSE)
	var az := (tail - wrist).normalized()
	var ax := Vector3.UP.cross(az).normalized()
	if ax.length_squared() < 0.5:
		ax = Vector3.RIGHT
	var ay := az.cross(ax)
	arm.transform = Transform3D(Basis(ax,ay,az) * Basis(Vector3.BACK,roll), wrist)

func _handle_mag(t: float, ads: float) -> void:
	# Move from the front grip to the magazine, then up to the bolt catch.
	var reach := smoothstep(0.006,0.148,t) * (1.0 - smoothstep(0.858,0.976,t))
	var tug := smoothstep(0.12,0.155,t) - smoothstep(0.155,0.193,t)
	var remove := smoothstep(0.152,0.365,t)
	var replace := smoothstep(0.431,0.62,t)
	var seat := smoothstep(0.605,0.64,t) - smoothstep(0.64,0.687,t)
	var release := smoothstep(0.676,0.808,t) * reach
	var tap := smoothstep(0.807,0.847,t) - smoothstep(0.847,0.884,t)
	var travel := remove - replace
	var arc := sin(reach * PI)
	var swap := smoothstep(0.367,0.431,t)
	_mag.position = MAG_SEAT + Vector3(-0.087*travel,-0.305*travel - tug*0.008+seat*0.006,(0.024-0.101*swap)*travel)
	_mag.rotation = Vector3(travel*(0.27-0.57*swap),travel*.28,travel*(0.14-0.61*swap))
	# Pivot around the wrist so changing finger curl never breaks the cuff.
	var wrapped := reach < 0.47
	var curl := SUPPORT_HAND if wrapped else MAG_HAND
	if _left.mesh != curl:
		_left.mesh = curl
	var angle := _mag.rotation * reach + Vector3(0.08*reach,0.31*arc - 0.24*reach,0.22*arc - 0.22*release)
	var width := Vector3(1.0+0.14*reach,1,1+0.19*reach)
	var target := _mag.transform * MAG_GRIP + Vector3(-0.022+0.015*tap,0.047,0.057)*release
	target += Basis.from_euler(angle) * (width * VERTICAL_WRIST)
	# Roll the support grip below the line of sight while shouldering.
	var hold := lerpf(-0.185,0.77,smoothstep(0.19,0.99,ads)) * (1.0-reach)
	var wrist := (LEADING_GRIP + Basis(Vector3.BACK, hold)*LEADING_WRIST).lerp(target,reach) + Vector3(-0.083*arc,-0.095*arc,0)
	_left.rotation = angle + Vector3(0.61*arc,0.11*arc,-0.21*arc) * (1.0 if wrapped else 0.0)
	_left.rotation.z += hold
	_left.scale = width
	_left.position = wrist - _left.basis * (LEADING_WRIST if wrapped else VERTICAL_WRIST)
	_bolt.position.z += 0.051 * (smoothstep(0.103,0.138,t) - smoothstep(0.842,0.867,t))

func pose(delta: float, ads: float, speed: float, sprint: float, grounded: bool, reload_progress: float, look: Vector2) -> void:
	var dt := minf(delta,0.055)
	_elapsed += dt
	_running = lerpf(_running,speed,1.0-exp(-15*dt))
	_cycle += dt * (8.8+4.9*sprint) * _running
	_drift = _drift.lerp(look.limit_length(84.0) * 0.00027,1.0-exp(-19*dt))
	_lift = lerpf(_lift,0 if grounded else 1,1.0-exp(-11*dt))
	if _in_air and grounded:
		_land_velocity = 35
	_in_air = not grounded
	# Critical damping with substeps keeps the impulses stable at low refresh rates.
	var slices := maxi(1,ceili(dt * 240))
	var step := dt / slices
	for i in range(slices):
		_kick_rate -= (_kick_rate * 56.0 + _kick * 1260.0) * step
		_kick += _kick_rate * step
		_land_velocity -= (_land_velocity * 29.0 + _landing * 390.0) * step
		_landing += _land_velocity * step
	_kick = clampf(_kick,0,1.3)
	var relax := 1.0 - ads
	var motion := (0.6+0.42*sprint) * _running * relax
	var sway := sin(_cycle) * motion
	var bob := cos(_cycle*2) * motion
	var breath := sin(_elapsed*1.7) * relax
	var cycle := maxf(reload_progress,0)
	var reload_amount := smoothstep(0.0,0.154,cycle)*(1.0-smoothstep(0.79,1.0,cycle))
	var pull := smoothstep(0.135,0.199,cycle)-smoothstep(0.199,0.34,cycle)
	var slam := smoothstep(0.584,0.634,cycle)-smoothstep(0.634,0.735,cycle)
	var snap := smoothstep(0.839,0.861,cycle)-smoothstep(0.861,0.919,cycle)
	var air_gain := lerpf(1.0,0.29,ads)
	var p := HIP.lerp(SIGHT,ads)
	p += Vector3(sway*0.009+breath*0.0013, bob*0.005+breath*0.0017-(_lift*0.012+_landing*0.017)*air_gain,0)
	p += Vector3(_drift.x*0.34,-_drift.y*0.42,0)*relax
	p += Vector3(-0.037,-0.038,-0.063)*sprint
	p += Vector3(-0.022,0.064,-0.083)*reload_amount
	p.y += (slam-pull)*0.017
	p += Vector3(_lateral*0.002*relax,0.0027*relax,0.025)*_kick
	var r := Vector3(0.136,0.153,-0.045)*relax
	r += Vector3(bob*0.012+(_lift*0.067-_landing*0.059)*air_gain,sway*0.019,sway*0.045)
	r += Vector3(_drift.y,_drift.x,-_drift.x*0.71)*relax
	r += Vector3(-0.281,0.49,-0.48)*sprint
	r += Vector3(0.16,0.42,0.62)*reload_amount
	r += Vector3(0.084,-0.036,0.04)*(slam-pull)
	r += Vector3(-0.036,0.008,-0.056)*snap
	r += Vector3(lerpf(0.035,0.008,ads),_lateral*0.005,_lateral*0.016)*_kick
	_body.position = p*CLOSE
	_body.rotation = r
	_effects(dt)
	_handle_mag(cycle,ads)
	var elbow := Vector3(-0.247 + sway*0.018,-0.341 + bob*0.016 - _kick*0.008,-0.099)
	var twist := -0.10 + 0.072*sway - 0.072*_kick + 0.093*sprint - 0.2*reload_amount
	_grip_arm(_left_arm,_left,elbow,twist)
	_grip_arm(_right_arm,_right,Vector3(0.236,-0.382,-0.055),-0.12)
	_lens.set_shader_parameter("focus",ads)
	_lens.set_shader_parameter("aspect",get_viewport().get_visible_rect().size.aspect())

