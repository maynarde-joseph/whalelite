extends Node
## The run in progress (autoload Run): the sea, its map and where you are on
## it, health, pearls, the belly, Keepsakes, relics, mutations, the Deep
## Pile. Random numbers come from named streams seeded from the run's seed,
## so the same seed gives the same run and a choice in one stream never
## shifts another.

const PATH := "user://whalelite_run.json"
const STREAMS := ["map", "drops", "slot", "shop", "events", "fight", "wheel", "table"]

var active := false
var seed_value := 0
var daily := false
var whale_id := "crowned"
var sea := 0
var map: Dictionary = {}
## Where you are: the row (-1 above the first) and lane of the last node played.
var row := -1
var lane := -1
var hp := 100.0
var pearls := 0
var keepsakes: Array[Card] = []
var belly: Array[Card] = []
var deep_pile: Array[Card] = []
var relics: Array[String] = []
var mutations := {}
var xp := 0.0
var level := 0
var pending_levels := 0
var chum := ""
var packs_opened := 0
var banked := 0
var bet_refunded := false
var stats := {"fish": 0, "spins": 0, "best_hand": "", "nodes": 0}
var _rngs := {}


## A new run. A Daily Dive takes its seed from the date.
func start(is_daily := false) -> void:
	active = true
	daily = is_daily
	seed_value = hash(Meta.today()) if daily else randi()
	whale_id = Meta.whale if not daily else "crowned"
	_seed_streams()
	sea = 0
	hp = 0.0
	pearls = 0
	keepsakes.clear()
	belly.clear()
	relics.clear()
	mutations.clear()
	xp = 0.0
	level = 0
	pending_levels = 0
	chum = ""
	packs_opened = 0
	banked = 0
	stats = {"fish": 0, "spins": 0, "best_hand": "", "nodes": 0}
	hp = max_hp()
	# The starting Keepsakes: two of the first sea's school fish.
	var schools := FishDB.of(0, "tuna")
	for i in 2:
		if not schools.is_empty():
			keepsakes.append(Card.of_fish(schools[rng("drops").randi() % schools.size()]))
	Meta.runs += 1
	Meta.save()
	enter_sea(0)


func _seed_streams() -> void:
	_rngs.clear()
	for name in STREAMS:
		var r := RandomNumberGenerator.new()
		r.seed = hash("%d:%s" % [seed_value, name])
		_rngs[name] = r


func rng(stream: String) -> RandomNumberGenerator:
	return _rngs[stream]


func enter_sea(n: int) -> void:
	sea = n
	map = MapGen.generate(rng("map"))
	row = -1
	lane = -1
	deep_pile.clear()
	bet_refunded = false
	if has("crown_shard"):
		belly.append(Card.special("crown"))
	Meta.best_sea = maxi(Meta.best_sea, n)
	save_run()


## The nodes you can go to next (Dictionaries from the map), or [] when the
## next is the boss.
func reachable() -> Array:
	var rows: Array = map["rows"]
	if row < 0:
		return rows[0].values()
	if row >= rows.size() - 1:
		return []
	var found := []
	for to in rows[row][lane]["next"]:
		found.append(rows[row + 1][to])
	return found


func move_to(node: Dictionary) -> void:
	row = node["row"]
	lane = node["lane"]
	stats["nodes"] = int(stats["nodes"]) + 1
	if has("pearl_oyster"):
		pearls += mini(25, int(pearls * 0.1))


func sea_info() -> Dictionary:
	return Rules.SEAS[sea]


# --- The whale's numbers, with its species, the Temple, mutations, relics.

func whale_info() -> Dictionary:
	return Rules.whale(whale_id)


func m(id: String) -> int:
	return int(mutations.get(id, 0))


func has(relic_id: String) -> bool:
	return relic_id in relics


func max_hp() -> float:
	var v: float = Rules.WHALE["hp"] + float(whale_info()["hp"]) + 15.0 * Meta.level("blubber") + 20.0 * m("hp")
	if has("glass_heart"):
		v -= 15.0
	return maxf(20.0, v)


func max_air() -> float:
	return Rules.WHALE["air"] + 25.0 * Meta.level("lungs") + 25.0 * m("lungs")


