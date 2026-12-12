extends Node
## The game's screens and the run's flow: the title, the Temple, the dive
## chart, bets, fights, rewards, the Casino, the Shrine, Wrecks, Whirlpools,
## the Tithe, the Wheel, Bank or Dive, and the end of a run. Every screen is
## built in code.

var _layer: CanvasLayer
var _screen: Control
var _fight: Fight
var _steps: Array[Callable] = []
var _pearls_before := 0


func _ready() -> void:
	_add_inputs()
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	title()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autoplay"):
			var auto: Node = load("res://tools/autoplay.gd").new()
			auto.main = self
			add_child(auto)


func _add_inputs() -> void:
	var keys := {
		"swim_forward": [KEY_W, KEY_UP], "swim_back": [KEY_S, KEY_DOWN],
		"swim_left": [KEY_A, KEY_LEFT], "swim_right": [KEY_D, KEY_RIGHT],
		"swim_up": [KEY_SHIFT], "swim_down": [KEY_CTRL], "surge": [KEY_SPACE],
		"slap": [KEY_Q], "blow": [KEY_E], "pause": [KEY_ESCAPE],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
	for pair in [["beam", MOUSE_BUTTON_LEFT], ["orb", MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
		var m := InputEventMouseButton.new()
		m.button_index = pair[1]
		InputMap.action_add_event(pair[0], m)
	var pads := {"beam": JOY_AXIS_TRIGGER_RIGHT, "orb": JOY_AXIS_TRIGGER_LEFT}
	for action in pads:
		var j := InputEventJoypadMotion.new()
		j.axis = pads[action]
		j.axis_value = 1.0
		InputMap.action_add_event(action, j)
	var buttons := {"surge": JOY_BUTTON_A, "slap": JOY_BUTTON_B, "blow": JOY_BUTTON_Y, "pause": JOY_BUTTON_START}
	for action in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = buttons[action]
		InputMap.action_add_event(action, jb)


# --- Building screens.

func _clear() -> void:
	if _screen:
		_screen.queue_free()
		_screen = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## A fresh screen: a dark sea backdrop, a scrolling column in the middle.
func _page(heading: String, sub := "") -> VBoxContainer:
	_clear()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(root)
	_screen = root
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.08, 0.13)
	root.add_child(bg)
	var grad := TextureRect.new()
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.1, 0.3, 0.42, 0.9))
	gr.set_color(1, Color(0.0, 0.02, 0.05, 1.0))
	g.gradient = gr
	g.fill_from = Vector2(0.5, 0.0)
	g.fill_to = Vector2(0.5, 1.0)
	grad.texture = g
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(grad)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var v := UI.vbox(14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(v)
	v.add_child(UI.label(heading, 44, UI.GOLD))
	if sub != "":
		v.add_child(UI.para(sub, 20, Color(0.85, 0.92, 1.0), 900))
	return v


func _status_line() -> String:
	return "Health %d/%d   ·   %d pearls   ·   %s (Sea %d of 4)   ·   Tithe %d" % [
		int(Run.hp), int(Run.max_hp()), Run.pearls, Run.sea_info()["name"], Run.sea + 1, Run.sea_info()["tithe"]]


func _next() -> void:
	if _steps.is_empty():
		map()
		return
	var step: Callable = _steps.pop_front()
	step.call()


# --- The title and the Temple.

func title() -> void:
	var v := _page("WHALELITE", "You are the Crowned Whale. Dive through four seas, catch the cards of the fish you kill before they sink, and blow them into the Fish God's slot.")
	v.add_child(UI.label("Tribute: %d   ·   Runs: %d   ·   Wins: %d" % [Meta.tribute, Meta.runs, Meta.wins], 20))
	if Run.has_saved_run():
		v.add_child(UI.button("Continue the dive", func():
			if Run.load_run():
				map()))
	v.add_child(UI.button("New dive (%s)" % Rules.whale(Meta.whale)["name"], func():
		Run.start(false)
		map()))
	var done_today := Meta.daily_done == Meta.today()
	v.add_child(UI.button("Daily Dive" + (" (done today)" if done_today else ": same seed for everyone today"), func():
		Run.start(true)
		map(), 22, not done_today))
	v.add_child(UI.button("The Sunken Temple", temple))
	v.add_child(UI.button("Quit", func(): get_tree().quit()))


func temple() -> void:
	var v := _page("THE SUNKEN TEMPLE", "Tribute: %d. Spend it on whales and on what lasts." % Meta.tribute)
	v.add_child(UI.label("Whales", 26, UI.GOLD))
	for w in Rules.WHALES:
		var h := UI.hbox()
		h.add_child(UI.para("%s: %s" % [w["name"], w["text"]], 18, Color.WHITE, 560))
		var id: String = w["id"]
		if id in Meta.whales:
			h.add_child(UI.button("Chosen" if Meta.whale == id else "Choose", func():
				Meta.whale = id
				Meta.save()
				temple(), 18, Meta.whale != id))
		else:
			var cost: int = w["cost"]
			h.add_child(UI.button("Unlock: %d" % cost, func():
				Meta.tribute -= cost
				Meta.whales.append(id)
				Meta.whale = id
				Meta.save()
				temple(), 18, Meta.tribute >= cost))
		v.add_child(h)
	v.add_child(UI.label("Upgrades", 26, UI.GOLD))
	for u in Rules.UPGRADES:
		var h := UI.hbox()
		var id: String = u["id"]
		var lvl := Meta.level(id)
		var costs: Array = u["costs"]
		h.add_child(UI.para("%s (%d/%d): %s" % [u["name"], lvl, costs.size(), u["text"]], 18, Color.WHITE, 560))
		if lvl < costs.size():
			var cost: int = costs[lvl]
			h.add_child(UI.button("Buy: %d" % cost, func():
				Meta.tribute -= cost
				Meta.upgrades[id] = lvl + 1
				Meta.save()
				temple(), 18, Meta.tribute >= cost))
		else:
			h.add_child(UI.label("Full", 18, UI.GOLD))
		v.add_child(h)
	var total := FishDB.all().filter(func(f): return f["role"] != "wreck").size() + 2
	var shiny := 0
	for k in Meta.book:
		if Meta.book[k]["shiny"]:
			shiny += 1
	v.add_child(UI.label("Card book: %d of %d fish caught, %d shiny" % [Meta.book.size(), total, shiny], 20))
	v.add_child(UI.button("Back", title))


# --- The map.

func map() -> void:
	Run.save_run()
	var v := _page(Run.sea_info()["name"].to_upper(), _status_line())
	var h := UI.hbox(30)
	v.add_child(h)
	var mv := MapView.new()
	mv.chosen.connect(_play_node)
	mv.boss_chosen.connect(tithe)
	h.add_child(mv)
	var side := UI.vbox(8)
	side.custom_minimum_size = Vector2(380, 0)
	h.add_child(side)
	side.add_child(UI.label("Belly (%d/%d)" % [Run.belly.size(), Run.belly_size()], 20, UI.GOLD))
	var bh := UI.hbox(6)
	for c in Run.belly:
		bh.add_child(UI.mini_card(c))
	side.add_child(bh)
	side.add_child(UI.label("Keepsakes (%d/%d): join every spin" % [Run.keepsakes.size(), Run.keepsake_slots()], 20, UI.GOLD))
	for c in Run.keepsakes:
		side.add_child(UI.label("%s  %s  (%s%s)" % [Rules.ARCHETYPES[c.archetype]["glyph"], c.title(), Rules.TIERS[c.tier]["name"], (", " + c.mod) if c.mod != "" else ""], 16, c.color()))
	side.add_child(UI.label("Reels: %d   ·   Level %d" % [Run.reels(), Run.level], 18))
	if not Run.relics.is_empty():
		side.add_child(UI.label("Crown Jewels", 20, UI.GOLD))
		for r in Run.relics:
			var info := Rules.relic(r)
			side.add_child(UI.para("%s: %s" % [info["name"], info["text"]], 15, Color(0.9, 0.9, 1.0), 370))
	if not Run.mutations.is_empty():
		side.add_child(UI.label("Mutations", 20, UI.GOLD))
		for id in Run.mutations:
			side.add_child(UI.label("%s x%d" % [Rules.mutation(id)["name"], Run.mutations[id]], 15))
	side.add_child(UI.label("Deep Pile: %d lost cards (the boss will summon them)" % Run.deep_pile.size(), 15, Color(0.8, 0.6, 1.0)))
	if Run.chum != "":
		side.add_child(UI.label("Chum: " + String(FishDB.get_fish(Run.chum).get("name", "")), 15))
	side.add_child(UI.button("Save and quit to title", func():
		Run.save_run()
		title(), 16))


func _play_node(node: Dictionary) -> void:
	Run.move_to(node)
	Run.save_run()
	match node["kind"]:
		"feed", "den":
			bets(node["kind"])
		"casino":
			casino()
		"shrine":
			shrine()
		"wreck":
			wreck()
		"whirl":
			whirlpool()


# --- Bets and fights.

func bets(kind: String) -> void:
	var v := _page("THE DEALER'S BETS", "Before the %s, stake pearls on one bet, or none. You have %d pearls; the most you can stake here is %d." % [
		Rules.NODE_INFO[kind]["name"], Run.pearls, Rules.BET_CAPS[Run.sea]])
	var offered := []
	var all := Rules.BETS.duplicate()
	var r := Run.rng("events")
	while offered.size() < 3 and not all.is_empty():
		offered.append(all.pop_at(r.randi() % all.size()))
	var cap := mini(Rules.BET_CAPS[Run.sea], Run.pearls)
	for b in offered:
		var row := UI.hbox()
		row.add_child(UI.para("%s (pays x%s%s): %s" % [b["name"], str(b["pays"]), " +1" if Run.has("house_edge") else "", b["text"]], 19, Color.WHITE, 460))
		for frac in [0.25, 0.5, 1.0]:
			var stake := int(cap * frac)
			if stake <= 0:
				continue
			row.add_child(UI.button(str(stake), func():
				Run.pearls -= stake
				var bet: Dictionary = b.duplicate()
				bet["stake"] = stake
				fight(kind, bet), 18))
		v.add_child(row)
	v.add_child(UI.button("No bet", func(): fight(kind, {})))


func fight(kind: String, bet: Dictionary) -> void:
	_clear()
	_pearls_before = Run.pearls
	_fight = Fight.new()
	_fight.setup(kind, bet)
	_fight.finished.connect(_on_fight_finished)
	add_child(_fight)


func _on_fight_finished(result: Dictionary) -> void:
	_fight.queue_free()
	_fight = null
	Engine.time_scale = 1.0
	if not result["won"]:
		game_over("You sank to the bottom of the %s." % Run.sea_info()["name"])
		return
	if result["kind"] == "boss":
		Run.belly.clear()
		_steps = [func(): _fight_summary(result), wheel, bank_or_dive]
		_next()
		return
	_steps = [func(): _fight_summary(result)]
	_steps.append(func(): keepsake_pick(_reward_cards(result), "Keep one card you caught as a Keepsake"))
	if result["kind"] in ["den", "mimic"]:
		_steps.append(func(): relic_pick(Run.relic_choices(3, "events"), "The Den's treasure: one Crown Jewel"))
	_next()


func _fight_summary(result: Dictionary) -> void:
	var stats: Dictionary = result["stats"]
	var lines := "Fish: %d   ·   Cards caught: %d   ·   Lost to the seabed: %d   ·   Hits taken: %d" % [
		stats["kills"] + stats["school"], (stats["caught"] as Array).size(), stats["lost"], stats["hits"]]
	var bet: Dictionary = result["bet"]
	var bet_line := ""
	if not bet.is_empty():
		var stake: int = bet["stake"]
		if result["bet_won"]:
			var pays: float = float(bet["pays"]) + (1.0 if Run.has("house_edge") else 0.0)
			var win := int(stake * pays)
			Run.pearls += win
			bet_line = "BET WON: %s pays %d pearls!" % [bet["name"], win]
		else:
			bet_line = "Bet lost: %s (%d pearls)." % [bet["name"], stake]
			if Run.has("house_edge"):
				var extra := mini(stake, Run.pearls)
				Run.pearls -= extra
				bet_line += " The House Edge takes %d more." % extra
			if Run.has("loaded_die") and not Run.bet_refunded:
				Run.bet_refunded = true
				Run.pearls += stake
				bet_line += " The Loaded Die refunds it."
	var v := _page("THE FIGHT IS WON", lines)
	v.add_child(UI.label("Pearls now: %d (%+d)" % [Run.pearls, Run.pearls - _pearls_before], 24, UI.GOLD))
	if stats["best"] != "":
		v.add_child(UI.label("Best hand: " + String(stats["best"]), 20))
	if bet_line != "":
		v.add_child(UI.label(bet_line, 22, Color(1.0, 0.85, 0.4) if result["bet_won"] else Color(1, 0.6, 0.6)))
	for i in Run.pending_levels:
		_steps.append(_level_up)
	Run.pending_levels = 0
	v.add_child(UI.button("Continue", _next))


func _reward_cards(result: Dictionary) -> Array:
	var caught: Array = (result["stats"]["caught"] as Array).filter(func(c): return (c as Card).is_fish())
	var min_tier := 2 if result["kind"] in ["den", "mimic"] else 0
	var pool := caught.filter(func(c): return (c as Card).tier >= min_tier)
	var out := []
	var seen := {}
	pool.sort_custom(func(a, b): return a.tier > b.tier)
	for c in pool:
		if seen.has(c.species):
			continue
		seen[c.species] = true
		out.append(c)
		if out.size() >= 3:
			break
	while out.size() < 3:
		out.append(Run.random_card("drops", min_tier))
	return out


func _level_up() -> void:
	var v := _page("LEVEL UP", "You grow. Choose a mutation.")
	var h := UI.hbox(16)
	v.add_child(h)
	for id in Run.mutation_choices(3):
		var info := Rules.mutation(id)
		var col := UI.vbox(6)
		col.add_child(UI.label(info["name"], 24, UI.GOLD))
		col.add_child(UI.para(info["text"], 18, Color.WHITE, 260))
		col.add_child(UI.button("Take it", func():
			Run.add_mutation(id)
			_next()))
		var p := UI.panel()
		p.add_child(col)
		h.add_child(p)


## Choose one of these cards as a Keepsake (replacing one when full), or none.
func keepsake_pick(cards: Array, heading: String) -> void:
	var v := _page("KEEPSAKES", heading + ". Keepsakes join every spin, but each one dilutes your catch.")
	v.add_child(UI.label("Your spin pool now: " + Hud.odds_line(Run.spin_pool() if not Run.spin_pool().is_empty() else [], Run.reels()), 15))
	var h := UI.hbox(16)
	v.add_child(h)
	for c in cards:
		var col := UI.vbox(8)
		col.add_child(UI.card_panel(c))
		col.add_child(UI.button("Keep", func(): _keep(c)))
		h.add_child(col)
	v.add_child(UI.button("Take none", _next))


func _keep(card: Card) -> void:
	if Run.add_keepsake(card):
		_next()
		return
	var v := _page("NO ROOM", "Your Keepsakes are full. Replace one with %s, or keep what you have." % card.title())
	var h := UI.hbox(16)
	v.add_child(h)
	for old in Run.keepsakes.duplicate():
		var col := UI.vbox(8)
		col.add_child(UI.card_panel(old))
		col.add_child(UI.button("Replace", func():
			Run.keepsakes.erase(old)
			Run.add_keepsake(card)
			_next()))
		h.add_child(col)
	v.add_child(UI.button("Keep what I have", _next))


func relic_pick(ids: Array, heading: String) -> void:
	if ids.is_empty():
		_next()
		return
	var v := _page("CROWN JEWELS", heading)
	for id in ids:
		var info := Rules.relic(id)
		var row := UI.hbox()
		row.add_child(UI.para("%s: %s" % [info["name"], info["text"]], 20, Color.WHITE, 600))
		row.add_child(UI.button("Take", func():
			Run.add_relic(id)
			_next()))
		v.add_child(row)
	v.add_child(UI.button("Leave them", _next))


# --- The Casino.

func casino(note := "") -> void:
	var v := _page("THE CULT'S CASINO", _status_line() + ("\n" + note if note != "" else ""))
	var shop := UI.vbox(8)
	v.add_child(shop)
	var pack_left := Rules.PACK_PITY - (Run.packs_opened % Rules.PACK_PITY)
	shop.add_child(_buy("Card pack: 3 cards, keep one. Odds 60/28/10/2%%, shiny 1 in %d. RARE+ in %d" % [Run.shiny_one_in(), pack_left],
		Rules.PACK_PRICE, func():
			var cards := Run.open_pack()
			_steps = [func(): casino()]
			keepsake_pick(cards, "The pack opens")))
	for mod in ["gold", "lucky", "glass"]:
		var price: int = Rules.PRICES[mod]
		shop.add_child(_buy("Make a Keepsake %s: %s" % [mod.to_upper(), Rules.MODS[mod]], price, func(): _choose_keepsake(mod, price), not Run.keepsakes.is_empty()))
	shop.add_child(_buy("Chum: bring more of one kind of fish to your next fights", Rules.PRICES["chum"], _chum))
	shop.add_child(_buy("Heal 25", Rules.PRICES["heal"], func():
		Run.hp = minf(Run.max_hp(), Run.hp + 25.0)
		casino("Healed."), Run.hp < Run.max_hp()))
	var r := Run.rng("shop")
	for id in Run.relic_choices(2, "shop"):
		var info := Rules.relic(id)
		var price := r.randi_range(Rules.PRICES["relic_min"], Rules.PRICES["relic_max"])
		shop.add_child(_buy("Crown Jewel: %s: %s" % [info["name"], info["text"]], price, func():
			Run.add_relic(id)
			casino("You take the %s." % info["name"])))
	var game: int = Run.rng("table").randi() % 3
	v.add_child(UI.label("Tonight's table", 26, UI.GOLD))
	match game:
		0:
			v.add_child(UI.button("The shell game: find the pearl under one of three clams (pays x2.8)", func(): shell_game(casino)))
		1:
			v.add_child(UI.button("Puffer dice: low or high pays x2, seven pays x5", func(): puffer_dice(casino)))
		2:
			v.add_child(UI.button("Whirlpool roulette: coral or ice pays x2, gold pays x12", func(): roulette(casino)))
	v.add_child(UI.button("Leave", map))


func _buy(text: String, price: int, action: Callable, ok := true) -> HBoxContainer:
	var h := UI.hbox()
	h.add_child(UI.para(text, 17, Color.WHITE, 640))
	h.add_child(UI.button("%d" % price, func():
		Run.pearls -= price
		action.call(), 18, ok and Run.pearls >= price))
	return h


func _choose_keepsake(mod: String, price: int) -> void:
	var v := _page("WHICH KEEPSAKE?", "Make it %s: %s" % [mod.to_upper(), Rules.MODS[mod]])
	var h := UI.hbox(16)
	v.add_child(h)
	for c in Run.keepsakes:
		var col := UI.vbox(8)
		col.add_child(UI.card_panel(c))
		col.add_child(UI.button("This one", func():
			c.mod = mod
			casino("Your %s is %s now." % [c.title(), mod])))
		h.add_child(col)
	v.add_child(UI.button("Never mind (refund)", func():
		Run.pearls += price
		casino()))


func _chum() -> void:
	var v := _page("CHUM", "Which fish should the chum bring?")
	for arch in ["tuna", "barracuda", "shark"]:
		for f in FishDB.of(Run.sea, arch):
			var id: String = f["id"]
			v.add_child(UI.button("%s (%s, %s)" % [f["name"], Rules.ARCHETYPES[arch]["label"], Rules.TIERS[f["tier"]]["name"]], func():
				Run.chum = id
				casino("The water smells of %s." % f["name"]), 17))


func _stake_row(v: VBoxContainer, play: Callable) -> void:
	var h := UI.hbox()
	h.add_child(UI.label("Stake:", 20))
	for s in [10, 25, 50, 100]:
		h.add_child(UI.button(str(s), func(): play.call(s), 18, Run.pearls >= s))
	v.add_child(h)


func shell_game(back: Callable) -> void:
	var v := _page("THE SHELL GAME", "A cultist hides a pearl under one of three clams and shuffles them. %d pearls." % Run.pearls)
	_stake_row(v, func(stake):
		Run.pearls -= stake
		var r := Run.rng("table")
		var pearl := r.randi() % 3
		var empty_shown := -1
		if Run.has("keen_eye"):
			for i in 3:
				if i != pearl:
					empty_shown = i
					break
		var v2 := _page("PICK A CLAM", "Stake %d." % stake + (" Your Keen Eye sees clam %d is empty." % (empty_shown + 1) if empty_shown >= 0 else ""))
		var h := UI.hbox(20)
		v2.add_child(h)
		for i in 3:
			h.add_child(UI.button("Clam %d" % (i + 1), func():
				var won := i == pearl
				if won:
					Run.pearls += int(stake * 2.8)
				_table_result(won, "The pearl was under clam %d." % (pearl + 1), int(stake * 2.8) if won else -stake, func(): shell_game(back), back), 26, i != empty_shown)))
	v.add_child(UI.button("Back", back))


func puffer_dice(back: Callable) -> void:
	var v := _page("PUFFER DICE", "Two pufferfish puff up to a number each. Bet on the total. %d pearls." % Run.pearls)
	var bet_on := ["LOW (2-6) x2", "SEVEN x5", "HIGH (8-12) x2"]
	for choice in 3:
		v.add_child(UI.label(bet_on[choice], 20, UI.GOLD))
		_stake_row(v, func(stake):
			Run.pearls -= stake
			var r := Run.rng("table")
			var a := r.randi_range(1, 6)
			var b := r.randi_range(1, 6)
			var t := a + b
			var won := (choice == 0 and t <= 6) or (choice == 1 and t == 7) or (choice == 2 and t >= 8)
			var pays := 5 if choice == 1 else 2
			if won:
				Run.pearls += stake * pays
			_table_result(won, "The puffers show %d and %d: %d." % [a, b, t], stake * pays if won else -stake, func(): puffer_dice(back), back))
	v.add_child(UI.button("Back", back))


func roulette(back: Callable) -> void:
	var v := _page("WHIRLPOOL ROULETTE", "Thirteen fish ride the whirlpool: six coral, six ice, one gold. %d pearls." % Run.pearls)
	var names := ["CORAL x2", "ICE x2", "GOLD x12"]
	for choice in 3:
		v.add_child(UI.label(names[choice], 20, UI.GOLD))
		_stake_row(v, func(stake):
			Run.pearls -= stake
			var spin := Run.rng("table").randi() % 13
			var landed := 2 if spin == 12 else (0 if spin < 6 else 1)
			var won := landed == choice
			var pays := 12 if choice == 2 else 2
			if won:
				Run.pearls += stake * pays
			_table_result(won, "The whirlpool stops on %s." % ["a coral fish", "an ice fish", "THE GOLD FISH"][landed], stake * pays if won else -stake, func(): roulette(back), back))
	v.add_child(UI.button("Back", back))


func _table_result(won: bool, text: String, delta: int, again: Callable, back: Callable) -> void:
	var v := _page("YOU WIN!" if won else "THE HOUSE WINS", text)
	v.add_child(UI.label("%+d pearls  (now %d)" % [delta, Run.pearls], 28, UI.GOLD if won else Color(1, 0.6, 0.6)))
	v.add_child(UI.button("Again", again))
	v.add_child(UI.button("Back", back))


# --- The Shrine.

func shrine(done := false, note := "") -> void:
	var v := _page("THE SHRINE", _status_line() + ("\n" + note if note != "" else ""))
	var rate: float = Run.sea_info()["bank_rate"]
	v.add_child(UI.label("Bank pearls as Tribute at x%s (kept even if you die). Banked this run: %d" % [str(rate), Run.banked], 20, UI.GOLD))
	var h := UI.hbox()
	for frac in [0.25, 0.5, 1.0]:
		var amount := int(Run.pearls * frac)
		h.add_child(UI.button("Bank %d" % amount, func():
			var t := Run.bank(amount)
			shrine(done, "Banked %d pearls: +%d Tribute." % [amount, t]), 18, amount > 0))
	v.add_child(h)
	if not done:
		v.add_child(UI.label("And choose one:", 22))
		var heal := int(Run.max_hp() * 0.3)
		v.add_child(UI.button("Rest: heal %d" % heal, func():
			Run.hp = minf(Run.max_hp(), Run.hp + heal)
			shrine(true, "You rest.")))
		v.add_child(UI.button("Sew two Keepsakes into one (70%%, 20%% less a stitch; a tear destroys the added card)", _sew_pick, 18, Run.keepsakes.size() >= 2))
		v.add_child(UI.button("Meditate: a mutation", func():
			_steps = [func(): shrine(true, "You change.")]
			_level_up()))
	v.add_child(UI.button("Leave", map))


func _sew_pick(base: Card = null) -> void:
	var v := _page("THE SEWING TABLE", "Pick the card to keep (it survives a tear)." if base == null else "Pick the card to sew onto %s." % base.title())
	var h := UI.hbox(16)
	v.add_child(h)
	for c in Run.keepsakes:
		if c == base:
			continue
		var col := UI.vbox(8)
		col.add_child(UI.card_panel(c))
		if base == null:
			col.add_child(UI.button("Keep this", func(): _sew_pick(c)))
		else:
			col.add_child(UI.button("Sew on (%d%%)" % int(Rules.sew_chance(base, c) * 100.0), func():
				var held := Run.sew(base, c)
				shrine(true, "The stitches hold! %s now does both." % base.title() if held else "It tears. %s is gone." % c.title()), 18, Rules.sew_chance(base, c) > 0.0))
		h.add_child(col)
	v.add_child(UI.button("Back", func(): shrine()))


# --- Wrecks and Whirlpools.

func wreck() -> void:
	var r := Run.rng("events")
	if r.randf() < 0.15:
		var v := _page("A WRECK", "A chest sits in the wreck. It opens its lid... and it has teeth.")
		v.add_child(UI.button("Fight the Mimic", func(): fight("mimic", {})))
		return
	var pearls := (30 + r.randi_range(0, 30)) * (Run.sea + 1)
	Run.pearls += pearls
	_steps = []
	var v := _page("A WRECK", "You salvage a chest: %d pearls, and a Crown Jewel to choose." % pearls)
	v.add_child(UI.button("Open it", func(): relic_pick(Run.relic_choices(2, "events"), "In the chest")))


func whirlpool() -> void:
	var r := Run.rng("events")
	var which := r.randi() % 7
	_steps = []
	match which:
		0:
			var v := _page("THE FISH GOD'S DEAL", "A voice in the whirlpool: \"A jewel from my crown, for a piece of your hide.\"")
			v.add_child(UI.button("Take a random Crown Jewel; lose 20 health", func():
				var ids := Run.relic_choices(1, "events")
				Run.hp = maxf(1.0, Run.hp - 20.0)
				if not ids.is_empty():
					Run.add_relic(ids[0])
				_event_done("The god takes its due." + (" You have the %s." % Rules.relic(ids[0])["name"] if not ids.is_empty() else ""))))
			v.add_child(UI.button("Leave", map))
		1:
			var pearls := r.randi_range(40, 80)
			Run.pearls += pearls
			var v := _page("A MESSAGE IN A BOTTLE", "\"To whoever finds this: the spearfisher's coming for the Ash Sea. Take these, and swim deep.\" %d pearls fall out." % pearls)
			v.add_child(UI.button("Swim on", map))
		2:
			var v := _page("A STRANDED GLIDER", "One of the spearfishers' gliders bobs in the whirlpool, its pilot clinging on.")
			v.add_child(UI.button("Eat the pilot: heal 40", func():
				Run.hp = minf(Run.max_hp(), Run.hp + 40.0)
				_event_done("Crunchy.")))
			v.add_child(UI.button("Spare them: they toss you a card", func():
				keepsake_pick([Run.random_card("events", 1), Run.random_card("events", 1)], "The pilot's cards")))
		3:
			var stake := Run.pearls / 2
			var v := _page("DOUBLE OR NOTHING", "A cultist flips a coin of bone. Stake half your pearls (%d)?" % stake)
			v.add_child(UI.button("Flip it", func():
				var won := r.randf() < 0.5
				Run.pearls += stake if won else -stake
				_event_done("Heads: you double it! +%d" % stake if won else "Tails. -%d" % stake), 22, stake > 0))
			v.add_child(UI.button("Walk away", map))
		4:
			var v := _page("A SUNKEN ALTAR", "Lay a Keepsake on the altar, and another grows a tier.")
			if Run.keepsakes.size() < 2:
				v.add_child(UI.label("You need two Keepsakes.", 18))
			else:
				for c in Run.keepsakes:
					v.add_child(UI.button("Sacrifice " + c.title(), func():
						Run.keepsakes.erase(c)
						var other: Card = Run.keepsakes[r.randi() % Run.keepsakes.size()]
						other.tier = mini(3, other.tier + 1)
						_event_done("%s grows to %s." % [other.title(), Rules.TIERS[other.tier]["name"]]), 18))
			v.add_child(UI.button("Leave", map))
		5:
			var v := _page("A CURRENT OF CARDS", "Cards swirl in a fast current. Dive in?")
			v.add_child(UI.button("Dive in (60%: two cards in your belly; 40%: 20 damage)", func():
				if r.randf() < 0.6:
					for i in 2:
						if Run.belly.size() < Run.belly_size():
							Run.belly.append(Run.random_card("events"))
					_event_done("You come out with cards in your belly.")
				else:
					Run.hp = maxf(1.0, Run.hp - 20.0)
					_event_done("The current dashes you on the rocks.")))
			v.add_child(UI.button("Leave", map))
		6:
			var v := _page("A CULTIST'S TABLE", "A cultist has set up a shell game in the whirlpool's eye.")
			v.add_child(UI.button("Play", func(): shell_game(map)))
			v.add_child(UI.button("Leave", map))


func _event_done(text: String) -> void:
	var v := _page("THE WHIRLPOOL", text)
	v.add_child(UI.label(_status_line(), 18))
	v.add_child(UI.button("Swim on", map))


# --- The boss, the Tithe, the Wheel, Bank or Dive.

func tithe() -> void:
	var t: int = Run.sea_info()["tithe"]
	var boss: Dictionary = Rules.BOSSES[Run.sea]
	var v := _page("THE TITHE", "At the gate of %s's lair the Fish God asks its tithe: %d pearls. You have %d. Can't pay, and the run is over." % [boss["name"], t, Run.pearls])
	v.add_child(UI.para("Deep Pile: %d of your lost cards. %s will summon them against you." % [Run.deep_pile.size(), boss["name"]], 18, Color(0.8, 0.6, 1.0), 800))
	if Run.pearls >= t:
		v.add_child(UI.button("Pay %d and face %s" % [t, boss["name"]], func():
			Run.pearls -= t
			Run.save_run()
			fight("boss", {})))
	else:
		v.add_child(UI.button("You can't pay", func():
			game_over("The Fish God turns you away at the gate: %d pearls short." % (t - Run.pearls))))
	v.add_child(UI.button("Back to the chart", map))


func wheel(spins_bought := 0, landed := -1, ids: Array = []) -> void:
	if ids.is_empty():
		ids = Run.relic_choices(8, "wheel")
	if ids.is_empty():
		_next()
		return
	var v := _page("THE FISH GOD'S WHEEL", "Eight Crown Jewels on a wheel. Spin it free; spin again for more.")
	var grid := GridContainer.new()
	grid.columns = 4
	v.add_child(grid)
	var cells: Array[PanelContainer] = []
	for i in ids.size():
		var info := Rules.relic(ids[i])
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(230, 90)
		p.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.1, 0.16), UI.GOLD if i == landed else Color(0.3, 0.3, 0.4), 4 if i == landed else 1))
		p.add_child(UI.para("%s\n%s" % [info["name"], info["text"]], 14, UI.GOLD if i == landed else Color.WHITE, 210))
		grid.add_child(p)
		cells.append(p)
	var result := UI.label("", 26, UI.GOLD)
	v.add_child(result)
	var buttons := UI.hbox()
	v.add_child(buttons)
	if landed >= 0:
		result.text = "It lands on the %s." % Rules.relic(ids[landed])["name"]
		buttons.add_child(UI.button("Take it", func():
			Run.add_relic(ids[landed])
			_next()))
	var cost: int = 0 if landed < 0 else (Rules.WHEEL_RESPINS[spins_bought] if spins_bought < Rules.WHEEL_RESPINS.size() else -1)
	if cost >= 0:
		buttons.add_child(UI.button("Spin" if landed < 0 else "Spin again: %d" % cost, func():
			Run.pearls -= cost
			for b in buttons.get_children():
				(b as Button).disabled = true
			var target := Run.rng("wheel").randi() % ids.size()
			_animate_wheel(cells, target, func(): wheel(spins_bought + (1 if landed >= 0 else 0), target, ids)), 22, Run.pearls >= cost))


func _animate_wheel(cells: Array[PanelContainer], target: int, done: Callable) -> void:
	var steps := 24 + target + cells.size() * 2
	var tw := _screen.create_tween()
	for i in steps:
		var cell := cells[i % cells.size()]
		var delay := 0.03 + 0.25 * pow(float(i) / steps, 3.0)
		tw.tween_callback(func():
			for c in cells:
				c.modulate = Color(0.6, 0.6, 0.7)
			cell.modulate = Color(1.6, 1.4, 0.8))
		tw.tween_interval(delay)
	tw.tween_interval(0.4)
	tw.tween_callback(done)


func bank_or_dive() -> void:
	if Run.sea >= Rules.SEAS.size() - 1:
		var t := Run.bank(Run.pearls, Rules.CROWN_RATE)
		Run.end(true)
		var v := _page("THE CROWN IS YOURS", "The Usurper sinks into the Ash Abyss and your gold crown is yours again. Your pearls bank at x%s: +%d Tribute." % [str(Rules.CROWN_RATE), t])
		v.add_child(UI.label("Tribute banked this run: %d   ·   Total: %d" % [Run.banked, Meta.tribute], 24, UI.GOLD))
		v.add_child(UI.button("To the title", title))
		return
	var rate: float = Run.sea_info()["bank_rate"]
	var next_rate: float = Rules.SEAS[Run.sea + 1]["bank_rate"]
	var v := _page("BANK OR DIVE", "You hold %d pearls. Bank them all now at x%s and end the run, or dive to the %s, where they bank at x%s (and its Tithe is %d). Die down there and every unbanked pearl is lost." % [
		Run.pearls, str(rate), Rules.SEAS[Run.sea + 1]["name"], str(next_rate), Rules.SEAS[Run.sea + 1]["tithe"]])
	v.add_child(UI.button("BANK: +%d Tribute and end the run" % int(round(Run.pearls * rate)), func():
		var t := Run.bank(Run.pearls)
		Run.end(false)
		var v2 := _page("BANKED", "+%d Tribute. You swim home rich." % t)
		v2.add_child(UI.label("Tribute banked this run: %d   ·   Total: %d" % [Run.banked, Meta.tribute], 24, UI.GOLD))
		v2.add_child(UI.button("To the title", title))))
	v.add_child(UI.button("DIVE to the %s" % Rules.SEAS[Run.sea + 1]["name"], func():
		Run.hp = minf(Run.max_hp(), Run.hp + Run.max_hp() * 0.25)
		Run.enter_sea(Run.sea + 1)
		map()))


func game_over(why: String) -> void:
	var lost := Run.pearls
	Run.end(false)
	var v := _page("THE RUN IS OVER", why)
	v.add_child(UI.label("Unbanked pearls lost: %d" % lost, 22, Color(1, 0.6, 0.6)))
	v.add_child(UI.label("Tribute banked this run: %d   ·   Total Tribute: %d" % [Run.banked, Meta.tribute], 22, UI.GOLD))
	v.add_child(UI.label("Fish eaten: %d   ·   Spins: %d   ·   Sea reached: %d" % [Run.stats["fish"], Run.stats["spins"], Run.sea + 1], 20))
	v.add_child(UI.button("Dive again", func():
		Run.start(false)
		map()))
	v.add_child(UI.button("To the title", title))
