extends Node3D
## Procedural skinned operator. The mesh faces +Z inside this node.
## All IK targets, including both grips and the sights, share a common pose.

const Body = preload("res://actors/rig.scn")
const Rifle = preload("res://actors/carbine.scn")
const Fabric = preload("res://actors/fabric.gdshader")
const Burst = preload("res://actors/flash.gdshader")
static var materials: Array[ShaderMaterial] = []
const PELVIS := 0
const SPINE := 1
const HEAD := 2
const RIGHT_ARM := 3
const LEFT_ARM := 6
const RIGHT_LEG := 9
const LEFT_LEG := 12
const BARREL := Vector3(0, 0, 0.804)

var skeleton: Skeleton3D
var gun: Node3D
var rest: Array[Vector3] = []
var bones: Array[Transform3D] = []
var parents: Array[int] = []
var phase := 0.0
var clock := 0.0
var kick := 0.0
var flinch := 0.0
var impact := Vector3.ZERO
var stride := Vector3.ZERO
var aim := 0.0
var lean := 0.0
var crouch := 0.0
var crouch_target := 0.0
var ready_aim := .54
var stance_width := .227
var lead := .186
var shoulder := 0.0
var flash: MeshInstance3D
var flare: OmniLight3D
var flash_time := 0.0
var rng := RandomNumberGenerator.new()
var contact := MeshInstance3D.new()
var contact_mat := ShaderMaterial.new()

func _ready() -> void:
	var skin: Node3D = Body.instantiate()
	add_child(skin)
	skeleton = skin.get_node("Skeleton3D")
	for i in skeleton.get_bone_count():
		rest.append(skeleton.get_bone_global_rest(i).origin)
		bones.append(skeleton.get_bone_global_rest(i))
		parents.append(skeleton.get_bone_parent(i))
	gun = Rifle.instantiate()
	add_child(gun)
	_apply_materials()
	phase = rng.randf_range(0, TAU)
	clock = rng.randf_range(0, TAU)
	lean = rng.randf_range(-0.035, 0.035)
	_create_flash()
	# A single soft contact patch follows the joints on the flat pier.
	# It stays with the actor when the rigid bodies take over.
	contact_mat.shader = preload("res://actors/contact.gdshader")
	contact.mesh = PlaneMesh.new()
	contact.mesh.size = Vector2(3.2,3.2)
	contact.material_override = contact_mat
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	animate(0.0, Vector3.ZERO, 0.0, 0.0)

# Give each member of the section a different planted stance, including
# a low support shooter. Only joint angles change, never the mesh scale.
func ready_pose(slot: int) -> void:
	var k := slot % 5
	ready_aim = [.94, .68, .44, 1.0, .27][k]
	aim = ready_aim
	lean = [.129, -.107, -.075, .044, .092][k]
	stance_width = [.261,.202,.206,.194,.241][k]
	lead = [.238,.15,.182,.206,.192][k]
	crouch_target = [.285, 1.14, .198, .47, .081][k]
	crouch = crouch_target
	shoulder = [.08, -.022, -.08, .027, .04][k]
	animate(0.0,Vector3.ZERO,ready_aim,0.0)

func watch(delta: float) -> void:
	animate(delta,Vector3.ZERO,ready_aim + .061*sin(clock*1.4),0.0)

func _apply_materials() -> void:
	var mesh: MeshInstance3D = skeleton.get_node("Operative")
	if materials.is_empty():
		var source: StandardMaterial3D = mesh.mesh.surface_get_material(0)
		for i in 3:
			var mat := ShaderMaterial.new()
			mat.shader = Fabric
			mat.set_shader_parameter("part",i)
			mat.set_shader_parameter("albedo_map",source.albedo_texture)
			mat.set_shader_parameter("normal_map",source.normal_texture)
			mat.set_shader_parameter("packed_map",source.roughness_texture)
			materials.append(mat)
	mesh.set_surface_override_material(0,materials[0])
	mesh.set_surface_override_material(1,materials[1])
	gun.get_node("Kestrel").material_override = materials[2]

