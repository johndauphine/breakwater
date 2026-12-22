extends CharacterBody3D
## Roving infantry with a shared walk graph, intermittent perception,
## short suppressive bursts and an independent skinned pose.

signal fired(origin: Vector3, end: Vector3, damage: float)
signal died()

const Operator = preload("res://actors/operator.gd")
const Routes = preload("res://actors/routes.gd")
const WORLD := 1
const SOLDIER := 2
const PLAYER := 4
const RANGE := 29.0
const TRACK := 35.0

var dead := false
var health := 100.0
var _body: Operator
var _target: CharacterBody3D
var _nav: Routes
var _head: CollisionShape3D
var _chest: CollisionShape3D
var _rng := RandomNumberGenerator.new()
var _skill := .45
var _hold_range := 14.0
var _next_sense := 0.0
var _next_plan := 0.0
var _next_burst := 0.0
var _next_step := 0.0
var _step_velocity := Vector3.ZERO
var _burst := 0
var _sight := false
var _contact := 0.0
var _memory := 0.0
var _flinch := 0.0
var _side := 1.0
var _target_pos := Vector3.ZERO
var _path := PackedVector3Array()
var _stuck := 0.0
var _steady := false
var _aim_pitch := 0.0
var _last_position := Vector3.ZERO
var _initialized := false
var _crossing := Vector3.ZERO
var _cross_time := 0.
var _braced := false

func _ready() -> void:
	collision_layer = SOLDIER
	collision_mask = WORLD
	floor_snap_length = .28
	_chest = CollisionShape3D.new()
	var chest_shape := CapsuleShape3D.new()
	chest_shape.radius = .285
	chest_shape.height = 1.514
	_chest.shape = chest_shape
	_chest.position.y = .757
	add_child(_chest)
	_head = CollisionShape3D.new()
	var helmet := SphereShape3D.new()
	helmet.radius = .174
	_head.shape = helmet
	_head.position.y = 1.62
	add_child(_head)
	_body = Operator.new()
	_body.rotation.y = PI
	add_child(_body)
	add_to_group(&"breakwater_infantry")

func setup(player: CharacterBody3D, waypoints: PackedVector3Array, difficulty: float) -> void:
	_target = player
	_skill = clampf(difficulty, 0.0, 1.0)
	_hold_range = _rng.randf_range(10.0, 17.0)
	_side = -1.0 if _rng.randf() < .5 else 1.0
	_next_sense = _rng.randf_range(.012,.178)
	_next_plan = _rng.randf_range(.02,.24)
	_target_pos = player.global_position
	_last_position = global_position
	_nav = player.get_meta(&"breakwater_routes",null) as Routes if player.has_meta(&"breakwater_routes") else null
	if _nav == null or _nav.points != waypoints:
		_nav = Routes.new(waypoints)
		player.set_meta(&"breakwater_routes",_nav)
	var toward := _target_pos - global_position
	rotation.y = atan2(-toward.x,-toward.z)
	var slot := 0
	for peer in get_tree().get_nodes_in_group(&"breakwater_infantry"):
		if peer == self:
			break
		if not peer.is_queued_for_deletion():
			slot += 1
	# Cover different approaches before contact. The regular turn controller
	# brings each guard onto the target during the existing reaction interval.
	rotation.y += [.16, -.78, .57, -.26, -1.01][slot % 5]
	_body.ready_pose(slot)
	_fit_hull()
	_initialized = true

func cross_lane(destination: Vector3) -> void:
	_crossing = destination
	_cross_time = .84
	var crossing_dir := destination-global_position
	rotation.y = atan2(-crossing_dir.x,-crossing_dir.z)
	_body.aim = .35
	_body.ready_aim = .35

func _fit_hull() -> void:
	_head.global_position = _body.head_center()
	var height := clampf(_head.position.y-.11,1.05,1.56)
	# Keep the foot plane fixed while a guard lowers his hips. Rebuild the
	# capsule only after a visible stance change, not with each breath.
	if absf(height-_chest.shape.height)>.023:
		_chest.shape.height = height
		_chest.position.y = height*.5

func _process(delta: float) -> void:
	if _initialized and not dead and has_meta(&"standby"):
		_body.watch(delta)
		_fit_hull()

func is_headshot(point: Vector3) -> bool:
	return _head.global_position.distance_squared_to(point) < .193*.193

func take_hit(amount: float, point: Vector3, direction: Vector3) -> void:
	if dead:
		return
	health -= amount
	_cross_time = 0.
	_scatter(point, direction)
	if health <= 0:
		dead = true
		# A direct hit may arrive while the squad is still on standby.
		set_physics_process(true)
		collision_layer = 0
		collision_mask = 0
		_chest.set_deferred("disabled",true)
		_head.set_deferred("disabled",true)
		remove_from_group(&"breakwater_infantry")
		_body.collapse(point,direction.normalized(),velocity.limit_length(3.0))
		died.emit()
		return
	_body.react(direction)
	_flinch = .235
	_burst = 0
	_next_burst = maxf(_next_burst, .365)
	_next_step = 0.0
	_memory = 2.5
	if is_instance_valid(_target):
		_target_pos = _target.global_position

