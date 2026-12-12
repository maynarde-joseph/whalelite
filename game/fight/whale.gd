extends Node3D
class_name Whale
## You: the Crowned Whale (or another whale species). Swims toward where the
## camera looks; the beam, orbs, surge, tail slap and breach; breath, which
## the beam spends and the surface refills.

const BEAM_SHADER := preload("res://game/fx/water_beam.gdshader")
const CIRCLE_SHADER := preload("res://game/fx/magic_circle.gdshader")
const BALL_SHADER := preload("res://game/fx/ball.gdshader")

var fight: Fight
var length := 20.0
var velocity := Vector3.ZERO
var yaw := 0.0
var pitch := -0.1
var air := 100.0
var surge_left := 0.0
var surge_cooldown := 0.0
var invulnerable := 0.0
var slap_cooldown := 0.0
var airborne := false
var beaming := false
var out_of_air := false
var god_mode := 0.0
var song_width := 0.0
var orbs: Array[Dictionary] = []
var _conjure_timer := 0.0
var _model: Node3D
var _beam: MeshInstance3D
var _beam_material: ShaderMaterial
var _mouth_orb: MeshInstance3D
var _hurt_flash := 0.0


func _ready() -> void:
	var info := Run.whale_info()
	length = Rules.WHALE["length"]
	_model = FishDB.make_model(info["model"], length)
	add_child(_model)
	_add_crown()
	air = Run.max_air()
	# The beam: a cylinder along -Z, its length set each frame.
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.radial_segments = 24
	cyl.rings = 1
	_beam.mesh = cyl
	_beam_material = ShaderMaterial.new()
	_beam_material.shader = BEAM_SHADER
	_beam.material_override = _beam_material
	_beam.visible = false
	_beam.top_level = true
	add_child(_beam)
	_mouth_orb = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	_mouth_orb.mesh = sphere
	var mat := ShaderMaterial.new()
	mat.shader = BALL_SHADER
	_mouth_orb.material_override = mat
	_mouth_orb.top_level = true
	_mouth_orb.visible = false
	add_child(_mouth_orb)


func _add_crown() -> void:
	if Run.whale_id != "crowned":
		return
	var crown := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.4
	torus.outer_radius = 2.0
	crown.mesh = torus
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.25)
	gold.metallic = 1.0
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.2)
	gold.emission_energy_multiplier = 0.6
	crown.material_override = gold
	crown.position = Vector3(0, length * 0.13, -length * 0.25)
	add_child(crown)
	for i in 6:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.35
		cone.height = 1.2
		spike.mesh = cone
		spike.material_override = gold
		var a := TAU * i / 6.0
		spike.position = crown.position + Vector3(cos(a) * 1.7, 0.6, sin(a) * 1.7)
		add_child(spike)


func forward() -> Vector3:
	return -global_transform.basis.z


func head() -> Vector3:
	return global_position + forward() * length * 0.42


func tail() -> Vector3:
	return global_position - forward() * length * 0.45


func radius() -> float:
	return length * 0.14


## The camera's look direction.
func look_dir() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)).normalized()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = Meta.mouse_sensitivity
		yaw -= event.relative.x * s
		pitch = clampf(pitch - event.relative.y * s, -1.35, 1.35)


func step(delta: float) -> void:
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	surge_cooldown = maxf(0.0, surge_cooldown - delta)
	slap_cooldown = maxf(0.0, slap_cooldown - delta)
	god_mode = maxf(0.0, god_mode - delta)
	song_width = maxf(0.0, song_width - delta)
	_swim(delta)
	_breathe(delta)
	_attack(delta)


func _swim(delta: float) -> void:
	var look := look_dir()
	var flat_right := Vector3(cos(yaw), 0, -sin(yaw))
	var wish := Vector3.ZERO
	if Input.is_action_pressed("swim_forward"):
		wish += look
	if Input.is_action_pressed("swim_back"):
		wish -= look * 0.6
	if Input.is_action_pressed("swim_left"):
		wish -= flat_right * 0.8
	if Input.is_action_pressed("swim_right"):
		wish += flat_right * 0.8
	if Input.is_action_pressed("swim_up"):
		wish += Vector3.UP * 0.8
	if Input.is_action_pressed("swim_down"):
		wish -= Vector3.UP * 0.8
	var speed: float = Rules.WHALE["speed"]
	if Input.is_action_just_pressed("surge") and surge_cooldown <= 0.0 and not airborne:
		surge_left = Rules.WHALE["surge_time"]
		surge_cooldown = Run.surge_cooldown()
		invulnerable = 0.3
		var dir := wish.normalized() if wish.length() > 0.1 else look
		velocity = dir * Rules.WHALE["surge_speed"]
		fight.sound("surge")
	if airborne:
		velocity.y -= 30.0 * delta
	elif surge_left > 0.0:
		surge_left -= delta
	else:
		var target := wish.normalized() * speed if wish.length() > 0.1 else Vector3.ZERO
		velocity = velocity.lerp(target, clampf(delta * 2.2, 0.0, 1.0))
	global_position += velocity * delta
	# The bounds: the seabed below, the arena's edge round.
	var floor_y: float = -fight.depth + radius() + 1.0
	if global_position.y < floor_y:
		global_position.y = floor_y
		velocity.y = maxf(velocity.y, 0.0)
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > Rules.ARENA_RADIUS:
		flat = flat.normalized() * Rules.ARENA_RADIUS
		global_position.x = flat.x
		global_position.z = flat.y
	# Breaching: out of the water fast, up and over; back in, a slam.
	if not airborne and global_position.y > 0.5:
		if velocity.y > 12.0:
			airborne = true
			velocity.y = maxf(velocity.y, 22.0)
			fight.sound("breach")
		else:
			global_position.y = 0.5
			velocity.y = minf(velocity.y, 0.0)
	elif airborne and global_position.y < 0.0 and velocity.y < 0.0:
		airborne = false
		air = Run.max_air()
		fight.slam(global_position)
	# Face where it swims; roll a little into turns.
	var face := velocity if velocity.length() > 2.0 else look
	if airborne:
		face = velocity
	if face.length() > 0.01:
		var up := Vector3.UP if absf(face.normalized().y) < 0.97 else Vector3.FORWARD
		var target_basis := Basis.looking_at(face.normalized(), up)
		global_transform.basis = global_transform.basis.slerp(target_basis, clampf(delta * 3.5, 0.0, 1.0)).orthonormalized()


