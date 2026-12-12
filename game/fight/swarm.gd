extends Node3D
class_name Swarm
## The schools: hundreds of fish with no nodes of their own. Each lives in
## packed arrays, steers toward its school's moving middle and away from the
## whale, and is drawn as one instance of its species' MultiMesh.

const CAP := 700

var fight: Fight
var species: Array[Dictionary] = []
var _species_index := {}
var _mm: Array[MultiMeshInstance3D] = []
var _mesh_xf: Array[Transform3D] = []
var _buffers: Array[PackedFloat32Array] = []
var pos := PackedVector3Array()
var vel := PackedVector3Array()
var hp := PackedFloat32Array()
var kind := PackedInt32Array()
var school := PackedInt32Array()
var offset := PackedVector3Array()
var phase := PackedFloat32Array()
var schools: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func count() -> int:
	return pos.size()


func _add_species(fish: Dictionary) -> int:
	if _species_index.has(fish["id"]):
		return _species_index[fish["id"]]
	var i := species.size()
	species.append(fish)
	_species_index[fish["id"]] = i
	var m := FishDB.mesh_of(fish["model"])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m["mesh"]
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-400, -400, -400), Vector3(800, 800, 800))
	add_child(node)
	_mm.append(node)
	var xf: Transform3D = m["transform"]
	_mesh_xf.append(xf.scaled(Vector3.ONE / FishDB.model_length(fish["model"])))
	var buf := PackedFloat32Array()
	buf.resize(CAP * 12)
	_buffers.append(buf)
	return i


## A school of count fish of one species, round a point.
func spawn_school(fish: Dictionary, n: int, at: Vector3) -> void:
	var k := _add_species(fish)
	var s := schools.size()
	schools.append({"center": at, "target": at, "species": k, "timer": 0.0,
		"speed": 6.0 + float(fish["size"]) * 1.5, "spread": 3.0 + sqrt(n) * 1.2})
	for i in n:
		if pos.size() >= CAP:
			return
		var o: Vector3 = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1, 1)) * float(schools[s]["spread"])
		pos.append(at + o)
		vel.append(Vector3.ZERO)
		hp.append(4.0 + float(fish["value"]) * 0.4 * (1.0 + 0.6 * Run.sea))
		kind.append(k)
		school.append(s)
		offset.append(o)
		phase.append(_rng.randf() * TAU)


func step(delta: float) -> void:
	var whale: Whale = fight.whale
	var wpos := whale.global_position
	var head := whale.head()
	var tail := whale.tail()
	var floor_y: float = -fight.depth + 2.0
	# The schools' middles wander, and run from the whale.
	for s in schools.size():
		var sc: Dictionary = schools[s]
		sc["timer"] -= delta
		var center: Vector3 = sc["center"]
		var away := center - wpos
		if away.length() < 40.0:
			sc["target"] = center + away.normalized() * 30.0 + Vector3(0, _rng.randf_range(-5, 5), 0)
			sc["timer"] = 1.0
		elif sc["timer"] <= 0.0:
			sc["timer"] = _rng.randf_range(3.0, 6.0)
			var r := Rules.ARENA_RADIUS * 0.8
			sc["target"] = Vector3(_rng.randf_range(-r, r), _rng.randf_range(floor_y + 6.0, -6.0), _rng.randf_range(-r, r))
		var t: Vector3 = sc["target"]
		t.y = clampf(t.y, floor_y + 4.0, -5.0)
		var flat := Vector2(t.x, t.z)
		if flat.length() > Rules.ARENA_RADIUS * 0.9:
			flat = flat.normalized() * Rules.ARENA_RADIUS * 0.9
			t = Vector3(flat.x, t.y, flat.y)
		sc["target"] = t
		sc["center"] = center.move_toward(t, float(sc["speed"]) * 0.8 * delta)
	var eaten: Array[int] = []
	var nibbling := 0
	var r := whale.radius()
	var mouth_r := r + 3.5 + (4.0 if whale.surge_left > 0.0 else 0.0)
	for i in pos.size():
		var sc: Dictionary = schools[school[i]]
		var p := pos[i]
		var want: Vector3 = sc["center"] + offset[i] - p
		var v := want * 1.2
		var to_whale := p - wpos
		var d := to_whale.length()
		if d < 22.0:
			v += to_whale.normalized() * (22.0 - d) * 1.5
		var top := float(sc["speed"]) * 1.5
		if v.length() > top:
			v = v.normalized() * top
		vel[i] = vel[i].lerp(v, clampf(delta * 3.0, 0.0, 1.0))
		p += vel[i] * delta
		p.y = clampf(p.y, floor_y, -1.0)
		pos[i] = p
		# Gulped by the mouth; nibbling the body.
		if p.distance_to(head) < mouth_r:
			eaten.append(i)
		elif d < r * 2.5:
			var closest := Geometry3D.get_closest_point_to_segment(p, tail, head)
			if p.distance_to(closest) < r + 1.0:
				nibbling += 1
	if nibbling > 0:
		fight.hurt_whale(minf(8.0, nibbling * 0.6) * (1.0 + 0.3 * Run.sea) * delta, "nibble", true)
	if not eaten.is_empty():
		eaten.reverse()
		for i in eaten:
			_die(i, true)
	_draw_all()


