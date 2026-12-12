extends Node
## A scripted look at the game, for checking it without a person: run with
##   godot --path . -- --autoplay=<scene> --shots=<dir>
## It plays a fight (or shows a screen), presses keys, takes screenshots and
## quits. Scenes: feed, boss, map, casino.

var main: Node
var scene := "feed"
var shots := "/tmp"
var _t := 0.0
var _shot := 0
var _plan: Array = []
var _start := 0.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autoplay="):
			scene = arg.get_slice("=", 1)
		if arg.begins_with("--shots="):
			shots = arg.get_slice("=", 1)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	Run.start(false)
	_start = Time.get_ticks_msec() / 1000.0
	match scene:
		"bot":
			set_process(false)
			_bot()
			return
		"monkey":
			set_process(false)
			_monkey()
			return
		"map":
			main.map()
			_plan = [[0.5, "shot"], [0.7, "quit"]]
		"casino":
			main.casino()
			_plan = [[0.5, "shot"], [0.7, "quit"]]
		"boss":
			Run.sea = int(OS.get_environment("SEA")) if OS.get_environment("SEA") != "" else 0
			main.fight("boss", {})
			_plan = _fight_plan()
		_:
			main.fight("feed", {})
			_plan = _fight_plan()


func _fight_plan() -> Array:
	return [
		[0.6, "shot"],
		[0.7, "press", "swim_forward"], [0.7, "press", "beam"],
		[2.5, "shot"],
		[3.0, "turn", 0.6],
		[4.0, "shot"],
		[4.2, "fill_belly"],
		[4.3, "press_once", "blow"],
		[4.6, "shot"],
		[5.0, "shot"],
		[5.4, "shot"],
		[6.5, "shot"],
		[6.6, "release", "beam"], [6.6, "press", "orb"],
		[7.6, "release", "orb"],
		[7.9, "shot"],
		[8.0, "press", "swim_up"],
		[11.0, "shot"],
		[11.2, "quit"],
	]


func _process(_delta: float) -> void:
	_t = Time.get_ticks_msec() / 1000.0 - _start
	while not _plan.is_empty() and _t >= float(_plan[0][0]):
		var step: Array = _plan.pop_front()
		match step[1]:
			"shot":
				var img := get_viewport().get_texture().get_image()
				var path := "%s/%s_%02d.png" % [shots, scene, _shot]
				img.save_png(path)
				print("shot ", path, "  fish=", _fish(), " fps=", Engine.get_frames_per_second())
				_shot += 1
			"press":
				Input.action_press(step[2])
			"release":
				Input.action_release(step[2])
			"press_once":
				Input.action_press(step[2])
				get_tree().create_timer(0.1).timeout.connect(func(): Input.action_release(step[2]))
			"turn":
				var w = main._fight.whale if main._fight else null
				if w:
					w.yaw += float(step[2])
			"fill_belly":
				while Run.belly.size() < Run.belly_size():
					Run.belly.append(Run.random_card("drops"))
			"quit":
				get_tree().quit()


func _fish() -> int:
	return main._fight.swarm.count() if main._fight else 0