func _breathe(delta: float) -> void:
	var max_air := Run.max_air()
	if god_mode > 0.0:
		air = max_air
	elif global_position.y > -4.0:
		air = minf(max_air, air + Rules.WHALE["air_refill"] * delta)
	else:
		air = maxf(0.0, air - Rules.WHALE["air_drain"] * delta)
	if air <= 0.0:
		out_of_air = true
		fight.hurt_whale(4.0 * delta, "drowning", true)
	elif air > 15.0:
		out_of_air = false


func _attack(delta: float) -> void:
	var aim := fight.aim_point()
	var mouth := head()
	var dir := (aim - mouth).normalized()
	# The beam.
	beaming = Input.is_action_pressed("beam") and not out_of_air and air > 0.0
	if beaming:
		if god_mode <= 0.0:
			air = maxf(0.0, air - Run.beam_air() * delta)
		var width := Run.beam_width() * (1.5 if song_width > 0.0 else 1.0) * (3.0 if god_mode > 0.0 else 1.0)
		var reach: float = Rules.WHALE["beam_range"] * (1.4 if god_mode > 0.0 else 1.0)
		var end := mouth + dir * reach
		var dps := Run.beam_dps() * (3.0 if god_mode > 0.0 else 1.0)
		fight.hit_segment(mouth, end, width, dps * delta)
		velocity -= dir * 6.0 * delta
		_beam.visible = true
		var mid := mouth + dir * reach * 0.5
		var up := Vector3.UP if absf(dir.y) < 0.97 else Vector3.RIGHT
		var b := Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, -PI / 2.0)
		_beam.global_transform = Transform3D(b * Basis.from_scale(Vector3(width, reach, width)), mid)
		_beam_material.set_shader_parameter("beam_length", reach)
		_beam_material.set_shader_parameter("power", 1.0 if god_mode <= 0.0 else 1.6)
		_mouth_orb.visible = true
		_mouth_orb.global_position = mouth
		_mouth_orb.scale = Vector3.ONE * width * (1.6 + 0.2 * sin(Time.get_ticks_msec() * 0.02))
	else:
		_beam.visible = false
		_mouth_orb.visible = false
	# Orbs: hold to conjure, one by one; let go to fire them all.
	if Input.is_action_pressed("orb"):
		_conjure_timer -= delta
		if _conjure_timer <= 0.0 and orbs.size() < Run.orbs():
			_conjure_timer = 0.3
			_conjure()
	if Input.is_action_just_released("orb") and not orbs.is_empty():
		for orb in orbs:
			var node: Node3D = orb["node"]
			fight.fire_orb(node.global_position, dir)
			node.queue_free()
			(orb["circle"] as Node3D).queue_free()
		orbs.clear()
		fight.stats["orbs"] += 1
		fight.sound("orb")
	var t := Time.get_ticks_msec() * 0.003
	for i in orbs.size():
		var a := t + TAU * i / maxf(1.0, orbs.size())
		var offset := global_transform.basis * Vector3(cos(a) * 9.0, 5.0 + sin(a * 2.0), sin(a) * 9.0 - 2.0)
		var node: Node3D = orbs[i]["node"]
		node.global_position = node.global_position.lerp(global_position + offset, clampf(delta * 8.0, 0.0, 1.0))
		var circle: Node3D = orbs[i]["circle"]
		circle.global_position = node.global_position
		_face_camera(circle)
	# The tail slap.
	if Input.is_action_just_pressed("slap") and slap_cooldown <= 0.0:
		slap_cooldown = 1.6
		var behind := tail() - forward() * 5.0
		fight.hit_sphere(behind, 12.0, Rules.WHALE["slap_damage"] * (1.0 + 0.6 * Run.sea), true)
		fight.shockwave(behind, 12.0, Color(0.6, 0.9, 1.0))
		fight.sound("slap")


func _conjure() -> void:
	var circle := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(5, 5)
	circle.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = CIRCLE_SHADER
	mat.set_shader_parameter("color", Color(0.4, 0.8, 1.0))
	circle.material_override = mat
	circle.top_level = true
	add_child(circle)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.3
	sphere.height = 2.6
	ball.mesh = sphere
	var bm := ShaderMaterial.new()
	bm.shader = BALL_SHADER
	ball.material_override = bm
	ball.top_level = true
	add_child(ball)
	ball.global_position = head()
	circle.global_position = head()
	orbs.append({"node": ball, "circle": circle})
	fight.sound("conjure")


func _face_camera(node: Node3D) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var to := cam.global_position - node.global_position
	if to.length() < 0.1:
		return
	var up := Vector3.UP if absf(to.normalized().y) < 0.97 else Vector3.FORWARD
	node.global_transform.basis = Basis.looking_at(-to.normalized(), up)


func flash() -> void:
	_hurt_flash = 0.2