func _create_flash() -> void:
	flash = MeshInstance3D.new()
	gun.add_child(flash)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.68,.68)
	var mat := ShaderMaterial.new()
	mat.shader = Burst
	mesh.material = mat
	flash.mesh = mesh
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.position = BARREL + Vector3(0, 0, .079)
	flare = OmniLight3D.new()
	flash.add_child(flare)
	flare.light_color = Color(1.0, .61, .23)
	flare.omni_range = 2.1
	flare.light_energy = 4.5
	flash.visible = false

func fire() -> void:
	kick = 1.0
	flash_time = .048
	flash.scale = Vector3.ONE * rng.randf_range(.72, 1.09)
	flash.visible = true

func muzzle() -> Vector3:
	return gun.to_global(BARREL)

func head_center() -> Vector3:
	return to_global(bones[HEAD] * Vector3(0, .136, .028))

func react(direction: Vector3) -> void:
	impact = global_basis.inverse() * direction
	flinch = 1.0

func _commit_bones() -> void:
	var core := to_global(bones[PELVIS].origin.lerp(bones[SPINE].origin,.53))
	contact.global_position = Vector3(core.x,.004,core.z)
	contact_mat.set_shader_parameter(&"torso",core)
	contact_mat.set_shader_parameter(&"left_boot",to_global(bones[LEFT_LEG+2]*Vector3(.0,-.019,.046)))
	contact_mat.set_shader_parameter(&"right_boot",to_global(bones[RIGHT_LEG+2]*Vector3(.0,-.019,.046)))
	for i in bones.size():
		var pose := bones[i]
		if parents[i] >= 0:
			pose = bones[parents[i]].inverse() * pose
		skeleton.set_bone_pose(i, pose)

func _swing(i: int, a: Vector3, b: Vector3) -> Transform3D:
	var original := (rest[i + 1] - rest[i]).normalized()
	var real := (b - a).normalized()
	return Transform3D(Basis(Quaternion(original, real)), a)

func _chain(i: int, anchor: Vector3, target: Vector3, pole: Vector3, end: Basis) -> void:
	var a := rest[i].distance_to(rest[i+1])
	var b := rest[i+1].distance_to(rest[i+2])
	var forward := (target - anchor).normalized()
	var distance := clampf(target.distance_to(anchor), absf(a-b)+.001, a+b-.001)
	var along := (a*a + distance*distance - b*b) / (2.0 * distance)
	var across := sqrt(maxf(0.0, a*a - along*along))
	var middle := anchor + forward * along + pole.slide(forward).normalized() * across
	var tip := anchor + forward * distance
	bones[i] = _swing(i, anchor, middle)
	bones[i+1] = _swing(i+1, middle, tip)
	bones[i+2] = Transform3D(end, tip)

