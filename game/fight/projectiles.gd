extends Node3D
class_name Projectiles
## Everything that flies: your orbs and water darts, the bosses' balls of
## water, shockwaves, and ally sharks conjured by the slot.

const BALL_SHADER := preload("res://game/fx/ball.gdshader")
const SPIRIT_SHADER := preload("res://game/fx/spirit.gdshader")

var fight: Fight
var shots: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var allies: Array[Dictionary] = []
var _sphere: SphereMesh
var _mats := {}


func _ready() -> void:
	_sphere = SphereMesh.new()
	_sphere.radius = 1.0
	_sphere.height = 2.0
	_sphere.radial_segments = 16
	_sphere.rings = 8


func _mat(color: Color) -> ShaderMaterial:
	var key := color.to_html()
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = BALL_SHADER
		m.set_shader_parameter("colour", color)
		_mats[key] = m
	return _mats[key]


func _ball(at: Vector3, size: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _sphere
	node.material_override = _mat(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = at
	node.scale = Vector3.ONE * size
	return node


## Your orb: homes on what's ahead, bursts on contact.
func orb(at: Vector3, dir: Vector3, dmg: float) -> void:
	shots.append({"kind": "orb", "node": _ball(at, 1.4, Color(0.4, 0.85, 1.0)), "vel": dir * 50.0,
		"dmg": dmg, "life": 3.0, "homing": 3.5, "radius": 6.0, "friendly": true, "retarget": 0.0, "target": Vector3.INF})


## A water dart from the slot.
func dart(at: Vector3, dmg: float, color := Color(0.6, 0.95, 1.0)) -> void:
	var dir := Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized()
	shots.append({"kind": "dart", "node": _ball(at, 0.5, color), "vel": dir * 30.0,
		"dmg": dmg, "life": 3.0, "homing": 8.0, "radius": 2.5, "friendly": true, "retarget": 0.0, "target": Vector3.INF})


## A boss's ball of water, at you.
func enemy_ball(at: Vector3, vel: Vector3, dmg: float) -> void:
	shots.append({"kind": "enemy", "node": _ball(at, 1.6, Color(0.8, 0.3, 1.0)), "vel": vel,
		"dmg": dmg, "life": 5.0, "homing": 0.6, "radius": 2.0, "friendly": false})


## A shockwave: its damage is dealt at once (by the caller); this draws it.
func wave(at: Vector3, radius: float, color: Color) -> void:
	var node := _ball(at, 0.5, color)
	waves.append({"node": node, "radius": radius, "t": 0.0})


## An ally conjured from water: a shark that hunts for life seconds.
func ally(fish: Dictionary, at: Vector3, dps: float, life: float, size: float) -> void:
	var node := FishDB.make_model(fish["model"], size)
	var mat := ShaderMaterial.new()
	mat.shader = SPIRIT_SHADER
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
	add_child(node)
	node.global_position = at
	allies.append({"node": node, "dps": dps, "life": life, "vel": Vector3.ZERO, "size": size})


func step(delta: float) -> void:
	var whale: Whale = fight.whale
	var i := 0
	while i < shots.size():
		var s: Dictionary = shots[i]
		var node: Node3D = s["node"]
		s["life"] -= delta
		var p := node.global_position
		var vel: Vector3 = s["vel"]
		if s["friendly"]:
			s["retarget"] -= delta
			if s["retarget"] <= 0.0:
				s["retarget"] = 0.2
				s["target"] = fight.nearest_enemy(p, 80.0)
			var target: Vector3 = s["target"]
			if target != Vector3.INF:
				vel = vel.lerp((target - p).normalized() * vel.length(), clampf(delta * float(s["homing"]), 0.0, 1.0))
				vel = vel.normalized() * minf(vel.length() + 40.0 * delta, 70.0)
		else:
			var to := whale.global_position - p
			vel = vel.lerp(to.normalized() * vel.length(), clampf(delta * float(s["homing"]), 0.0, 1.0))
		s["vel"] = vel
		p += vel * delta
		node.global_position = p
		var done: bool = s["life"] <= 0.0 or p.y < -fight.depth
		if s["friendly"]:
			if fight.any_enemy_near(p, float(s["radius"]) * 0.6):
				fight.hit_sphere(p, float(s["radius"]), float(s["dmg"]))
				wave(p, float(s["radius"]), Color(0.5, 0.9, 1.0))
				done = true
		else:
			var closest := Geometry3D.get_closest_point_to_segment(p, whale.tail(), whale.head())
			if p.distance_to(closest) < whale.radius() + float(s["radius"]):
				fight.hurt_whale(float(s["dmg"]), "ball")
				done = true
			elif s["kind"] == "enemy" and fight.beam_blocks(p, 2.5):
				done = true
		if done:
			node.queue_free()
			shots.remove_at(i)
			continue
		i += 1
	i = 0
	while i < waves.size():
		var w: Dictionary = waves[i]
		w["t"] += delta / 0.35
		var node: Node3D = w["node"]
		node.scale = Vector3.ONE * maxf(0.1, float(w["radius"]) * float(w["t"]))
		if w["t"] >= 1.0:
			node.queue_free()
			waves.remove_at(i)
			continue
		i += 1
	i = 0
	while i < allies.size():
		var a: Dictionary = allies[i]
		var node: Node3D = a["node"]
		a["life"] -= delta
		var p := node.global_position
		var target: Vector3 = fight.nearest_enemy(p, 120.0)
		var want := (target - p).normalized() * 28.0 if target != Vector3.INF else (whale.global_position - p) * 0.5
		a["vel"] = (a["vel"] as Vector3).lerp(want, clampf(delta * 3.0, 0.0, 1.0))
		p += a["vel"] * delta
		node.global_position = p
		var v: Vector3 = a["vel"]
		if v.length() > 0.5:
			var up := Vector3.UP if absf(v.normalized().y) < 0.97 else Vector3.FORWARD
			node.global_transform.basis = Basis.looking_at(v.normalized(), up).scaled_local(node.scale)
		fight.hit_sphere(p, float(a["size"]) * 0.6, float(a["dps"]) * delta)
		if a["life"] <= 0.0:
			wave(p, 4.0, Color(0.4, 0.8, 1.0))
			node.queue_free()
			allies.remove_at(i)
			continue
		i += 1
