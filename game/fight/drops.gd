extends Node3D
class_name Drops
## Sinking cards. A killed fish's card pops out glowing its tier's colour and
## sinks (rarer ones faster); on the seabed it lies blinking for
## Rules.SEABED_TIME, then it's lost to the Deep Pile. Swim through one to
## catch it into your belly.

const CARD_SHADER := preload("res://game/fx/card.gdshader")
const CAP := 64

var fight: Fight
var items: Array[Dictionary] = []
var _quad: QuadMesh


func _ready() -> void:
	_quad = QuadMesh.new()
	_quad.size = Vector2(1.7, 2.4)


func spawn(card: Card, at: Vector3) -> void:
	if items.size() >= CAP:
		_lose(0)
	var node := MeshInstance3D.new()
	node.mesh = _quad
	var mat := ShaderMaterial.new()
	mat.shader = CARD_SHADER
	mat.set_shader_parameter("tier", card.color())
	mat.set_shader_parameter("shiny", 1.0 if card.shiny else 0.0)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glyph := Label3D.new()
	glyph.text = String(Rules.ARCHETYPES[card.archetype]["glyph"])
	glyph.font_size = 96
	glyph.outline_size = 18
	glyph.modulate = Rules.ARCHETYPES[card.archetype]["color"]
	glyph.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glyph.pixel_size = 0.01
	glyph.position = Vector3(0, 0, 0.05)
	node.add_child(glyph)
	add_child(node)
	node.global_position = at
	var scale_up := 1.0 + 0.25 * card.tier
	node.scale = Vector3.ONE * scale_up
	items.append({"card": card, "node": node, "mat": mat, "state": "pop", "t": 0.35,
		"vel": Vector3(randf_range(-2, 2), 6.0, randf_range(-2, 2))})


func step(delta: float) -> void:
	var whale: Whale = fight.whale
	var head := whale.head()
	var reach: float = Rules.WHALE["pickup"] + (5.0 if whale.surge_left > 0.0 else 0.0)
	var pull := Run.pull_range()
	var floor_y: float = -fight.depth + 1.4
	var current := Vector3(4.0, 0, 1.5) if Run.sea == 1 else Vector3.ZERO
	var i := 0
	while i < items.size():
		var it: Dictionary = items[i]
		var node: MeshInstance3D = it["node"]
		var card: Card = it["card"]
		var p := node.global_position
		var d := p.distance_to(head)
		var body := p.distance_to(Geometry3D.get_closest_point_to_segment(p, whale.tail(), head))
		if d < reach or body < whale.radius() + 1.5:
			if Run.belly.size() < Run.belly_size():
				fight.catch_card(card)
				node.queue_free()
				items.remove_at(i)
				continue
			elif not it.get("pushed", false):
				it["pushed"] = true
				it["vel"] = (p - head).normalized() * 8.0
				it["state"] = "pop"
				it["t"] = 0.3
				fight.say("Belly full: E to blow")
		match it["state"]:
			"pop":
				it["t"] -= delta
				it["vel"] = (it["vel"] as Vector3).lerp(Vector3.ZERO, delta * 3.0)
				p += it["vel"] * delta
				if it["t"] <= 0.0:
					it["state"] = "sink"
					it["pushed"] = false
			"sink":
				var speed := card.sink_speed()
				if Run.has("bubble_net") and d < 15.0:
					speed *= 0.5
				if Run.m("float") > 0 and d < 15.0:
					speed *= pow(0.75, Run.m("float"))
				p += (Vector3.DOWN * speed + current) * delta
				if pull > 0.0 and d < pull + reach:
					p = p.move_toward(head, 14.0 * delta)
				if p.y <= floor_y:
					p.y = floor_y
					it["state"] = "rest"
					it["t"] = Rules.SEABED_TIME
			"rest":
				it["t"] -= delta
				(it["mat"] as ShaderMaterial).set_shader_parameter("blink", 1.0 if it["t"] < 2.5 else 0.0)
				if pull > 0.0 and d < pull + reach:
					p = p.move_toward(head, 14.0 * delta)
				if it["t"] <= 0.0:
					_lose(i)
					continue
			"lured":
				p = p.move_toward(head, 60.0 * delta)
		node.global_position = p
		i += 1


func _lose(i: int) -> void:
	var it: Dictionary = items[i]
	fight.card_lost(it["card"])
	(it["node"] as Node3D).queue_free()
	items.remove_at(i)


## Every card left in the water is lost (the fight's over).
func lose_all() -> void:
	while not items.is_empty():
		_lose(0)


## A flying fish's lure: every card within reach comes to you.
func lure(from: Vector3, reach: float) -> int:
	var n := 0
	for it in items:
		if (it["node"] as Node3D).global_position.distance_to(from) < reach:
			it["state"] = "lured"
			n += 1
	return n


func nearest_resting(from: Vector3, reach: float) -> Vector3:
	var best := Vector3.INF
	var bd := reach
	for it in items:
		if it["state"] != "rest":
			continue
		var p: Vector3 = (it["node"] as Node3D).global_position
		var d := p.distance_to(from)
		if d < bd:
			bd = d
			best = p
	return best


## A scavenger (or a boss) eats the cards here: gone, not to the Deep Pile.
func eat_at(at: Vector3, reach: float) -> int:
	var n := 0
	var i := 0
	while i < items.size():
		var node: Node3D = items[i]["node"]
		if node.global_position.distance_to(at) < reach:
			node.queue_free()
			items.remove_at(i)
			n += 1
			continue
		i += 1
	return n
