extends Control
class_name MapView
## A sea's dive chart: the surface at the top, the boss at the bottom,
## currents between the nodes. Nodes you can reach next are buttons.

signal chosen(node: Dictionary)
signal boss_chosen

const ROW_GAP := 92.0
const LANE_GAP := 150.0
const TOP := 70.0


func _ready() -> void:
	custom_minimum_size = Vector2(LANE_GAP * Rules.MAP_LANES + 60, TOP + ROW_GAP * (Rules.MAP_ROWS + 1) + 60)
	var reach := Run.reachable()
	var rows: Array = Run.map["rows"]
	for r in rows.size():
		for lane in rows[r]:
			var node: Dictionary = rows[r][lane]
			var info: Dictionary = Rules.NODE_INFO[node["kind"]]
			var can := false
			for n in reach:
				if n["row"] == r and n["lane"] == lane:
					can = true
			var visited: bool = r < Run.row or (r == Run.row and lane == Run.lane)
			var b := Button.new()
			b.text = String(info["glyph"])
			b.tooltip_text = String(info["name"])
			b.add_theme_font_size_override("font_size", 26)
			var col: Color = info["color"]
			var bg := col.darkened(0.6) if can else Color(0.05, 0.09, 0.13)
			b.add_theme_stylebox_override("normal", UI.box(bg, col if can else col.darkened(0.5), 3, 28))
			b.add_theme_stylebox_override("hover", UI.box(col.darkened(0.3), Color.WHITE, 3, 28))
			b.add_theme_stylebox_override("disabled", UI.box(bg, col.darkened(0.55), 2, 28))
			b.add_theme_color_override("font_color", col)
			b.add_theme_color_override("font_disabled_color", col.darkened(0.4))
			if r == Run.row and lane == Run.lane:
				b.add_theme_stylebox_override("disabled", UI.box(Color(0.3, 0.25, 0.1), UI.GOLD, 4, 28))
			b.size = Vector2(56, 56)
			b.position = _pos(r, lane) - b.size / 2.0
			b.disabled = not can
			b.pressed.connect(func(): chosen.emit(node))
			add_child(b)
			if can:
				var lbl := UI.label(String(info["name"]), 13, col)
				lbl.position = _pos(r, lane) + Vector2(-50, 30)
				lbl.size = Vector2(100, 20)
				lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				add_child(lbl)
			b.modulate = Color(1, 1, 1, 0.55) if visited and not (r == Run.row and lane == Run.lane) else Color.WHITE
	var boss := Button.new()
	boss.text = "BOSS: " + String(Rules.BOSSES[Run.sea]["name"])
	boss.add_theme_font_size_override("font_size", 22)
	var at_bottom := Run.row == rows.size() - 1
	boss.add_theme_stylebox_override("normal", UI.box(Color(0.35, 0.05, 0.08), Color(1, 0.3, 0.3), 3, 12))
	boss.add_theme_stylebox_override("hover", UI.box(Color(0.5, 0.1, 0.12), Color.WHITE, 3, 12))
	boss.add_theme_stylebox_override("disabled", UI.box(Color(0.12, 0.04, 0.05), Color(0.5, 0.2, 0.2), 2, 12))
	boss.disabled = not at_bottom
	boss.size = Vector2(320, 54)
	boss.position = Vector2(LANE_GAP * (Rules.MAP_LANES - 1) * 0.5 + 30 - 160 + 30, TOP + ROW_GAP * Rules.MAP_ROWS + 10)
	boss.pressed.connect(func(): boss_chosen.emit())
	add_child(boss)


func _pos(r: int, lane: int) -> Vector2:
	return Vector2(60 + lane * LANE_GAP, TOP + r * ROW_GAP)


func _draw() -> void:
	var rows: Array = Run.map["rows"]
	draw_string(get_theme_default_font(), Vector2(20, 30), "SURFACE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.9, 1.0, 0.6))
	var boss_at := Vector2(LANE_GAP * (Rules.MAP_LANES - 1) * 0.5 + 60, TOP + ROW_GAP * Rules.MAP_ROWS + 10)
	for r in rows.size():
		for lane in rows[r]:
			var node: Dictionary = rows[r][lane]
			var from := _pos(r, lane)
			var targets: Array = []
			if r == rows.size() - 1:
				targets.append(boss_at)
			else:
				for to in node["next"]:
					targets.append(_pos(r + 1, to))
			for t in targets:
				var on_path: bool = r < Run.row
				var col := Color(0.5, 0.8, 1.0, 0.25 if not on_path else 0.12)
				if r == Run.row and lane == Run.lane:
					col = Color(1.0, 0.85, 0.4, 0.8)
				if Run.row < 0 and r == 0:
					col = Color(0.5, 0.8, 1.0, 0.4)
				_wavy(from, t, col)
	if Run.row < 0:
		for lane in rows[0]:
			_wavy(Vector2(_pos(0, lane).x, 20), _pos(0, lane), Color(1.0, 0.85, 0.4, 0.6))


func _wavy(a: Vector2, b: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	var n := 14
	var side := (b - a).orthogonal().normalized()
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(b, t) + side * sin(t * PI * 3.0) * 4.0)
	draw_polyline(pts, col, 3.0, true)
