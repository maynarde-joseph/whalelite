extends Node3D
class_name SlotShow
## The Blowhole Slot drawn in the water: magic circles open round the whale,
## one a reel, each flicking through the spin pool's fish, conjured from
## water; they stop one by one (the last slower when it could make a hand),
## and each fires its card as it lands. The game slows while it spins.

const CIRCLE_SHADER := preload("res://game/fx/magic_circle.gdshader")
const SPIRIT_SHADER := preload("res://game/fx/spirit.gdshader")
const SLOW := 0.3
const FLICK := 0.07

signal reel_landed(reel: int)
signal finished

var fight: Fight
var spinning := false
var _result: Dictionary
var _pool: Array
var _reels: Array[Dictionary] = []
var _start := 0.0
var _last_flick := 0.0
var _fired := 0
var _gen := 0


func start(result: Dictionary, pool: Array) -> void:
	clear()
	_gen += 1
	_result = result
	_pool = pool
	spinning = true
	_fired = 0
	_start = _now()
	Engine.time_scale = SLOW
	var landed: Array = result["landed"]
	var n := landed.size()
	var whale: Whale = fight.whale
	var cam := get_viewport().get_camera_3d()
	var right := cam.global_transform.basis.x
	var up := cam.global_transform.basis.y
	var ahead := -cam.global_transform.basis.z
	# Could the last reel make a hand? Then it slows.
	var tease := false
	if n >= 2:
		var before := Hands.evaluate(landed.slice(0, n - 1))
		tease = before["name"] != "NOTHING" and before["name"] != "CHAOS" or _pairs_open(landed.slice(0, n - 1))
	for r in n:
		var x := (r - (n - 1) / 2.0) * 13.0
		var at := whale.global_position + ahead * 16.0 + right * x + up * (9.0 + absf(x) * -0.12)
		var circle := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(11, 11)
		circle.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = CIRCLE_SHADER
		mat.set_shader_parameter("color", Color(0.45, 0.85, 1.0))
		mat.set_shader_parameter("spin_speed", 2.5)
		mat.set_shader_parameter("appear", 0.0)
		circle.material_override = mat
		add_child(circle)
		circle.global_position = at
		circle.global_transform.basis = Basis.looking_at(-ahead, up)
		var spirit := MeshInstance3D.new()
		var smat := ShaderMaterial.new()
		smat.shader = SPIRIT_SHADER
		spirit.material_override = smat
		add_child(spirit)
		spirit.global_position = at
		var label := Label3D.new()
		label.font_size = 64
		label.outline_size = 16
		label.pixel_size = 0.02
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		add_child(label)
		label.global_position = at - up * 6.5
		var stop := 0.45 + 0.25 * r
		if r == n - 1 and tease:
			stop += 0.55
		_reels.append({"circle": circle, "mat": mat, "spirit": spirit, "smat": smat, "label": label,
			"stop": stop, "done": false, "at": at, "card": landed[r], "flick": r})
	fight.sound("spin")


func _pairs_open(cards: Array) -> bool:
	var seen := {}
	for c in cards:
		var card: Card = c
		if card.is_wild() or card.archetype == "crown":
			return true
		if seen.has(card.archetype):
			return true
		seen[card.archetype] = true
	return false


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	if not spinning:
		return
	var t := _now() - _start
	var cam := get_viewport().get_camera_3d()
	var flick := _now() - _last_flick > FLICK
	if flick:
		_last_flick = _now()
	for r in _reels.size():
		var reel: Dictionary = _reels[r]
		var mat: ShaderMaterial = reel["mat"]
		mat.set_shader_parameter("appear", clampf(t / 0.25, 0.0, 1.0))
		var spirit: MeshInstance3D = reel["spirit"]
		var slowing: bool = reel["stop"] - t < 0.35 and not reel["done"]
		if not reel["done"]:
			if flick and (not slowing or randf() < 0.4):
				reel["flick"] = int(reel["flick"]) + 1
				if r == 0 or slowing:
					Sfx.play("tick", 1.0 + 0.1 * r)
				_show(reel, _pool[int(reel["flick"]) % _pool.size()])
			if slowing:
				(reel["circle"] as Node3D).position += Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), 0)
			if t >= float(reel["stop"]):
				reel["done"] = true
				_show(reel, reel["card"])
				mat.set_shader_parameter("spin_speed", 0.2)
				mat.set_shader_parameter("color", (reel["card"] as Card).color())
				(reel["circle"] as Node3D).global_position = reel["at"]
				reel_landed.emit(r)
				_fired += 1
		if cam:
			spirit.rotation.y += 0.05
	if _reels.is_empty() or (_fired >= _reels.size() and t > float(_reels[-1]["stop"]) + 0.5):
		spinning = false
		Engine.time_scale = 1.0
		for reel in _reels:
			var mat: ShaderMaterial = reel["mat"]
			var tw := create_tween().set_ignore_time_scale(true)
			tw.tween_method(func(f: float): mat.set_shader_parameter("fade", f), 1.0, 0.0, 0.4)
		var gen := _gen
		get_tree().create_timer(0.45, true, false, true).timeout.connect(func():
			if gen == _gen and not spinning:
				clear())
		finished.emit()


func _show(reel: Dictionary, card: Card) -> void:
	var spirit: MeshInstance3D = reel["spirit"]
	var label: Label3D = reel["label"]
	label.text = card.title()
	label.modulate = card.color()
	var model := card.model()
	if model == "":
		spirit.mesh = null
		label.text = "[ %s ]" % card.title().to_upper()
		return
	var m := FishDB.mesh_of(model)
	spirit.mesh = m["mesh"]
	var size := 7.0
	var xf: Transform3D = m["transform"]
	spirit.transform = Transform3D(Basis.from_euler(Vector3(0, spirit.rotation.y, 0)), spirit.position) * xf.scaled(Vector3.ONE * size / FishDB.model_length(model))
	(reel["smat"] as ShaderMaterial).set_shader_parameter("colour", card.color().lerp(Color(0.4, 0.85, 1.0), 0.4))


func clear() -> void:
	for child in get_children():
		child.queue_free()
	_reels.clear()