## Press random buttons through every screen; fights end at once, half won.
func _monkey() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(OS.get_environment("MONKEY_SEED")) if OS.get_environment("MONKEY_SEED") != "" else 1
	main.map()
	var seen := {}
	var stuck := 0
	var stuck_since := Time.get_ticks_msec()
	for i in 2500:
		await get_tree().process_frame
		if main._fight != null:
			var f = main._fight
			if f.ending < 0.0:
				if r.randf() < 0.85:
					for k in r.randi_range(0, 4):
						f.drops.spawn(Run.random_card("drops"), f.whale.head())
					await get_tree().process_frame
					Run.add_xp(40.0)
					f._end(true, "monkey")
				else:
					Run.hp = 0.0
					f._end(false, "monkey")
				f.ending = 0.0
			continue
		if main._screen == null:
			continue
		var heading := ""
		for l in main._screen.find_children("*", "Label", true, false):
			heading = l.text
			break
		seen[heading] = int(seen.get(heading, 0)) + 1
		var buttons := []
		for b in main._screen.find_children("*", "Button", true, false):
			if b.disabled or not b.is_visible_in_tree() or b.text == "Quit" or b.text.begins_with("Give up") \
					or b.text.begins_with("Save and quit") or b.text == "Back to the chart" or (b.text.begins_with("BANK:") and r.randf() < 0.8):
				continue
			buttons.append(b)
		if buttons.is_empty():
			if stuck == 0:
				stuck_since = Time.get_ticks_msec()
			stuck += 1
			if stuck > 400 and Time.get_ticks_msec() - stuck_since > 10000:
				print("STUCK on ", heading)
				break
			continue
		stuck = 0
		stuck_since = Time.get_ticks_msec()
		if heading == "THE TITHE" and r.randf() < 0.9:
			Run.pearls += 1500
			main.tithe()
			continue
		if heading == "WHALELITE" and Run.active == false:
			Meta.tribute += 300
		var pick: Button = buttons[r.randi() % buttons.size()]
		pick.pressed.emit()
	print("MONKEY DONE screens=", seen.keys().size(), " runs=", Meta.runs, " best_sea=", Meta.best_sea)
	for k in seen:
		print("  ", seen[k], "  ", k)
	get_tree().quit()


## A simple bot plays a whole Feeding Ground: steer at the nearest fish,
## beam, surface when low on air, blow when it can; print what happened.
func _bot() -> void:
	Run.sea = int(OS.get_environment("SEA")) if OS.get_environment("SEA") != "" else 0
	main.fight(OS.get_environment("KIND") if OS.get_environment("KIND") != "" else "feed", {})
	var f = main._fight
	var t0 := Time.get_ticks_msec()
	var surfacing := false
	var spins := 0
	while is_instance_valid(f) and main._fight == f:
		await get_tree().process_frame
		if not is_instance_valid(f) or main._fight != f:
			break
		var w = f.whale
		var target: Vector3 = f.nearest_enemy(w.global_position, 400.0)
		var card := Vector3.INF
		var bd := 60.0
		for it in f.drops.items:
			var p: Vector3 = it["node"].global_position
			if p.distance_to(w.head()) < bd and Run.belly.size() < Run.belly_size():
				bd = p.distance_to(w.head())
				card = p
		if w.air < 20.0:
			surfacing = true
		if w.air > 90.0:
			surfacing = false
		var goal := target
		if card != Vector3.INF:
			goal = card
		if surfacing:
			goal = Vector3(w.global_position.x, 5.0, w.global_position.z) + w.forward() * 10.0
		if goal != Vector3.INF:
			var d: Vector3 = (goal - w.global_position).normalized()
			w.yaw = atan2(-d.x, -d.z)
			w.pitch = asin(clampf(d.y, -0.99, 0.99))
		Input.action_press("swim_forward")
		if not surfacing and target != Vector3.INF and target.distance_to(w.global_position) < 80.0:
			Input.action_press("beam")
		else:
			Input.action_release("beam")
		if Run.belly.size() >= 3 and not f.slot_show.spinning:
			f.blow()
			spins += 1
	Input.action_release("swim_forward")
	Input.action_release("beam")
	print("BOT kind=%s sea=%d secs=%.0f hp=%.0f pearls=%d spins=%d belly=%d fish=%d" % [
		OS.get_environment("KIND"), Run.sea, (Time.get_ticks_msec() - t0) / 1000.0, Run.hp, Run.pearls, spins,
		Run.belly.size(), Run.stats["fish"]])
	await get_tree().process_frame
	var heading := ""
	if main._screen:
		for l in main._screen.find_children("*", "Label", true, false):
			heading += l.text + " | "
	print("AFTER: ", heading.substr(0, 400))
	get_tree().quit()
