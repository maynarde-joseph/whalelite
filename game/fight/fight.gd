extends Node3D
class_name Fight
## One fight: a Feeding Ground (a 70 s tide), a Den (kill the elites), a
## Wreck's Mimic, or a sea's boss. Builds the sea, runs the director, keeps
## the score, and says how it went with finished(result).

signal finished(result: Dictionary)

const SURFACE_SHADER := preload("res://game/fx/surface.gdshader")
const SEABED_SHADER := preload("res://game/fx/seabed.gdshader")
const FEED_TIME := 70.0

var kind := "feed"
var bet: Dictionary = {}
var depth := 45.0
var whale: Whale
var swarm: Swarm
var drops: Drops
var fx: Projectiles
var slot_show: SlotShow
var hud: Hud
var boss: Boss
var camera: Camera3D
var predators: Array[Predator] = []
var elites: Array[Predator] = []
var stats := {"kills": 0, "school": 0, "hits": 0, "orbs": 0, "lost": 0, "golden": false,
	"best": "", "three_or_better": false, "pearls": 0.0, "caught": []}
var time_left := FEED_TIME
var elapsed := 0.0
var ending := -1.0
var result_won := false
var pearl_mult_time := 0.0
var _rng: RandomNumberGenerator
var _spawn_school_t := 0.0
var _spawn_pred_t := 4.0
var _spawn_leap_t := 10.0
var _golden_at := -1.0
var _beam_a := Vector3.ZERO
var _beam_b := Vector3.ZERO
var _pause: Control
var _sea_mult := 1.0


func setup(fight_kind: String, fight_bet: Dictionary) -> void:
	kind = fight_kind
	bet = fight_bet


func _ready() -> void:
	_rng = Run.rng("fight")
	depth = float(Run.sea_info()["depth"])
	_sea_mult = 1.0 + 0.6 * Run.sea
	_build_sea()
	whale = Whale.new()
	whale.fight = self
	add_child(whale)
	whale.global_position = Vector3(0, -depth * 0.4, 70)
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.far = 900.0
	add_child(camera)
	camera.make_current()
	swarm = Swarm.new()
	swarm.fight = self
	add_child(swarm)
	drops = Drops.new()
	drops.fight = self
	add_child(drops)
	fx = Projectiles.new()
	fx.fight = self
	add_child(fx)
	slot_show = SlotShow.new()
	slot_show.fight = self
	add_child(slot_show)
	slot_show.reel_landed.connect(_on_reel_landed)
	slot_show.finished.connect(_on_spin_finished)
	hud = Hud.new()
	hud.fight = self
	add_child(hud)
	_build_pause()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_start_kind()


