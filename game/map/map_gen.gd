extends RefCounted
class_name MapGen
## A sea's dive chart (DESIGN.md, The dive chart): rows of nodes, lanes
## across, paths down that never cross, kinds by rule and by weight. Pure
## logic, from a seeded RNG.
##
## The map: {"rows": Array (one per row) of Dictionary lane -> node}, a node
## {"row", "lane", "kind", "next": Array[int] (lanes in the row below)}. The
## boss is below the last row, reached from every node in it.

const FIXED := {0: "feed", 2: "wreck", 5: "shrine"}


static func generate(rng: RandomNumberGenerator) -> Dictionary:
	var rows: Array = []
	for r in Rules.MAP_ROWS:
		rows.append({})
	var edges := {}  # "r:a" -> Array[int]
	var starts: Array[int] = []
	for p in Rules.MAP_PATHS:
		var lane := rng.randi_range(0, Rules.MAP_LANES - 1)
		if p == 1:
			while starts.size() > 0 and lane == starts[0]:
				lane = rng.randi_range(0, Rules.MAP_LANES - 1)
		starts.append(lane)
		for r in Rules.MAP_ROWS:
			if not rows[r].has(lane):
				rows[r][lane] = {"row": r, "lane": lane, "kind": "", "next": []}
			if r == Rules.MAP_ROWS - 1:
				break
			var options: Array[int] = []
			for step in [-1, 0, 1]:
				var to: int = lane + step
				if to < 0 or to >= Rules.MAP_LANES:
					continue
				if _crosses(edges, r, lane, to):
					continue
				options.append(to)
			var next: int = options[rng.randi() % options.size()]
			var key := "%d:%d" % [r, lane]
			if not edges.has(key):
				edges[key] = []
			if not edges[key].has(next):
				edges[key].append(next)
				rows[r][lane]["next"].append(next)
			lane = next
	for r in Rules.MAP_ROWS:
		for lane in rows[r]:
			rows[r][lane]["next"].sort()
	_assign_kinds(rows, rng)
	return {"rows": rows}


## Would an edge from (r, a) to (r+1, b) cross one already drawn?
static func _crosses(edges: Dictionary, r: int, a: int, b: int) -> bool:
	for other in Rules.MAP_LANES:
		var key := "%d:%d" % [r, other]
		if not edges.has(key):
			continue
		for to in edges[key]:
			if (other < a and to > b) or (other > a and to < b):
				return true
	return false


static func parents(rows: Array, r: int, lane: int) -> Array:
	var found := []
	if r == 0:
		return found
	for other in rows[r - 1]:
		if lane in rows[r - 1][other]["next"]:
			found.append(rows[r - 1][other])
	return found


static func _assign_kinds(rows: Array, rng: RandomNumberGenerator) -> void:
	for r in Rules.MAP_ROWS:
		var lanes: Array = rows[r].keys()
		lanes.sort()
		for lane in lanes:
			var node: Dictionary = rows[r][lane]
			if FIXED.has(r):
				node["kind"] = FIXED[r]
				continue
			for _try in 40:
				var kind := _weighted(rng)
				if _allowed(rows, node, kind):
					node["kind"] = kind
					break
			if node["kind"] == "":
				for kind in Rules.NODE_WEIGHTS:
					if _allowed(rows, node, kind):
						node["kind"] = kind
						break
			if node["kind"] == "":
				node["kind"] = "feed"


static func _allowed(rows: Array, node: Dictionary, kind: String) -> bool:
	var r: int = node["row"]
	if kind == "casino" and r < 1:
		return false
	if kind == "den" and r < 3:
		return false
	for parent in parents(rows, r, node["lane"]):
		if kind in ["casino", "shrine"] and parent["kind"] == kind:
			return false
		# Where a path splits, the nodes below differ.
		if parent["next"].size() >= 2:
			for sibling_lane in parent["next"]:
				if sibling_lane == node["lane"]:
					continue
				var sibling: Dictionary = rows[r].get(sibling_lane, {})
				if sibling.get("kind", "") == kind:
					return false
	return true


static func _weighted(rng: RandomNumberGenerator) -> String:
	var total := 0
	for k in Rules.NODE_WEIGHTS:
		total += int(Rules.NODE_WEIGHTS[k])
	var pick := rng.randi_range(1, total)
	for k in Rules.NODE_WEIGHTS:
		pick -= int(Rules.NODE_WEIGHTS[k])
		if pick <= 0:
			return k
	return "feed"


## Every rule a map must keep; the list of what it breaks (empty: none).
static func check(map: Dictionary) -> Array[String]:
	var broken: Array[String] = []
	var rows: Array = map["rows"]
	if rows.size() != Rules.MAP_ROWS:
		broken.append("rows")
	for r in rows.size():
		for lane in rows[r]:
			var node: Dictionary = rows[r][lane]
			if FIXED.has(r) and node["kind"] != FIXED[r]:
				broken.append("row %d fixed" % r)
			if node["kind"] == "casino" and r < 1:
				broken.append("early casino")
			if node["kind"] == "den" and r < 3:
				broken.append("early den")
			if r > 0 and parents(rows, r, lane).is_empty():
				broken.append("unreachable %d:%d" % [r, lane])
			if r < rows.size() - 1 and node["next"].is_empty():
				broken.append("dead end %d:%d" % [r, lane])
			for parent in parents(rows, r, lane):
				if node["kind"] in ["casino", "shrine"] and parent["kind"] == node["kind"]:
					broken.append("two %s in a row" % node["kind"])
			for to in node["next"]:
				if abs(int(to) - int(lane)) > 1:
					broken.append("jump")
				if r + 1 < rows.size() and not rows[r + 1].has(to):
					broken.append("edge to nothing")
			if node["next"].size() >= 2 and r + 1 < rows.size() and not FIXED.has(r + 1):
				var kinds := {}
				for to in node["next"]:
					kinds[rows[r + 1][to]["kind"]] = true
				if kinds.size() < node["next"].size():
					broken.append("split same %d:%d" % [r, lane])
		if r < rows.size() - 1:
			for a in rows[r]:
				for b in rows[r]:
					if a >= b:
						continue
					for ta in rows[r][a]["next"]:
						for tb in rows[r][b]["next"]:
							if ta > tb:
								broken.append("crossing at row %d" % r)
	return broken
