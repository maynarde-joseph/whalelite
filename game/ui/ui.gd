extends RefCounted
class_name UI
## Small builders for the code-made UI: labels, buttons, boxes, cards.

const GOLD := Color(1.0, 0.82, 0.35)
const INK := Color(0.04, 0.07, 0.12)
const SEA := Color(0.07, 0.16, 0.24)


static func box(color: Color, border := Color(0, 0, 0, 0), width := 0, radius := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static func label(text: String, size := 20, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4 if size >= 20 else 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func para(text: String, size := 18, color := Color.WHITE, width := 600.0) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


static func button(text: String, on_press: Callable, size := 22, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", box(Color(0.1, 0.22, 0.32), GOLD.darkened(0.3), 2))
	b.add_theme_stylebox_override("hover", box(Color(0.16, 0.32, 0.45), GOLD, 2))
	b.add_theme_stylebox_override("pressed", box(Color(0.25, 0.4, 0.5), GOLD, 2))
	b.add_theme_stylebox_override("disabled", box(Color(0.08, 0.1, 0.12), Color(0.3, 0.3, 0.3), 2))
	b.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	b.add_theme_color_override("font_hover_color", GOLD)
	b.disabled = not enabled
	b.pressed.connect(func(): Sfx.play("click"))
	b.pressed.connect(on_press)
	return b


static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func panel(color := Color(0.03, 0.08, 0.13, 0.92)) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(color, GOLD.darkened(0.4), 2, 10)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", s)
	return p


## A card for the belly: its tier's border, its archetype's glyph.
static func mini_card(card: Card) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(64, 86)
	p.add_theme_stylebox_override("panel", box(Color(0.05, 0.08, 0.14, 0.9), card.color(), 3))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var arch: Dictionary = Rules.ARCHETYPES[card.archetype]
	var g := label(String(arch["glyph"]), 30, arch["color"])
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(g)
	var t := label(String(arch["label"]) + ("*" if card.shiny else ""), 12, Color(1, 1, 1, 0.85))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	p.tooltip_text = describe(card)
	return p


## A full card: name, tier, archetype, what it does, modifiers.
static func card_panel(card: Card, width := 220.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 270)
	var s := box(Color(0.05, 0.08, 0.14, 0.95), card.color(), 4, 10)
	p.add_theme_stylebox_override("panel", s)
	var v := vbox(6)
	p.add_child(v)
	var tier_name: String = Rules.TIERS[card.tier]["name"]
	v.add_child(label(("SHINY " if card.shiny else "") + tier_name, 14, card.color()))
	v.add_child(para(card.title(), 22, Color.WHITE, width - 30))
	var arch: Dictionary = Rules.ARCHETYPES[card.archetype]
	v.add_child(label("%s  %s" % [arch["glyph"], arch["label"]], 20, arch["color"]))
	v.add_child(para(String(arch["does"]), 15, Color(0.85, 0.9, 1.0), width - 30))
	if card.mod != "":
		v.add_child(para(card.mod.to_upper() + ": " + String(Rules.MODS[card.mod]), 14, GOLD, width - 30))
	if not card.sewn.is_empty():
		var names := []
		for sp in card.sewn:
			names.append(String(FishDB.get_fish(sp).get("name", sp)))
		v.add_child(para("Sewn: " + ", ".join(names), 14, Color(0.9, 0.7, 1.0), width - 30))
	return p


static func describe(card: Card) -> String:
	var arch: Dictionary = Rules.ARCHETYPES[card.archetype]
	var s := "%s (%s %s)\n%s" % [card.title(), Rules.TIERS[card.tier]["name"], arch["label"], arch["does"]]
	if card.mod != "":
		s += "\n" + card.mod.to_upper()
	return s