func _build_sea() -> void:
	var info := Run.sea_info()
	var fog: Color = info["fog"]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = fog.darkened(0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = fog.lightened(0.4)
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_light_color = fog
	env.fog_density = 0.011
	env.fog_aerial_perspective = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-70, 30, 0)
	sun.light_energy = 1.1
	sun.light_color = Color(0.85, 0.95, 1.0)
	add_child(sun)
	var bed := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	plane.subdivide_width = 120
	plane.subdivide_depth = 120
	bed.mesh = plane
	var bm := ShaderMaterial.new()
	bm.shader = SEABED_SHADER
	bm.set_shader_parameter("sand", info["sand"])
	bm.set_shader_parameter("depth", depth)
	bed.material_override = bm
	bed.position = Vector3(0, -depth - 2.0, 0)
	add_child(bed)
	var top := MeshInstance3D.new()
	var tp := PlaneMesh.new()
	tp.size = Vector2(900, 900)
	top.mesh = tp
	var tm := ShaderMaterial.new()
	tm.shader = SURFACE_SHADER
	top.material_override = tm
	top.position = Vector3(0, 0, 0)
	add_child(top)
	# Rocks, and kelp in the Kelp Rocks.
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = (info["sand"] as Color).darkened(0.45)
	rock_mat.roughness = 1.0
	var r := RandomNumberGenerator.new()
	r.seed = Run.seed_value + Run.sea * 7 + Run.row * 31 + Run.lane
	for i in 26:
		var rock := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radial_segments = 7
		s.rings = 4
		rock.mesh = s
		rock.material_override = rock_mat
		var a := r.randf() * TAU
		var d := r.randf_range(40.0, 190.0)
		var sz := r.randf_range(4.0, 16.0)
		rock.position = Vector3(cos(a) * d, -depth - 1.0, sin(a) * d)
		rock.scale = Vector3(sz * r.randf_range(0.8, 1.6), sz * r.randf_range(0.5, 1.4), sz)
		rock.rotation = Vector3(r.randf(), r.randf() * TAU, r.randf())
		add_child(rock)
	if Run.sea == 1 or Run.sea == 0:
		var kelp_mat := StandardMaterial3D.new()
		kelp_mat.albedo_color = Color(0.2, 0.45, 0.2) if Run.sea == 1 else Color(0.9, 0.45, 0.5)
		for i in (60 if Run.sea == 1 else 30):
			var k := MeshInstance3D.new()
			var b := BoxMesh.new()
			var h := r.randf_range(8.0, depth * (0.7 if Run.sea == 1 else 0.25))
			b.size = Vector3(0.6, h, 1.4) if Run.sea == 1 else Vector3(2.5, h, 2.5)
			k.mesh = b
			k.material_override = kelp_mat
			var a := r.randf() * TAU
			var d := r.randf_range(20.0, 160.0)
			k.position = Vector3(cos(a) * d, -depth + h * 0.5 - 1.0, sin(a) * d)
			k.rotation.y = r.randf() * TAU
			add_child(k)
	# Marine snow round the camera.
	var snow := GPUParticles3D.new()
	snow.amount = 600
	snow.lifetime = 8.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(60, 40, 60)
	pm.gravity = Vector3(0, -0.4, 0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.4
	snow.process_material = pm
	var dot := QuadMesh.new()
	dot.size = Vector2(0.12, 0.12)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.albedo_color = Color(0.85, 0.95, 1.0, 0.6)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot.material = dm
	snow.draw_pass_1 = dot
	snow.name = "Snow"
	add_child(snow)


func _start_kind() -> void:
	match kind:
		"feed":
			time_left = FEED_TIME
			for i in 3:
				_spawn_school()
			if _rng.randf() < 0.8:
				_golden_at = _rng.randf_range(15.0, 40.0)
			say(Run.sea_info()["name"] + ": feed!")
		"den":
			_spawn_elites()
			for i in 2:
				_spawn_school()
			say("A Den: kill what lives here")
		"mimic":
			var sharks := FishDB.of(Run.sea, "shark")
			var p := _spawn_predator(sharks[0] if not sharks.is_empty() else FishDB.get_fish("golden_snapper"), true, true)
			elites.append(p)
			say("The chest was a Mimic!")
		"boss":
			var info: Dictionary = Rules.BOSSES[Run.sea]
			boss = Boss.new()
			boss.fight = self
			boss.setup(info)
			add_child(boss)
			boss.global_position = Vector3(0, -depth * 0.5, -60)
			for i in 3:
				_spawn_school()
			say("%s: %s" % [info["name"], info["text"]], 4.0)


func _spawn_elites() -> void:
	var options := []
	if not FishDB.of(Run.sea, "whale").is_empty():
		options.append("whale")
	if not FishDB.of(Run.sea, "serpent").is_empty():
		options.append("serpent")
	options.append("pack")
	var pick: String = options[_rng.randi() % options.size()]
	if pick == "pack":
		var sharks := FishDB.of(Run.sea, "shark")
		for i in 3:
			elites.append(_spawn_predator(sharks[_rng.randi() % sharks.size()], true))
	else:
		var list := FishDB.of(Run.sea, pick)
		elites.append(_spawn_predator(list[_rng.randi() % list.size()], true))
	if Run.sea == 3 and _rng.randf() < 0.5:
		elites.append(_spawn_predator(FishDB.get_fish("ghost_shark"), true))


func _far_point(min_d := 60.0) -> Vector3:
	for i in 20:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(20.0, Rules.ARENA_RADIUS * 0.9)
		var p := Vector3(cos(a) * d, _rng.randf_range(-depth + 6.0, -6.0), sin(a) * d)
		if p.distance_to(whale.global_position) > min_d:
			return p
	return Vector3(0, -depth * 0.5, 0)


func _school_fish() -> Dictionary:
	if Run.chum != "" and _rng.randf() < 0.5:
		var f := FishDB.get_fish(Run.chum)
		if f.get("archetype", "") == "tuna":
			return f
	var list := FishDB.of(Run.sea, "tuna")
	return list[_rng.randi() % list.size()]


func _spawn_school() -> void:
	if swarm.count() > Swarm.CAP - 40:
		return
	var n := _rng.randi_range(22 + 6 * Run.sea, 40 + 10 * Run.sea)
	swarm.spawn_school(_school_fish(), n, _far_point(50.0))


func _spawn_predator(fish: Dictionary, elite := false, mimic := false) -> Predator:
	var p := Predator.new()
	p.fight = self
	p.mimic = mimic
	p.setup(fish, elite)
	add_child(p)
	p.global_position = _far_point(55.0)
	predators.append(p)
	return p


func _director(delta: float) -> void:
	_spawn_school_t -= delta
	_spawn_pred_t -= delta
	_spawn_leap_t -= delta
	if _spawn_school_t <= 0.0:
		_spawn_school_t = 7.0 if kind == "feed" else 10.0
		_spawn_school()
	if kind == "feed" or kind == "boss":
		if _spawn_pred_t <= 0.0 and predators.size() < 6 + Run.sea * 2:
			_spawn_pred_t = maxf(2.5, 6.0 - Run.sea) * (1.5 if kind == "boss" else 1.0)
			var arch := "shark" if _rng.randf() < 0.2 + 0.1 * Run.sea else "barracuda"
			var list := FishDB.of(Run.sea, arch)
			if Run.chum != "" and FishDB.get_fish(Run.chum).get("archetype", "") == arch:
				list = [FishDB.get_fish(Run.chum)]
			if not list.is_empty():
				_spawn_predator(list[_rng.randi() % list.size()])
		if _spawn_leap_t <= 0.0:
			_spawn_leap_t = 14.0
			var leapers := FishDB.of(Run.sea, "flying_fish")
			if not leapers.is_empty():
				for i in 3 + Run.sea:
					_spawn_predator(leapers[_rng.randi() % leapers.size()])
	if _golden_at > 0.0 and elapsed >= _golden_at:
		_golden_at = -1.0
		var g := _spawn_predator(FishDB.get_fish("golden_snapper"))
		g.global_position = whale.global_position + Vector3(_rng.randf_range(-30, 30), 0, _rng.randf_range(-30, 30))
		g.global_position.y = clampf(g.global_position.y, -depth + 4.0, -4.0)
		say("A GOLDEN SNAPPER! Catch its card!", 3.0)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	elapsed += delta
	pearl_mult_time = maxf(0.0, pearl_mult_time - delta)
	whale.step(delta)
	if ending < 0.0:
		_director(delta)
	swarm.step(delta)
	for p in predators.duplicate():
		if is_instance_valid(p):
			p.step(delta)
	if boss != null and is_instance_valid(boss) and boss.hp > 0.0:
		boss.step(delta)
	drops.step(delta)
	fx.step(delta)
	_camera(delta)
	Sfx.beam(whale.beaming and not get_tree().paused)
	_beam_a = whale.head() if whale.beaming else Vector3.ZERO
	_beam_b = aim_point() if whale.beaming else Vector3.ZERO
	if Input.is_action_just_pressed("blow"):
		blow()
	hud.refresh(delta)
	if ending < 0.0:
		if kind == "feed":
			time_left -= delta
			if time_left <= 0.0:
				swarm.scatter()
				_end(true, "THE TIDE TURNS")
		elif kind in ["den", "mimic"] and elites.is_empty():
			_end(true, "THE DEN IS YOURS")
	else:
		ending -= delta / maxf(Engine.time_scale, 0.01) * Engine.time_scale
		if ending <= 0.0 and not slot_show.spinning:
			_finish()


func _camera(delta: float) -> void:
	var look := whale.look_dir()
	var dist := 30.0 + whale.length * 0.3
	var right := look.cross(Vector3.UP).normalized()
	var want := whale.global_position - look * dist + Vector3.UP * 7.0 + right * 9.0
	want.y = maxf(want.y, -depth + 3.0)
	camera.global_position = camera.global_position.lerp(want, clampf(delta * 6.0, 0.0, 1.0)) if elapsed > 0.1 else want
	camera.look_at(whale.global_position + look * 30.0 + Vector3.UP * 3.0 + right * 3.0, Vector3.UP)
	var snow := get_node_or_null("Snow") as GPUParticles3D
	if snow:
		snow.global_position = camera.global_position


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()


func aim_point() -> Vector3:
	return camera.global_position - camera.global_transform.basis.z * (Rules.WHALE["beam_range"] + 40.0)


# --- Damage.

func hit_segment(a: Vector3, b: Vector3, radius: float, dmg: float) -> void:
	swarm.hit_segment(a, b, radius, dmg)
	for p in predators.duplicate():
		if not is_instance_valid(p):
			continue
		var c := Geometry3D.get_closest_point_to_segment(p.global_position, a, b)
		if p.global_position.distance_to(c) < radius + p.radius():
			p.hit(dmg)
	if boss != null and is_instance_valid(boss) and boss.hp > 0.0:
		var c := Geometry3D.get_closest_point_to_segment(boss.global_position, a, b)
		if boss.global_position.distance_to(c) < radius + boss.radius():
			boss.hit(dmg)


func hit_sphere(c: Vector3, radius: float, dmg: float, knock := false) -> void:
	hit_segment(c, c, radius, dmg)
	if knock:
		for p in predators:
			if is_instance_valid(p) and p.global_position.distance_to(c) < radius + p.radius():
				p.velocity += (p.global_position - c).normalized() * 30.0


func shockwave(at: Vector3, radius: float, color: Color) -> void:
	fx.wave(at, radius, color)


func slam(at: Vector3) -> void:
	hit_sphere(at, 18.0, 90.0 * _sea_mult, true)
	shockwave(at, 18.0, Color(0.8, 0.95, 1.0))
	say("BREACH SLAM", 1.0)
	sound("slam")


func fire_orb(at: Vector3, dir: Vector3) -> void:
	fx.orb(at, dir, Run.orb_damage())


func enemy_ball(at: Vector3, vel: Vector3, dmg: float) -> void:
	fx.enemy_ball(at, vel, dmg)


func beam_blocks(p: Vector3, r: float) -> bool:
	if _beam_a == Vector3.ZERO:
		return false
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, _beam_a, _beam_b)) < r + Run.beam_width()


