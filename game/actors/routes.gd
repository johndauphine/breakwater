extends RefCounted
## Shared waypoint graph, built incrementally. A swept capsule tests the whole
## corridor, so low cover, door jambs and shoulders all count.

const NEIGHBORS := 12
const LIFT := Vector3(0, .89, 0)
var points: PackedVector3Array
var edges: Array = []
var probe := PhysicsShapeQueryParameters3D.new()
var built := 0
var frame := -1

func _init(nodes: PackedVector3Array) -> void:
	points = nodes
	var shape := CapsuleShape3D.new()
	shape.height = 1.62
	shape.radius = .282
	probe.shape = shape
	probe.collision_mask = 1
	for i in points.size():
		edges.append(PackedInt32Array())

func clear(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	a.y = 0
	b.y = 0
	probe.transform = Transform3D(Basis.IDENTITY, a+LIFT)
	probe.motion = b-a
	if probe.motion.length_squared() < .002:
		return true
	var ray := PhysicsRayQueryParameters3D.create(a+LIFT,b+LIFT,1)
	ray.hit_from_inside = true
	if not space.intersect_ray(ray).is_empty():
		return false
	var fraction := space.cast_motion(probe)
	return fraction.size() >= 1 and fraction[0] > .996

func _nearby(pos: Vector3, limit: int) -> Array[int]:
	var result: Array[int] = []
	var distances := PackedFloat32Array()
	for i in points.size():
		var d := pos.distance_squared_to(points[i])
		var index := distances.bsearch(d)
		if index >= limit:
			continue
		distances.insert(index,d)
		result.insert(index,i)
		if result.size() > limit:
			result.pop_back()
			distances.resize(limit)
	return result

func step(space: PhysicsDirectSpaceState3D) -> void:
	if built >= points.size() or frame == Engine.get_physics_frames():
		return
	frame = Engine.get_physics_frames()
	for i in range(built,mini(built+2,points.size())):
		var here := points[i]
		for j in _nearby(here, NEIGHBORS+1):
			if j == i or j in edges[i]:
				continue
			if clear(space,here,points[j]):
				edges[i].append(j)
				edges[j].append(i)
		built += 1

func route(space: PhysicsDirectSpaceState3D, start: Vector3, goal: Vector3) -> PackedVector3Array:
	# Multi-source Dijkstra permits alternative approaches when an actor
	# starts behind cover between graph vertices. The exit can be any
	# reachable waypoint with a clear corridor to the player's last position.
	var path := PackedVector3Array()
	if clear(space,start,goal):
		path.append(goal)
		return path
	var costs := PackedFloat32Array()
	var prev := PackedInt32Array()
	var count := points.size()
	costs.resize(count)
	costs.fill(INF)
	prev.resize(count)
	prev.fill(-1)
	var open: Array[int] = []
	var exits: Dictionary = {}
	for i in _nearby(start,9):
		if clear(space,start,points[i]):
			costs[i] = start.distance_to(points[i])
			open.append(i)
	for i in _nearby(goal,9):
		if clear(space,points[i],goal):
			exits[i] = true
	var best := -1
	var rank := INF
	while not open.is_empty():
		var idx := 0
		for i in range(1,open.size()):
			if costs[open[i]] < costs[open[idx]]:
				idx = i
		var node: int = open.pop_at(idx)
		var distance := points[node].distance_to(goal)
		var score := distance + .18*costs[node]
		if exits.has(node):
			score = distance + costs[node] - 1000.0
		if score < rank:
			best = node
			rank = score
		for j in edges[node]:
			var next := costs[node] + points[node].distance_to(points[j])
			if next < costs[j]-.001:
				costs[j] = next
				prev[j] = node
				if not open.has(j):
					open.append(j)
	if best >= 0 and exits.has(best):
		path.append(goal)
	while best >= 0:
		path.insert(0,points[best])
		best = prev[best]
	return path


