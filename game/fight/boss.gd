extends Node3D
class_name Boss
## A sea's boss (Rules.BOSSES): a huge fish that charges, hurls balls of
## water, summons fish out of the Deep Pile (the cards you lost in its
## sea), and, for some, eats your sunk cards to heal. The Dealer and the
## Usurper spin a slot of their own over their heads: it lands on the
## attack that comes next.

const ATTACKS := ["CHARGE", "VOLLEY", "SUMMON"]

var fight: Fight
var info: Dictionary
var hp := 1.0
var max_hp := 1.0
var size := 30.0
var velocity := Vector3.ZERO
var _attack := ""
var _next := ""
var _timer := 3.0
var _state := "roam"
var _model: Node3D
var _label: Label3D
var _spin_time := 0.0
var _rng := RandomNumberGenerator.new()
var _flash := 0.0
var _target_card := Vector3.INF


func setup(boss_info: Dictionary) -> void:
	info = boss_info
	max_hp = float(info["hp"])
	hp = max_hp
	size = float(info["size"])
	_rng.seed = Run.rng("fight").randi()


func _ready() -> void:
	_model = FishDB.make_model(info["model"], size)
	add_child(_model)
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = _overlay()
	if Run.sea == 3:
		_add_crown()
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 96
	_label.pixel_size = 0.05
	_label.outline_size = 40
	_label.modulate = Color(1.0, 0.85, 0.3)
	_label.position = Vector3(0, size * 0.45, 0)
	_label.no_depth_test = true
	_label.visible = bool(info["telegraph"])
	add_child(_label)
	_pick_next()


func _overlay() -> Material:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.4, 0.1, 0.5, 0.25)
	return mat


func _add_crown() -> void:
	var crown := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = size * 0.06
	torus.outer_radius = size * 0.09
	crown.mesh = torus
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.25)
	gold.metallic = 1.0
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.2)
	crown.material_override = gold
	crown.position = Vector3(0, size * 0.12, -size * 0.25)
	add_child(crown)


func radius() -> float:
	return size * 0.2


func _pick_next() -> void:
	_next = ATTACKS[_rng.randi() % ATTACKS.size()]
	_spin_time = 1.2


func step(delta: float) -> void:
	var whale: Whale = fight.whale
	var to := whale.global_position - global_position
	var dist := to.length()
	_timer -= delta
	_flash = maxf(0.0, _flash - delta)
	if _label.visible:
		if _spin_time > 0.0:
			_spin_time -= delta
			_label.text = ATTACKS[int(Time.get_ticks_msec() / 70) % ATTACKS.size()]
			_label.modulate = Color(1, 1, 1, 0.7)
		else:
			_label.text = "> " + _next + " <"
			_label.modulate = Color(1.0, 0.85, 0.3)
	var want := Vector3.ZERO
	match _state:
		"roam":
			want = to.normalized() * 9.0 if dist > 45.0 else to.cross(Vector3.UP).normalized() * 10.0
			if bool(info["eats_cards"]) and hp < max_hp:
				var card: Vector3 = fight.drops.nearest_resting(global_position, 200.0)
				if card != Vector3.INF:
					want = (card - global_position).normalized() * 14.0
					if global_position.distance_to(card) < radius() + 4.0:
						if fight.drops.eat_at(card, radius() + 4.0) > 0:
							hp = minf(max_hp, hp + max_hp * 0.04)
							fight.say("%s eats a card" % info["name"])
			if _timer <= 0.0:
				_start_attack()
		"windup":
			want = Vector3.ZERO
			if _timer <= 0.0:
				_do_attack(to)
		"charge":
			want = velocity
			if _timer <= 0.0:
				_state = "roam"
				_timer = _rest()
	if _state != "charge":
		velocity = velocity.lerp(want, clampf(delta * 1.5, 0.0, 1.0))
	global_position += velocity * delta
	global_position.y = clampf(global_position.y, -fight.depth + radius(), -radius())
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > Rules.ARENA_RADIUS:
		flat = flat.normalized() * Rules.ARENA_RADIUS
		global_position.x = flat.x
		global_position.z = flat.y
	var face := velocity if velocity.length() > 1.0 else to
	if face.length() > 0.1:
		var dir := face.normalized()
		var up := Vector3.UP if absf(dir.y) < 0.97 else Vector3.FORWARD
		global_transform.basis = global_transform.basis.slerp(Basis.looking_at(dir, up), clampf(delta * 2.0, 0.0, 1.0)).orthonormalized()
	_model.scale = Vector3.ONE * size / FishDB.model_length(info["model"]) * (1.0 + _flash * 0.3)
	# Body contact.
	var closest := Geometry3D.get_closest_point_to_segment(global_position, whale.tail(), whale.head())
	if global_position.distance_to(closest) < whale.radius() + radius():
		fight.hurt_whale(14.0 * (1.0 + 0.3 * Run.sea), "boss")


func _rest() -> float:
	var enraged := hp < max_hp * 0.4
	return _rng.randf_range(2.0, 3.5) * (0.6 if enraged else 1.0)


func _start_attack() -> void:
	_attack = _next
	_state = "windup"
	_timer = 0.9
	fight.say(info["name"] + ": " + _attack)
	_pick_next()


func _do_attack(to: Vector3) -> void:
	match _attack:
		"CHARGE":
			_state = "charge"
			_timer = 1.6
			velocity = to.normalized() * 42.0
			return
		"VOLLEY":
			var n := 6 + Run.sea * 2
			for i in n:
				var spread := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1, 1)) * 0.35
				fight.enemy_ball(global_position + to.normalized() * radius(), (to.normalized() + spread).normalized() * 34.0, 8.0 * (1.0 + 0.3 * Run.sea))
		"SUMMON":
			fight.summon_from_deep_pile(global_position, 3 + Run.sea)
	_state = "roam"
	_timer = _rest()


func hit(dmg: float) -> void:
	if hp <= 0.0:
		return
	hp -= dmg
	_flash = 0.1
	if hp <= 0.0:
		fight.boss_down()