func nearest_enemy(from: Vector3, reach: float) -> Vector3:
	var best := swarm.nearest(from, reach)
	var bd := from.distance_to(best) if best != Vector3.INF else reach
	for p in predators:
		if is_instance_valid(p) and p.archetype != "golden_snapper":
			var d := from.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = p.global_position
	if boss != null and is_instance_valid(boss) and boss.hp > 0.0 and from.distance_to(boss.global_position) < bd + boss.radius():
		best = boss.global_position
	return best


func any_enemy_near(p: Vector3, r: float) -> bool:
	if swarm.nearest(p, r + 1.0) != Vector3.INF:
		return true
	for e in predators:
		if is_instance_valid(e) and e.global_position.distance_to(p) < r + e.radius():
			return true
	return boss != null and is_instance_valid(boss) and boss.hp > 0.0 and boss.global_position.distance_to(p) < r + boss.radius()


func hurt_whale(dmg: float, source: String, continuous := false) -> void:
	if ending >= 0.0:
		return
	if not continuous:
		if whale.invulnerable > 0.0 or whale.god_mode > 0.0:
			return
		whale.invulnerable = 0.45
		stats["hits"] += 1
		whale.flash()
		var spill := 2 if dmg >= 15.0 else 1
		for i in spill:
			if not Run.belly.is_empty():
				drops.spawn(Run.belly.pop_back(), whale.global_position + Vector3.UP * 4.0)
		sound("hurt")
		if source != "nibble":
			say("-%d (%s)" % [int(dmg), source], 0.8)
	Run.hp -= dmg
	if Run.hp <= 0.0 and ending < 0.0:
		Run.hp = 0.0
		_end(false, "YOU SINK TO THE BOTTOM")