func belly_size() -> int:
	return int(Rules.WHALE["belly"]) + int(whale_info()["belly"]) + Meta.level("belly") + m("belly") + (2 if has("second_stomach") else 0)


func reels() -> int:
	return mini(Rules.MAX_REELS, int(Rules.WHALE["reels"]) + int(whale_info()["reels"]) + m("reel"))


func keepsake_slots() -> int:
	return int(Rules.WHALE["keepsakes"]) + Meta.level("keepsake") + (1 if has("keepsake_box") else 0)


func beam_dps() -> float:
	return Rules.WHALE["beam_dps"] * float(whale_info()["beam"]) * (1.0 + 0.25 * m("beam_dps")) * (1.0 + 0.6 * sea)


func beam_width() -> float:
	return Rules.WHALE["beam_width"] * (1.0 + 0.3 * m("beam_width"))


func beam_air() -> float:
	return Rules.WHALE["beam_air"] * pow(0.85, m("lungs"))


func orbs() -> int:
	return int(Rules.WHALE["orbs"]) + m("orbs")


func orb_damage() -> float:
	return Rules.WHALE["orb_damage"] * (1.0 + 0.35 * m("orb_damage")) * (1.0 + 0.6 * sea)


func surge_cooldown() -> float:
	return Rules.WHALE["surge_cooldown"] * pow(0.7, m("surge"))


func pull_range() -> float:
	return 8.0 * m("pull") + (10.0 if has("magnet_jaw") else 0.0)


func shiny_one_in() -> int:
	return Rules.SHINY_ONE_IN / (2 if has("lucky_remora") else 1)


func hand_bonus() -> float:
	return 1.5 if has("glass_heart") else 1.0


func spin_pool() -> Array:
	var pool := []
	pool.append_array(belly)
	pool.append_array(keepsakes)
	return pool


# --- Growing.

func add_xp(amount: float) -> void:
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		pending_levels += 1


func xp_needed() -> float:
	return Rules.XP_BASE + Rules.XP_STEP * level


func add_mutation(id: String) -> void:
	mutations[id] = m(id) + 1
	if id == "hp":
		hp = minf(max_hp(), hp + 20.0)


func add_relic(id: String) -> void:
	if not relics.has(id):
		relics.append(id)
	if id == "glass_heart":
		hp = minf(hp, max_hp())


## Relics not yet owned, shuffled by a stream.
func relic_choices(count: int, stream: String) -> Array:
	var left := []
	for r in Rules.RELICS:
		if not has(r["id"]):
			left.append(r["id"])
	var r := rng(stream)
	for i in range(left.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = left[i]
		left[i] = left[j]
		left[j] = t
	return left.slice(0, count)


## Mutations to choose from on a level up.
func mutation_choices(count: int) -> Array:
	var left := []
	for each in Rules.MUTATIONS:
		if each["id"] == "reel" and reels() >= Rules.MAX_REELS:
			continue
		left.append(each["id"])
	var r := rng("events")
	var out := []
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(r.randi() % left.size()))
	return out


## A random card from this sea's fish (or any sea's), its tier by pack odds,
## at least min_tier.
func random_card(stream: String, min_tier := 0, any_sea := false) -> Card:
	var r := rng(stream)
	var roll := r.randi_range(1, 100)
	var tier := 0
	var acc := 0
	for i in Rules.PACK_ODDS.size():
		acc += int(Rules.PACK_ODDS[i])
		if roll <= acc:
			tier = i
			break
	tier = maxi(tier, min_tier)
	var pool := FishDB.pool(-1 if any_sea else sea)
	var best: Array = []
	# The closest tier that has fish: this tier, then down, then up.
	for t in [tier, tier - 1, tier - 2, tier - 3, tier + 1]:
		best = pool.filter(func(f): return f["tier"] == t)
		if not best.is_empty():
			break
	if best.is_empty():
		best = pool
	var fish: Dictionary = best[r.randi() % best.size()]
	return Card.of_fish(fish, r.randi() % shiny_one_in() == 0)


## Open a pack: three cards; every PACK_PITY-th is RARE or better.
func open_pack() -> Array:
	packs_opened += 1
	var cards := []
	var pity := packs_opened % Rules.PACK_PITY == 0
	for i in 3:
		cards.append(random_card("shop", 2 if (pity and i == 0) else 0, false))
	return cards