func _draw_all() -> void:
	var counts: Array[int] = []
	counts.resize(species.size())
	counts.fill(0)
	var t := Time.get_ticks_msec() * 0.001
	for i in pos.size():
		var k := kind[i]
		var n := counts[k]
		counts[k] = n + 1
		var fish: Dictionary = species[k]
		var dir := vel[i]
		if dir.length() < 0.2:
			dir = Vector3(sin(phase[i]), 0, cos(phase[i]))
		dir = dir.normalized()
		var up := Vector3.UP if absf(dir.y) < 0.97 else Vector3.FORWARD
		var b := Basis.looking_at(dir, up)
		b = b * Basis(Vector3.UP, sin(t * 9.0 + phase[i]) * 0.18)
		var xf := Transform3D(b.scaled_local(Vector3.ONE * float(fish["size"])), pos[i]) * _mesh_xf[k]
		var buf := _buffers[k]
		var o := n * 12
		buf[o] = xf.basis.x.x
		buf[o + 1] = xf.basis.y.x
		buf[o + 2] = xf.basis.z.x
		buf[o + 3] = xf.origin.x
		buf[o + 4] = xf.basis.x.y
		buf[o + 5] = xf.basis.y.y
		buf[o + 6] = xf.basis.z.y
		buf[o + 7] = xf.origin.y
		buf[o + 8] = xf.basis.x.z
		buf[o + 9] = xf.basis.y.z
		buf[o + 10] = xf.basis.z.z
		buf[o + 11] = xf.origin.z
	for k in species.size():
		var mm := _mm[k].multimesh
		mm.buffer = _buffers[k]
		mm.visible_instance_count = counts[k]


## Damage every fish within radius of the segment a-b.
func hit_segment(a: Vector3, b: Vector3, radius: float, dmg: float) -> int:
	var dead: Array[int] = []
	var ab := b - a
	var len2 := ab.length_squared()
	for i in pos.size():
		var p := pos[i]
		var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0) if len2 > 0.0 else 0.0
		var reach := radius + float(species[kind[i]]["size"]) * 0.3
		if p.distance_squared_to(a + ab * t) < reach * reach:
			hp[i] -= dmg
			if hp[i] <= 0.0:
				dead.append(i)
	dead.reverse()
	for i in dead:
		_die(i, false)
	return dead.size()


func hit_sphere(c: Vector3, radius: float, dmg: float) -> int:
	return hit_segment(c, c, radius, dmg)


## The nearest fish to a point within reach, or Vector3.INF.
func nearest(from: Vector3, reach: float) -> Vector3:
	var best := Vector3.INF
	var bd := reach * reach
	for i in pos.size():
		var d := from.distance_squared_to(pos[i])
		if d < bd:
			bd = d
			best = pos[i]
	return best


func _die(i: int, gulped: bool) -> void:
	var fish: Dictionary = species[kind[i]]
	var p := pos[i]
	var last := pos.size() - 1
	pos[i] = pos[last]
	vel[i] = vel[last]
	hp[i] = hp[last]
	kind[i] = kind[last]
	school[i] = school[last]
	offset[i] = offset[last]
	phase[i] = phase[last]
	pos.resize(last)
	vel.resize(last)
	hp.resize(last)
	kind.resize(last)
	school.resize(last)
	offset.resize(last)
	phase.resize(last)
	fight.on_fish_killed(fish, p, true, gulped)


## Everyone swims off (the tide's over).
func scatter() -> void:
	for sc in schools:
		var c: Vector3 = sc["center"]
		var out := Vector2(c.x, c.z).normalized() * Rules.ARENA_RADIUS * 2.0
		sc["target"] = Vector3(out.x, c.y, out.y)
		sc["timer"] = 99.0