# --- Fish dying, cards dropping and being caught.

func on_fish_killed(fish: Dictionary, at: Vector3, is_school: bool, gulped: bool) -> void:
	stats["kills"] += 1
	if is_school:
		stats["school"] += 1
		if Run.has("golden_baleen"):
			_pearls(1.0)
		if Run.m("feed") > 0 and int(stats["school"]) % 10 == 0:
			Run.hp = minf(Run.max_hp(), Run.hp + Run.m("feed"))
		if gulped:
			Run.hp = minf(Run.max_hp(), Run.hp + 0.5)
	_pearls(float(fish["value"]) * Rules.PEARL_RATE * (1.0 + 0.5 * Run.sea))
	Run.add_xp(float(fish["value"]) * 0.04)
	Run.stats["fish"] = int(Run.stats["fish"]) + 1
	var drop_it := not is_school or _rng.randi() % Rules.SCHOOL_DROP_ONE_IN == 0
	if drop_it and ending < 0.0:
		var card := Card.of_fish(fish, _rng.randi() % Run.shiny_one_in() == 0)
		drops.spawn(card, at)


func _pearls(amount: float) -> void:
	var a := amount * (2.0 if pearl_mult_time > 0.0 else 1.0)
	stats["pearls"] += a
	var whole := int(floor(stats["pearls"]))
	if whole > 0:
		stats["pearls"] -= whole
		Run.pearls += whole