## Sew added onto base: true if it held. Torn, added is destroyed either way.
func sew(base: Card, added: Card) -> bool:
	var ok := rng("events").randf() < Rules.sew_chance(base, added)
	keepsakes.erase(added)
	if ok:
		base.sewn.append(added.species)
		for s in added.sewn:
			base.sewn.append(s)
	return ok


func add_keepsake(card: Card) -> bool:
	if keepsakes.size() >= keepsake_slots():
		return false
	keepsakes.append(card)
	Meta.note_card(card)
	return true


## Bank pearls at this sea's rate: the Tribute it made.
func bank(amount: int, rate := -1.0) -> int:
	amount = clampi(amount, 0, pearls)
	if rate < 0.0:
		rate = float(sea_info()["bank_rate"])
	var t := int(round(amount * rate))
	pearls -= amount
	banked += t
	Meta.tribute += t
	Meta.save()
	save_run()
	return t


## The run is over (dead, turned away, banked out or won).
func end(won := false) -> void:
	active = false
	if won:
		Meta.wins += 1
	if daily:
		Meta.daily_done = Meta.today()
	Meta.save()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


# --- Saving at every node.

func save_run() -> void:
	if not active:
		return
	var streams := {}
	for name in _rngs:
		streams[name] = str((_rngs[name] as RandomNumberGenerator).state)
	var data := {"version": 1, "seed": seed_value, "daily": daily, "whale": whale_id, "sea": sea,
		"map": _map_to_json(), "row": row, "lane": lane, "hp": hp, "pearls": pearls,
		"keepsakes": keepsakes.map(func(c): return c.to_dict()),
		"belly": belly.map(func(c): return c.to_dict()),
		"deep_pile": deep_pile.map(func(c): return c.to_dict()),
		"relics": Array(relics), "mutations": mutations, "xp": xp, "level": level,
		"pending_levels": pending_levels, "chum": chum, "packs": packs_opened,
		"banked": banked, "bet_refunded": bet_refunded, "stats": stats, "streams": streams}
	Meta.write_json(PATH, data)


func has_saved_run() -> bool:
	return FileAccess.file_exists(PATH)


func load_run() -> bool:
	var d := Meta.read_json(PATH)
	if d.is_empty():
		return false
	seed_value = int(d["seed"])
	_seed_streams()
	for name in d.get("streams", {}):
		if _rngs.has(name):
			(_rngs[name] as RandomNumberGenerator).state = int(String(d["streams"][name]))
	daily = d.get("daily", false)
	whale_id = d.get("whale", "crowned")
	sea = int(d["sea"])
	map = _map_from_json(d["map"])
	row = int(d["row"])
	lane = int(d["lane"])
	hp = float(d["hp"])
	pearls = int(d["pearls"])
	keepsakes.clear()
	for c in d["keepsakes"]:
		keepsakes.append(Card.from_dict(c))
	belly.clear()
	for c in d["belly"]:
		belly.append(Card.from_dict(c))
	deep_pile.clear()
	for c in d["deep_pile"]:
		deep_pile.append(Card.from_dict(c))
	relics.clear()
	for r in d["relics"]:
		relics.append(String(r))
	mutations = d["mutations"]
	xp = float(d["xp"])
	level = int(d["level"])
	pending_levels = int(d.get("pending_levels", 0))
	chum = d.get("chum", "")
	packs_opened = int(d.get("packs", 0))
	banked = int(d.get("banked", 0))
	bet_refunded = bool(d.get("bet_refunded", false))
	stats = d.get("stats", stats)
	active = true
	return true


func _map_to_json() -> Dictionary:
	var rows := []
	for r in map["rows"]:
		var out := {}
		for lane_key in r:
			out[str(lane_key)] = r[lane_key]
		rows.append(out)
	return {"rows": rows}


static func _map_from_json(data: Dictionary) -> Dictionary:
	var rows := []
	for r in data["rows"]:
		var out := {}
		for lane_key in r:
			var node: Dictionary = r[lane_key]
			var next: Array = []
			for to in node["next"]:
				next.append(int(to))
			out[int(lane_key)] = {"row": int(node["row"]), "lane": int(node["lane"]),
				"kind": String(node["kind"]), "next": next}
		rows.append(out)
	return {"rows": rows}
