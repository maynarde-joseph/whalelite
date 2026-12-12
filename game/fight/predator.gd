extends Node3D
class_name Predator
## A fish big enough to have a node of its own: barracuda dash, sharks chase
## and bite, whales ram, serpents weave, flying fish lunge, the golden
## snapper flees. Its model is flew's, animated.

var fight: Fight
var fish: Dictionary
var archetype := ""
var hp := 1.0
var max_hp := 1.0
var damage := 5.0
var size := 3.0
var speed := 10.0
var elite := false
var mimic := false
var velocity := Vector3.ZERO
var life := -1.0
var _state := "chase"
var _timer := 0.0
var _model: Node3D
var _flash := 0.0
var _rng := RandomNumberGenerator.new()

const BASE := {
	"barracuda": {"hp": 50.0, "dmg": 8.0, "speed": 14.0},
	"shark": {"hp": 160.0, "dmg": 10.0, "speed": 15.0},
	"whale": {"hp": 700.0, "dmg": 18.0, "speed": 10.0},
	"serpent": {"hp": 900.0, "dmg": 14.0, "speed": 13.0},
	"flying_fish": {"hp": 20.0, "dmg": 5.0, "speed": 20.0},
	"golden_snapper": {"hp": 90.0, "dmg": 0.0, "speed": 17.0},
	"ghost_shark": {"hp": 1200.0, "dmg": 20.0, "speed": 16.0},
	"tuna": {"hp": 15.0, "dmg": 2.0, "speed": 10.0},
}


func setup(f: Dictionary, is_elite := false) -> void:
	fish = f
	archetype = f["archetype"]
	elite = is_elite
	var base: Dictionary = BASE.get(archetype, BASE["shark"])
	var sea_mult := 1.0 + 0.6 * Run.sea
	max_hp = float(base["hp"]) * sea_mult * (2.0 if elite else 1.0)
	hp = max_hp
	damage = float(base["dmg"]) * (1.0 + 0.3 * Run.sea)
	speed = float(base["speed"])
	size = float(f["size"])
	if archetype == "golden_snapper":
		size = 3.0
		life = 14.0
	_rng.randomize()


func _ready() -> void:
	_model = FishDB.make_model(fish["model"], size)
	add_child(_model)
	if archetype == "golden_snapper" or mimic:
		_tint(Color(1.0, 0.8, 0.2), 1.2)


func _tint(color: Color, glow: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.6
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = glow
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = mat


func radius() -> float:
	return maxf(1.2, size * 0.28)


func step(delta: float) -> void:
	var whale: Whale = fight.whale
	var to := whale.global_position - global_position
	var dist := to.length()
	_timer -= delta
	_flash = maxf(0.0, _flash - delta)
	if life > 0.0:
		life -= delta
		if life <= 0.0:
			fight.remove_predator(self, false)
			return
	var want := Vector3.ZERO
	match archetype:
		"barracuda":
			want = _dasher(to, dist, delta)
		"flying_fish":
			want = _lunger(to, dist)
		"golden_snapper":
			want = -to.normalized() * speed + Vector3(sin(_timer), 0.2 * cos(_timer * 2.0), cos(_timer)) * 4.0
		"whale":
			want = _rammer(to, dist)
		"serpent":
			var side := to.cross(Vector3.UP).normalized() * sin(Time.get_ticks_msec() * 0.002) * 8.0
			want = (to.normalized() * speed + side)
		_:
			want = to.normalized() * speed
	if _state != "dash":
		velocity = velocity.lerp(want, clampf(delta * 2.0, 0.0, 1.0))
	global_position += velocity * delta
	var floor_y: float = -fight.depth + radius()
	global_position.y = clampf(global_position.y, floor_y, -radius())
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > Rules.ARENA_RADIUS * 1.1:
		flat = flat.normalized() * Rules.ARENA_RADIUS * 1.1
		global_position.x = flat.x
		global_position.z = flat.y
	if velocity.length() > 0.5:
		var dir := velocity.normalized()
		var up := Vector3.UP if absf(dir.y) < 0.97 else Vector3.FORWARD
		global_transform.basis = global_transform.basis.slerp(Basis.looking_at(dir, up), clampf(delta * 5.0, 0.0, 1.0)).orthonormalized()
	var s := size / FishDB.model_length(fish["model"]) * (1.0 + _flash * 1.5)
	_model.scale = Vector3.ONE * s
	# Biting: touching the whale's body.
	if damage > 0.0 and _timer <= 0.0 and _state != "windup":
		var closest := Geometry3D.get_closest_point_to_segment(global_position, whale.tail(), whale.head())
		if global_position.distance_to(closest) < whale.radius() + radius():
			fight.hurt_whale(damage, archetype)
			_timer = 1.0
			if archetype in ["barracuda", "flying_fish"]:
				_state = "flee"
				_timer = 1.5
				velocity = -to.normalized() * speed


func _dasher(to: Vector3, dist: float, _delta: float) -> Vector3:
	match _state:
		"chase":
			if dist < 30.0 and _timer <= 0.0:
				_state = "windup"
				_timer = 0.6
			return to.normalized() * speed
		"windup":
			if _timer <= 0.0:
				_state = "dash"
				_timer = 0.6
				velocity = to.normalized() * 45.0
			return -to.normalized() * 2.0
		"dash":
			if _timer <= 0.0:
				_state = "flee"
				_timer = 1.2
			return velocity
		_:
			if _timer <= 0.0:
				_state = "chase"
			return -to.normalized() * speed
	return Vector3.ZERO


func _lunger(to: Vector3, dist: float) -> Vector3:
	if _state == "flee":
		if _timer <= 0.0:
			_state = "chase"
		return -to.normalized() * speed
	if dist < 25.0 and _state == "chase":
		velocity = to.normalized() * 38.0
		_state = "dash"
		_timer = 0.5
	if _state == "dash":
		if _timer <= 0.0:
			_state = "flee"
			_timer = 1.5
		return velocity
	return to.normalized() * speed


func _rammer(to: Vector3, dist: float) -> Vector3:
	if _state == "chase" and _timer <= 0.0 and dist < 70.0:
		_state = "windup"
		_timer = 1.0
	if _state == "windup":
		if _timer <= 0.0:
			_state = "dash"
			_timer = 1.4
			velocity = to.normalized() * 32.0
		return Vector3.ZERO
	if _state == "dash":
		if _timer <= 0.0:
			_state = "chase"
			_timer = 3.0
		return velocity
	return to.normalized() * speed


func hit(dmg: float) -> void:
	if hp <= 0.0:
		return
	hp -= dmg
	_flash = 0.12
	if hp <= 0.0:
		fight.remove_predator(self, true)