func remove_predator(p: Predator, killed: bool) -> void:
	predators.erase(p)
	elites.erase(p)
	if killed:
		on_fish_killed(p.fish, p.global_position, false, false)
		if p.mimic:
			for i in 3:
				drops.spawn(Run.random_card("drops", 1), p.global_position + Vector3(i * 2.0, 0, 0))
		fx.wave(p.global_position, p.radius() * 2.0, Color(0.9, 0.95, 1.0))
	p.queue_free()


func catch_card(card: Card) -> void:
	Run.belly.append(card)
	Meta.note_card(card)
	(stats["caught"] as Array).append(card.copy())
	if card.archetype == "golden_snapper":
		stats["golden"] = true
		say("GOLDEN CARD!", 1.5)
	sound("catch_rare" if card.tier >= 2 or card.shiny else "catch", 1.0 + 0.05 * Run.belly.size())


func card_lost(card: Card) -> void:
	if ending >= 0.0 and result_won:
		return
	Run.deep_pile.append(card)
	stats["lost"] += 1
	if Run.has("sunk_cost"):
		Run.pearls += 3


func summon_from_deep_pile(at: Vector3, n: int) -> void:
	var made := 0
	for i in n:
		if Run.deep_pile.is_empty():
			break
		var card: Card = Run.deep_pile.pop_at(_rng.randi() % Run.deep_pile.size())
		var fish := FishDB.get_fish(card.species)
		if fish.is_empty():
			continue
		made += 1
		if fish["archetype"] == "tuna":
			swarm.spawn_school(fish, 18, at)
		else:
			var p := _spawn_predator(fish)
			p.global_position = at + Vector3(_rng.randf_range(-15, 15), 0, _rng.randf_range(-15, 15))
	if made == 0:
		var list := FishDB.of(Run.sea, "barracuda")
		for i in 2:
			var p := _spawn_predator(list[_rng.randi() % list.size()])
			p.global_position = at
		say("It summons from the deep")
	else:
		say("It summons %d of your lost fish!" % made)


func boss_down() -> void:
	fx.wave(boss.global_position, boss.radius() * 3.0, Color(1.0, 0.85, 0.4))
	boss.visible = false
	for i in 2:
		drops.spawn(Card.special("crown"), boss.global_position + Vector3(i * 3.0, 3.0, 0))
	_end(true, "%s IS BEATEN" % String(boss.info["name"]).to_upper())


# --- The slot.