func animate(delta: float, local_velocity: Vector3, raised: float, pitch: float) -> void:
	clock += delta
	kick = move_toward(kick, 0.0, delta * 8.0)
	flinch = move_toward(flinch, 0.0, delta * 4.15)
	flash_time -= delta
	flash.visible = flash_time > 0.0
	aim = move_toward(aim, raised, delta * 3.4)
	stride = stride.lerp(local_velocity, 1.0-exp(-delta * 17.0))
	var speed := stride.length()
	var move := clampf(speed / 1.45, 0.0, 1.0)
	var dash := smoothstep(2.3,3.8,speed)
	var side_speed := clampf(stride.x / 1.88,-1.,1.)
	var lateral := absf(side_speed)
	var step_length := lerpf(.45, .74, clampf((speed - 1.0) * .5, 0.0, 1.0))
	# Use short, staggered steps for a sidestep, keeping the boots apart.
	step_length = lerpf(step_length, .438, lateral * lateral)
	phase = fposmod(phase + delta * speed / (2.0 * step_length), 1.0)
	var beat := phase * TAU
	var pressure := sin(flinch * PI) * .7 + .3 * flinch
	var brace := smoothstep(.0,1.0,aim)
	crouch = move_toward(crouch,crouch_target*(1.-.78*move),delta*1.63)
	var shift := sin(clock*1.78+lean*4.)*(1.-move)
	var glance := tanh(2.7*sin(clock*1.31 + lean*11.))*(1.-brace)*(1.-move)
	# Transfer weight over the supporting boot, sinking just after heel strike.
	var support := -sin(beat)*move
	var tuck := .04*brace + .274*crouch + .021*move + .046*lateral + .073*dash
	var bob := (-.031 * cos(2.0*beat-.59) - .017) * move + sin(clock * 2.8) * .008
	var pelvis := Transform3D(
		Basis.from_euler(Vector3(.032, -.19 + .168*cos(beat)*move + .38*side_speed, -.049*support)),
		Vector3(.052*support + .039*shift - .18*lean, .88 + bob - tuck - .032*pressure, -.055-.048*crouch))
	bones[PELVIS] = pelvis
	var roll := lean*(1.-.64*move) - .156*side_speed - .041*sin(beat)*move - .122*impact.x*pressure + .028*shift
	var back := Transform3D(
		Basis.from_euler(Vector3(.106 + .112*aim + .081*move + .162*impact.z*pressure + .062*crouch - .027*kick + .20*dash,
			-.423 - .121*aim - .085*cos(beat)*move + .17*pressure + shoulder + .14*side_speed + .081*glance,
			roll)),
		pelvis * (rest[SPINE]-rest[PELVIS]))
	bones[SPINE] = back
	bones[HEAD] = Transform3D(
		Basis.from_euler(Vector3(.04+pitch*.78-.1*pressure, .021+.39*glance, .12 * aim + .065 * pressure + .53*roll)),
		back * (rest[HEAD]-rest[SPINE]) + Vector3(-.033*aim, -.032*aim, .015*aim))
	var right := back * (rest[RIGHT_ARM]-rest[SPINE])
	var left := back * (rest[LEFT_ARM]-rest[SPINE])
	gun.transform = Transform3D(Basis.from_euler(Vector3(
		pitch + .47*(1.0-aim) - .077*kick + .024*move*cos(beat*2.0) + .21*pressure,
		-.046 + .023*sin(beat)*move - .061*pressure + .054*shift*(1.-aim),
		.021 + roll*.72 - .10*(1.0-aim) + .051*pressure)),
		right + Vector3(.069 - .067*roll, .028+.056*aim + kick*.009, .119-.032*kick))
	_chain(RIGHT_ARM, right, gun.transform * Vector3(-.022, -.043, .157),
		Vector3(-.67-.34*brace-.91*shoulder,-1.0,-.44), gun.basis * Basis.from_euler(Vector3(-.68, .1, .06)))
	_chain(LEFT_ARM, left, gun.transform * Vector3(.049, -.046, .412),
		Vector3(.57,-1.0,-.12), gun.basis * Basis.from_euler(Vector3(-1.18,-.44,-.27)))
	for i in [RIGHT_LEG, LEFT_LEG]:
		var side := -1.0 if i == RIGHT_LEG else 1.0
		var p := fposmod(phase + (.5 if side > 0.0 else 0.0), 1.0)
		# Plant for half a cycle, then lift and bring the boot through.
		var q := maxf(0.0, p*2.0 - 1.0)
		var walk := .5 - p * 2.0 if p < .5 else -.5 + smoothstep(0.0, 1.0, q)
		var lift := sin(q*PI)*move
		var trailing := crouch*crouch if side < 0.0 else 0.0
		var foot := Vector3(side*lerpf(stance_width,.137+.108*lateral,move), .133 + lift*(.128+.153*dash) + trailing*.063,
			-.054 + side*lerpf(lead,.012+.099*lateral,move) + .081*crouch*side - .143*trailing)
		foot += stride.normalized() * walk * step_length * move
		var foot_basis := Basis.from_euler(Vector3(lift*(.52-q*.62)+.792*trailing,side*.19+.29*side_speed,0))
		var flare_knee := .54 + (.27 if side < 0.0 else .0) - move*.26
		_chain(i, pelvis * (rest[i]-rest[PELVIS]), foot, Vector3(side*flare_knee,.05,1), foot_basis)
	_commit_bones()