func _scatter(point: Vector3, direction: Vector3) -> void:
	var debris := CPUParticles3D.new()
	debris.emitting = false
	debris.one_shot = true
	debris.amount = 13
	debris.lifetime = .33
	debris.explosiveness = .98
	debris.direction = -direction.normalized()
	debris.spread = 71.0
	debris.initial_velocity_min = .7
	debris.initial_velocity_max = 3.8
	debris.gravity = Vector3(0,-6.4,0)
	debris.angular_velocity_min = -400
	debris.angular_velocity_max = 500
	debris.scale_amount_min = .3
	debris.scale_amount_max = 1.4
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frag := BoxMesh.new()
	frag.size = Vector3(.012,.014,.031)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	frag.material = mat
	debris.color_ramp = Gradient.new()
	debris.color_ramp.colors = PackedColorArray([Color(.52,.263,.06),Color(.115,.06,.032),Color(.055,.051,.044)])
	debris.color_ramp.offsets = PackedFloat32Array([.0,.16,1.0])
	debris.mesh = frag
	debris.top_level = true
	add_child(debris)
	debris.global_position = point
	debris.finished.connect(debris.queue_free)
	debris.emitting = true

func _ray(a: Vector3,b: Vector3,mask: int = WORLD) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a,b,mask,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func _perceive(eyes: Vector3, distance: float) -> void:
	_next_sense = _rng.randf_range(.083,.145)
	var was := _sight
	var origin := _body.head_center()
	_sight = distance < TRACK and _ray(origin,eyes).is_empty()
	if _sight:
		_memory = 2.35
		_target_pos = _target.global_position
		_target_pos.y = 0
		if not was:
			_contact = 0.0
			_steady = false
			_next_burst = maxf(_next_burst, _rng.randf_range(.61,1.08) - .2*_skill)
			_next_step = 0.0
			_next_plan = 0.0
	else:
		_burst = 0
		_contact = 0.0
		if was:
			_next_plan = 0.0
		if _memory <= 0.0 or global_position.distance_squared_to(_target_pos) < 1.7:
			_target_pos = _target.global_position
			_target_pos.y = 0
			_memory = _rng.randf_range(1.4,2.2)

func _approach(space: PhysicsDirectSpaceState3D) -> Vector3:
	_body.crouch_target = .068
	if _next_plan <= 0:
		_path = _nav.route(space, global_position, _target_pos)
		_next_plan = _rng.randf_range(.54,.84)
	while not _path.is_empty():
		var toward := _path[0] - global_position
		toward.y = 0
		if toward.length() > .46:
			return toward.normalized() * (2.75 + _skill*.52)
		_path.remove_at(0)
	if global_position.distance_squared_to(_target_pos) < 2.25:
		return Vector3.ZERO
	if _next_step <= 0:
		_next_step = .65
		_side *= -1.0
		_step_velocity = global_basis.x*_side*1.8 - global_basis.z*.7
	return _step_velocity

func _maneuver(space: PhysicsDirectSpaceState3D, distance: float, forward: Vector3) -> Vector3:
	# A low barrier that blocks the abdomen but clears the sights provides a
	# firing position. Drop between bursts and recheck when the player flanks.
	if _next_step <= 0:
		var belly := global_position + Vector3.UP*.76
		var lip := belly + forward*1.76
		_braced = (distance>5. and not _ray(belly,lip).is_empty()
			and _ray(belly+Vector3.UP*.55,lip+Vector3.UP*.55).is_empty()
			and (_contact<1.6 or _rng.randf()<.69))
		if _braced:
			_next_step = _rng.randf_range(.91,1.47)
			_step_velocity = Vector3.ZERO
	if _braced:
		_body.crouch_target = .31 if _next_burst<.52 or _burst>0 else 1.12
		return Vector3.ZERO
	if _next_step <= 0:
		_next_step = _rng.randf_range(.72, 1.52)
		if _rng.randf() < .64:
			_side *= -1.0
		var right := forward.cross(Vector3.UP)
		var side_speed := _rng.randf_range(.88,1.68)
		if _contact > 1.1 and _rng.randf() < .33 and distance > 4:
			side_speed = 0.0
		var push := clampf((distance-_hold_range)*.45,-1.08,1.68)
		if absf(push)<.89:
			push = 0.0
		if _contact < .72 and distance>9.:
			push = maxf(push,1.27)
		_step_velocity = right * _side * side_speed + forward * push
		if not _nav.clear(space, global_position, global_position+_step_velocity*_next_step):
			_side *= -1.0
			_step_velocity = right * _side * 1.12
			if not _nav.clear(space,global_position,global_position+_step_velocity):
				_step_velocity = Vector3.ZERO
		_body.crouch_target = _rng.randf_range(.35,.91) if _step_velocity.length()<.38 else _rng.randf_range(.04,.28)
	if _burst > 0:
		return _step_velocity*.25
	return _step_velocity

func _separation() -> Vector3:
	var repel := Vector3.ZERO
	for buddy in get_tree().get_nodes_in_group(&"breakwater_infantry"):
		if buddy == self:
			continue
		var offset: Vector3 = global_position - buddy.global_position
		offset.y = 0
		var d := offset.length()
		if d < 1.92:
			repel += offset.normalized() * minf(2.6, (1.92-d)*1.9)
	return repel

func _shoot(eyes: Vector3, distance: float) -> void:
	var origin := _body.muzzle()
	if not _ray(_body.head_center(),origin).is_empty():
		_next_step = 0.0
		_next_burst = .23
		_burst = 0
		return
	if _burst <= 0:
		_burst = _rng.randi_range(2,4)
	var moving := clampf(_target.velocity.length()/6.0,0.0,1.0)
	var accuracy := lerpf(.213,.544,_skill)
	accuracy *= lerpf(1.23,.76,clampf(distance/RANGE,0.0,1.0))
	accuracy *= 1.0 - moving * .52
	# Opening suppression gives the player time to see the tracer and react.
	var intended := _rng.randf() < accuracy and (_steady or _skill > .76)
	_steady = true
	var aim_point := eyes - Vector3.UP * _rng.randf_range(.145,.462)
	if not intended:
		var margin := _rng.randf_range(.48,1.12)
		aim_point += global_basis.x * margin * (-1 if _rng.randf()<.5 else 1)
		aim_point.y += _rng.randf_range(-.42,.59)
	var end := origin + (aim_point-origin).normalized() * 67.0
	var hit := _ray(origin,end,WORLD|SOLDIER|PLAYER)
	var damage := 0.0
	if not hit.is_empty():
		end = hit.position
		if hit.collider == _target:
			damage = _rng.randf_range(11.0,15.0) + _skill*3.0
		elif hit.collider is CharacterBody3D:
			_next_step = 0.0
			_next_burst = .34
			_burst = 0
			return
		elif origin.distance_squared_to(end)<.64:
			_next_step = 0.0
			_next_burst = .27
			_burst = 0
			return
	_body.fire()
	_burst -= 1
	_next_burst = _rng.randf_range(.102,.137) if _burst>0 else _rng.randf_range(1.58,2.27)-_skill*.42
	fired.emit(origin,end,damage)

func _physics_process(delta: float) -> void:
	if dead:
		if _body.settle(delta):
			set_physics_process(false)
		return
	if not _initialized or not is_instance_valid(_target):
		return
	_next_sense -= delta
	_next_burst -= delta
	_next_plan -= delta
	_next_step -= delta
	_memory -= delta
	_flinch = maxf(0.0,_flinch-delta)
	var space := get_world_3d().direct_space_state
	_nav.step(space)
	var eyes: Vector3 = _target.eye_position()
	var toward := _target.global_position-global_position
	toward.y = 0
	var distance := toward.length()
	var forward := toward.normalized()
	if _next_sense <= 0.0:
		_perceive(eyes,distance)
	_contact += delta if _sight else 0.0
	var attack := _sight and distance < RANGE
	var desired: Vector3
	var sprinting := _cross_time>0. and distance>6.
	if sprinting:
		_cross_time -= delta
		var away := _crossing - global_position
		away.y = 0.
		desired = away.limit_length()*3.95
		_body.crouch_target = .25
	elif _sight and distance < _hold_range+3.25:
		desired = _maneuver(space, distance, forward)
	else:
		desired = _approach(space)
	var facing := forward if _sight and not sprinting else desired.normalized()
	if facing.length_squared() > .01:
		rotation.y = rotate_toward(rotation.y,atan2(-facing.x,-facing.z),delta*4.92)
	desired += _separation()
	if distance < 1.35:
		desired -= forward*(1.35-distance)*3.2
	if _flinch>0:
		desired *= .31
	var motion := Vector3(velocity.x,0,velocity.z).move_toward(desired,delta*10.5)
	velocity = motion + Vector3.UP * (-.35 if is_on_floor() else velocity.y-17.*delta)
	move_and_slide()
	var actual := (global_position-_last_position)/maxf(delta,.0001)
	_last_position = global_position
	actual.y = 0
	_stuck = _stuck + delta if desired.length() > 1.0 and actual.length() < .3 else 0.0
	if _stuck > .43:
		_path.clear()
		_next_step = 0.0
		_next_plan = .53
		_stuck = 0.0
	var target_pitch := -atan2(eyes.y-.28-_body.muzzle().y,maxf(distance,.55)) if attack else 0.0
	_aim_pitch = move_toward(_aim_pitch,clampf(target_pitch,-.65,.53),2.4*delta)
	_body.animate(delta, _body.global_basis.inverse()*actual.limit_length(3.8), .23 if sprinting else (1.0 if _sight else .0), _aim_pitch)
	_fit_hull()
	if not sprinting and attack and _contact > .26 and _next_burst<=0.0 and _flinch<=0.0 and -global_basis.z.dot(forward)>.987:
		_shoot(eyes,distance)