func blow() -> void:
	if slot_show.spinning or Run.belly.size() < 3 or (ending >= 0.0 and not result_won):
		return
	var pool := Run.spin_pool()
	var result := Slot.spin(pool, Run.reels(), Run.rng("slot"), Run.hand_bonus())
	Run.belly.clear()
	Run.stats["spins"] = int(Run.stats["spins"]) + 1
	_spin = result
	slot_show.start(result, pool)
	if Run.has("spout_valve"):
		whale.air = minf(Run.max_air(), whale.air + 25.0)

var _spin: Dictionary = {}


func _on_reel_landed(reel: int) -> void:
	sound("land", 1.0 + 0.12 * reel)
	var landed: Array = _spin["landed"]
	var at: Vector3 = whale.global_position + Vector3.UP * 8.0
	for e in _spin["effects"]:
		if int(e["reel"]) == reel:
			apply_effect(e["card"], float(e["mult"]), at, landed)
	var card: Card = landed[reel]
	if card.mod == "glass" and Run.keepsakes.has(card):
		Run.keepsakes.erase(card)
		say("A glass Keepsake shatters")


func _on_spin_finished() -> void:
	var hand: Dictionary = _spin["hand"]
	var name: String = hand["name"]
	var color := Color(1.0, 0.85, 0.3)
	if name in ["NOTHING"]:
		color = Color(0.7, 0.7, 0.8)
	hud.show_hand(name + ("  x%s" % str(snappedf(hand["mult"], 0.1)) if hand["mult"] > 1.0 else ""), color)
	if Rules.HANDS[name] >= 3.0 and name != "THREE CROWNS" or name == "THREE CROWNS":
		stats["three_or_better"] = true
	if stats["best"] == "" or Rules.HANDS[name] > Rules.HANDS.get(stats["best"], 0.0):
		stats["best"] = name
	if name == "CHAOS":
		hit_sphere(whale.global_position, 30.0, 200.0 * _sea_mult, true)
		shockwave(whale.global_position, 30.0, Color(0.9, 0.5, 1.0))
	if name == "THREE CROWNS":
		whale.god_mode = 10.0
		pearl_mult_time = 10.0
		say("FISH GOD MODE", 3.0)
	if hand.get("cursed", false) and not Run.keepsakes.is_empty():
		var lost: Card = Run.keepsakes.pop_at(Run.rng("slot").randi() % Run.keepsakes.size())
		say("The curse takes your %s" % lost.title(), 3.0)
	sound("nothing" if name == "NOTHING" else ("jackpot" if Rules.HANDS[name] >= 5.0 or name == "THREE CROWNS" else "hand"))


func apply_effect(card: Card, mult: float, at: Vector3, landed: Array) -> void:
	if card.mod == "stone":
		Run.pearls += 25
		return
	var power := card.power() * mult
	_archetype_effect(card.archetype, FishDB.get_fish(card.species), power, at, landed)
	for sp in card.sewn:
		var f := FishDB.get_fish(sp)
		if not f.is_empty():
			_archetype_effect(f["archetype"], f, power, at, landed)


func _archetype_effect(arch: String, fish: Dictionary, power: float, at: Vector3, landed: Array) -> void:
	match arch:
		"tuna":
			var others := 0
			for c in landed:
				if (c as Card).archetype == "tuna":
					others += 1
			var tier_power := card_power_of_tuna(landed)
			Run.pearls += int(round(tier_power * (1.0 + 0.25 * maxi(0, others - 1))))
			for i in mini(30, int(ceil(3.0 * power))):
				fx.dart(at, 15.0 * _sea_mult)
		"barracuda":
			for i in mini(30, int(round(5.0 * power))):
				fx.dart(at, 35.0 * _sea_mult, Color(1.0, 0.6, 0.5))
		"flying_fish":
			var n := drops.lure(whale.head(), 60.0)
			if n > 0:
				say("Lure: %d cards come to you" % n, 1.2)
		"shark":
			var life := 10.0 * (2.0 if Run.has("shark_tooth") else 1.0)
			fx.ally(fish, at, 60.0 * _sea_mult * sqrt(power), life, 6.0 * sqrt(power))
		"serpent":
			for i in 3:
				fx.dart(at, 30.0 * _sea_mult * power, Color(0.8, 0.5, 1.0))
		"whale":
			var k := 2.0 if Run.has("whale_song") else 1.0
			Run.hp = minf(Run.max_hp(), Run.hp + 15.0 * power * k)
			whale.air = minf(Run.max_air(), whale.air + 35.0 * power * k)
			whale.song_width = 10.0
		"golden_snapper":
			Run.pearls += int(6 * sqrt(power))
		"ghost_shark":
			hit_sphere(whale.global_position, 22.0, 150.0 * power * _sea_mult, true)
			shockwave(whale.global_position, 22.0, Color(0.95, 0.95, 0.9))
		"hook":
			hurt_whale(5.0, "hook", true)
		"dynamite":
			if Run.rng("slot").randf() < 0.5:
				hurt_whale(12.0, "dynamite", true)
				shockwave(whale.global_position, 6.0, Color(1.0, 0.4, 0.2))
			else:
				var target := nearest_enemy(whale.global_position, 80.0)
				if target != Vector3.INF:
					hit_sphere(target, 20.0, 160.0 * _sea_mult, true)
					shockwave(target, 20.0, Color(1.0, 0.5, 0.2))