# After a lethal hit the same pose is handed to constrained physics bodies.
# Bone offsets are captured in each body's local frame to avoid a snap to rest.
var _parts: Array[RigidBody3D] = []
var _anchors: Array[Transform3D] = []
var _down_time := 0.0

func _mass(shape: Shape3D, pose: Transform3D, kg: float, motion: Vector3) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.mass = kg
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.linear_damp = .42
	rb.angular_damp = 2.7
	rb.linear_velocity = motion
	rb.top_level = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	rb.add_child(collider)
	rb.transform = global_transform * pose
	add_child(rb)
	return rb

func _bind(part: RigidBody3D, i: int) -> void:
	_parts[i] = part
	_anchors[i] = part.global_transform.inverse() * global_transform * bones[i]

func _joint(parent: RigidBody3D, child: RigidBody3D, pivot: Vector3, axis: Vector3, cone: float) -> void:
	var joint := ConeTwistJoint3D.new()
	joint.swing_span = cone
	joint.twist_span = .72
	joint.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, axis.normalized())), pivot)
	add_child(joint)
	joint.node_a = joint.get_path_to(parent)
	joint.node_b = joint.get_path_to(child)

func collapse(hit: Vector3, direction: Vector3, motion: Vector3) -> void:
	flash.visible = false
	_parts.resize(bones.size())
	_anchors.resize(bones.size())
	var torso := BoxShape3D.new()
	torso.size = Vector3(.38, .676, .387)
	var core := _mass(torso, Transform3D(bones[SPINE].basis, bones[SPINE]*Vector3(0,.139,.01)), 33., motion)
	_bind(core, PELVIS)
	_bind(core, SPINE)
	var helmet := SphereShape3D.new()
	helmet.radius = .163
	var neck := bones[HEAD]
	var skull := _mass(helmet, Transform3D(neck.basis, neck*Vector3(0,.137,.014)), 5.4, motion)
	_bind(skull, HEAD)
	_joint(core, skull, neck.origin, neck.basis.y, .49)
	for i in [RIGHT_ARM, LEFT_ARM, RIGHT_LEG, LEFT_LEG]:
		var arm: bool = i < RIGHT_LEG
		var linked := core
		for j in range(i,i+2):
			var a := bones[j].origin
			var b := bones[j+1].origin
			if j == i+1:
				b += (b-a).normalized() * (.102 if arm else .073)
			var capsule := CapsuleShape3D.new()
			capsule.radius = .071 if arm else .099
			capsule.height = a.distance_to(b)+.048
			var part := _mass(capsule, Transform3D(Basis(Quaternion(Vector3.UP, (b-a).normalized())), a.lerp(b, .5)), 2.65 if arm else 6.31, motion)
			_bind(part, j)
			_joint(linked, part, a, b-a, 1.48 if arm else 1.04)
			linked = part
		_bind(linked, i+2)
	var impulse := direction * 32.0 + Vector3.UP * 7.
	core.linear_velocity += impulse / core.mass
	core.angular_velocity = (hit - core.global_position).cross(impulse).limit_length(5.46)
	skull.linear_velocity += direction * 1.45
	var drop_shape := BoxShape3D.new()
	drop_shape.size = Vector3(.086, .149, .731)
	var drop := _mass(drop_shape, gun.transform.translated_local(Vector3(0,-.026,.367)), 3.8, motion)
	drop.angular_velocity = Vector3(2.1, -3.4, 5.6)
	drop.linear_velocity += global_basis * Vector3(rng.randf_range(-1.2,1.2),.28,1.1)
	gun.reparent(drop)

func settle(delta: float) -> bool:
	_down_time += delta
	var inverse := global_transform.inverse()
	for i in bones.size():
		bones[i] = inverse * _parts[i].global_transform * _anchors[i]
	_commit_bones()
	if _down_time < 3.8:
		return false
	# Keep the rendered pose and remove spent physics objects.
	gun.reparent(self)
	for node in get_children():
		if node is RigidBody3D or node is Joint3D:
			node.queue_free()
	_parts.clear()
	_anchors.clear()
	return true



