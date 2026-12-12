extends CanvasLayer
class_name Hud
## The fight's HUD: health and air, the belly (cards like rounds in a
## magazine) and the live odds of each hand, Keepsakes, pearls, the clock or
## the goal, the boss's health, messages, a crosshair.

var fight: Fight
var _hp: ProgressBar
var _air: ProgressBar
var _belly: HBoxContainer
var _keep: HBoxContainer
var _odds: Label
var _pearls: Label
var _goal: Label
var _message: Label
var _hand: Label
var _boss: ProgressBar
var _boss_name: Label
var _prompt: Label
var _bet: Label
var _cross: Label
var _message_t := 0.0
var _hand_t := 0.0
var _belly_key := ""


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var bars := VBoxContainer.new()
	bars.position = Vector2(24, 20)
	root.add_child(bars)
	_hp = _bar(bars, Color(0.85, 0.25, 0.3), "HEALTH")
	_air = _bar(bars, Color(0.4, 0.8, 1.0), "AIR")
	_pearls = UI.label("", 26, Color(0.95, 0.95, 1.0))
	bars.add_child(_pearls)
	_bet = UI.label("", 18, Color(1.0, 0.85, 0.4))
	bars.add_child(_bet)
	_goal = UI.label("", 30, Color.WHITE)
	_goal.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.position = Vector2(-300, 16)
	_goal.size = Vector2(600, 40)
	root.add_child(_goal)
	_boss_name = UI.label("", 22, Color(1.0, 0.6, 0.6))
	_boss_name.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.position = Vector2(-300, 56)
	_boss_name.size = Vector2(600, 30)
	root.add_child(_boss_name)
	_boss = ProgressBar.new()
	_boss.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss.position = Vector2(-300, 88)
	_boss.size = Vector2(600, 16)
	_boss.show_percentage = false
	_boss.add_theme_stylebox_override("fill", UI.box(Color(0.8, 0.2, 0.3)))
	_boss.visible = false
	root.add_child(_boss)
	# The belly, bottom middle, with the odds above it.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-420, -190)
	bottom.size = Vector2(840, 170)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bottom)
	_prompt = UI.label("", 24, Color(1.0, 0.9, 0.5))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_prompt)
	_odds = UI.label("", 18, Color(0.85, 0.95, 1.0))
	_odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_odds)
	_belly = HBoxContainer.new()
	_belly.alignment = BoxContainer.ALIGNMENT_CENTER
	_belly.add_theme_constant_override("separation", 8)
	bottom.add_child(_belly)
	_keep = HBoxContainer.new()
	_keep.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(_keep)
	_message = UI.label("", 26, Color(1, 1, 1))
	_message.set_anchors_preset(Control.PRESET_CENTER)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.position = Vector2(-400, 120)
	_message.size = Vector2(800, 40)
	root.add_child(_message)
	_hand = UI.label("", 64, Color(1.0, 0.85, 0.3))
	_hand.set_anchors_preset(Control.PRESET_CENTER)
	_hand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand.position = Vector2(-500, -260)
	_hand.size = Vector2(1000, 90)
	root.add_child(_hand)
	_cross = UI.label("+", 34, Color(1, 1, 1, 0.8))
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.position = Vector2(-10, -24)
	root.add_child(_cross)
	var help := UI.label("WASD swim · mouse look · Shift/Ctrl up/down\nLMB beam (uses air: surface!) · RMB hold, release: orbs\nSpace surge · Q tail slap · E blow · Esc pause", 14, Color(1, 1, 1, 0.55))
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.position = Vector2(16, -70)
	root.add_child(help)


func _bar(parent: Control, color: Color, title: String) -> ProgressBar:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := UI.label(title, 16, Color(1, 1, 1, 0.7))
	l.custom_minimum_size = Vector2(70, 0)
	row.add_child(l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(280, 18)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", UI.box(color))
	bar.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.5)))
	row.add_child(bar)
	return bar


func say(text: String, time := 2.0) -> void:
	_message.text = text
	_message_t = time


func show_hand(text: String, color: Color) -> void:
	_hand.text = text
	_hand.modulate = color
	_hand_t = 2.2


func refresh(delta: float) -> void:
	var whale: Whale = fight.whale
	_hp.max_value = Run.max_hp()
	_hp.value = Run.hp
	_air.max_value = Run.max_air()
	_air.value = whale.air
	_pearls.text = "%d pearls" % Run.pearls
	_goal.text = fight.goal_text()
	_bet.text = fight.bet_text()
	_message_t -= delta
	_message.visible = _message_t > 0.0
	_hand_t -= delta
	_hand.visible = _hand_t > 0.0
	if _hand.visible:
		_hand.scale = Vector2.ONE * (1.0 + maxf(0.0, _hand_t - 1.9) * 1.5)
	if fight.boss != null:
		_boss.visible = true
		_boss.max_value = fight.boss.max_hp
		_boss.value = fight.boss.hp
		_boss_name.text = fight.boss.info["name"]
	var n := Run.belly.size()
	if n >= 3:
		_prompt.text = "E  BLOW  (%d cards)" % n if not fight.slot_show.spinning else ""
	else:
		_prompt.text = "catch %d more to blow" % (3 - n)
	if whale.out_of_air:
		_prompt.text = "OUT OF AIR: SURFACE!"
	var key := ",".join(Run.belly.map(func(c): return c.key())) + "|" + str(Run.belly_size()) + "|" + str(Run.keepsakes.size())
	if key != _belly_key:
		_belly_key = key
		_rebuild_belly()


func _rebuild_belly() -> void:
	for c in _belly.get_children():
		c.queue_free()
	for c in _keep.get_children():
		c.queue_free()
	for i in Run.belly_size():
		if i < Run.belly.size():
			_belly.add_child(UI.mini_card(Run.belly[i]))
		else:
			var empty := PanelContainer.new()
			empty.custom_minimum_size = Vector2(64, 86)
			empty.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.25), 2))
			_belly.add_child(empty)
	if not Run.keepsakes.is_empty():
		var k := UI.label("Keepsakes:", 14, Color(1, 1, 1, 0.6))
		_keep.add_child(k)
		for c in Run.keepsakes:
			_keep.add_child(UI.label(" %s %s " % [Rules.ARCHETYPES[c.archetype]["glyph"], c.title()], 14, c.color()))
	_odds.text = odds_line(Run.spin_pool(), Run.reels()) if Run.belly.size() >= 1 else ""


static func odds_line(pool: Array, reels: int) -> String:
	if pool.is_empty():
		return ""
	var odds := Hands.odds(pool, reels)
	var hands: Dictionary = odds["hands"]
	var names: Array = hands.keys()
	names.sort_custom(func(a, b): return Rules.HANDS[a] > Rules.HANDS[b])
	var parts := []
	for name in names:
		if name == "NOTHING":
			continue
		parts.append("%s %s%.1f%%" % [name, "" if odds["exact"] else "~", float(hands[name]) * 100.0])
	return "%d reels · " % reels + "  ".join(parts)