func card_power_of_tuna(landed: Array) -> float:
	for c in landed:
		if (c as Card).archetype == "tuna":
			return (c as Card).power()
	return 1.0


# --- Ending.

func _end(won: bool, text: String) -> void:
	if ending >= 0.0:
		return
	result_won = won
	ending = 3.0 if won else 2.5
	hud.show_hand(text, Color(0.7, 0.95, 1.0) if won else Color(1.0, 0.4, 0.4))
	if not won:
		Engine.time_scale = 1.0


func _finish() -> void:
	set_process(false)
	Sfx.beam(false)
	Engine.time_scale = 1.0
	if result_won:
		drops.lose_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bet_won := false
	if not bet.is_empty():
		bet_won = result_won and _bet_met(bet["id"])
	finished.emit({"won": result_won, "kind": kind, "bet": bet, "bet_won": bet_won, "stats": stats})


func _bet_met(id: String) -> bool:
	match id:
		"glutton":
			return int(stats["school"]) >= 150
		"untouched":
			return int(stats["hits"]) == 0
		"golden":
			return bool(stats["golden"])
		"beam_only":
			return int(stats["orbs"]) == 0
		"clean_catch":
			return int(stats["lost"]) == 0
		"line_up":
			return bool(stats["three_or_better"])
	return false


func goal_text() -> String:
	match kind:
		"feed":
			return "TIDE  %d s" % int(ceil(maxf(0.0, time_left)))
		"den", "mimic":
			return "ELITES LEFT  %d" % elites.size()
		"boss":
			return Rules.SEAS[Run.sea]["name"].to_upper() + "  BOSS"
	return ""


func bet_text() -> String:
	if bet.is_empty():
		return ""
	return "BET %d on %s (x%s): %s" % [bet["stake"], bet["name"], str(bet["pays"]), bet["text"]]


func say(text: String, time := 2.0) -> void:
	if hud:
		hud.say(text, time)


func sound(name: String, pitch := 1.0) -> void:
	Sfx.play(name, pitch)


# --- Pause.

func _build_pause() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_pause = CenterContainer.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	layer.add_child(_pause)
	var p := UI.panel()
	_pause.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	v.add_child(UI.label("PAUSED", 40, UI.GOLD))
	v.add_child(UI.button("Resume", _toggle_pause))
	var sens := HSlider.new()
	sens.min_value = 0.0005
	sens.max_value = 0.008
	sens.step = 0.0005
	sens.value = Meta.mouse_sensitivity
	sens.custom_minimum_size = Vector2(300, 24)
	sens.value_changed.connect(func(v2): Meta.mouse_sensitivity = v2; Meta.save())
	v.add_child(UI.label("Mouse sensitivity", 16))
	v.add_child(sens)
	v.add_child(UI.button("Give up the run", func():
		get_tree().paused = false
		Engine.time_scale = 1.0
		Run.hp = 0.0
		_pause.visible = false
		ending = 0.01
		result_won = false))


func _toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	_pause.visible = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED
