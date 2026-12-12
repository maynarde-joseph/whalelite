extends SceneTree
## The headless tests: godot --headless --script res://tests/run_tests.gd
## Exits 1 if any fails.

var failures := 0
var checks := 0


func _initialize() -> void:
	test_fish_table()
	test_hands()
	test_odds_match_spins()
	test_slot_serpent()
	test_maps()
	test_sewing()
	test_card_round_trip()
	test_scenes_load()
	print("%d checks, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL: ", what)


func fish_card(archetype: String, species := "") -> Card:
	var c := Card.new()
	c.archetype = archetype
	c.species = species if species != "" else archetype + "_x"
	return c


func test_fish_table() -> void:
	var all := FishDB.all()
	ok(all.size() >= 30, "fish table has the copied fish (%d)" % all.size())
	for sea in 4:
		ok(not FishDB.of(sea, "tuna").is_empty(), "sea %d has schools" % sea)
		ok(not FishDB.of(sea, "barracuda").is_empty(), "sea %d has barracuda" % sea)
	ok(not FishDB.get_fish("golden_snapper").is_empty(), "golden snapper")
	var mesh := FishDB.mesh_of("atechus_vafaslosus")
	ok(mesh.has("mesh") and mesh["mesh"] is Mesh, "fish mesh found")


func test_hands() -> void:
	var t := fish_card("tuna", "a")
	var t2 := fish_card("tuna", "b")
	var s := fish_card("shark", "c")
	var b := fish_card("barracuda", "d")
	var w := fish_card("whale", "e")
	ok(Hands.evaluate([t, t2, s])["name"] == "PAIR", "pair")
	ok(Hands.evaluate([t, t2, t2])["name"] == "THREE", "three of an archetype")
	ok(Hands.evaluate([t, t, t])["name"] == "TRIPLE", "triple of a species")
	ok(Hands.evaluate([t, s, b])["name"] == "CHAOS", "chaos")
	ok(Hands.evaluate([t, s, fish_card("barnacle")])["name"] == "NOTHING", "junk spoils chaos")
	var g := fish_card("golden_snapper", "golden_snapper")
	ok(Hands.evaluate([t, g, s])["name"] == "PAIR", "wild makes a pair")
	ok(Hands.evaluate([t, t, g])["name"] == "TRIPLE", "wild completes a triple")
	var c := Card.special("crown")
	ok(Hands.evaluate([c, c, c])["name"] == "THREE CROWNS", "three crowns")
	ok(Hands.evaluate([t, t2, s, s])["name"] == "TWO PAIRS", "two pairs")
	ok(Hands.evaluate([t, t2, t, s, s])["name"] == "FULL HOUSE", "full house")
	ok(Hands.evaluate([t, t2, fish_card("tuna", "f"), fish_card("tuna", "g")])["name"] == "FOUR", "four")
	ok(Hands.evaluate([t, t2, t2, t2, t2])["name"] == "FIVE", "five")
	var ghost := fish_card("ghost_shark", "ghost_shark")
	var cursed := Hands.evaluate([ghost, ghost, ghost])
	ok(cursed["cursed"] and cursed["mult"] == Rules.HANDS["TRIPLE"] * 3.0, "cursed triple pays x3")


func test_odds_match_spins() -> void:
	var pool := [fish_card("tuna", "a"), fish_card("tuna", "a"), fish_card("tuna", "b"),
		fish_card("shark", "c"), fish_card("whale", "e")]
	var lucky := fish_card("barracuda", "d")
	lucky.mod = "lucky"
	pool.append(lucky)
	for reels in [3, 4]:
		var shown := Hands.odds(pool, reels)
		ok(shown["exact"], "odds exact for small pools")
		var sum := 0.0
		for k in shown["hands"]:
			sum += shown["hands"][k]
		ok(absf(sum - 1.0) < 0.0001, "odds add up to 1")
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var counts := {}
		var n := 100000
		for i in n:
			var name: String = Slot.spin(pool, reels, rng)["hand"]["name"]
			counts[name] = int(counts.get(name, 0)) + 1
		for k in shown["hands"]:
			var seen := float(counts.get(k, 0)) / n
			ok(absf(seen - float(shown["hands"][k])) < 0.005,
				"%d reels: %s shown %.3f, rolled %.3f" % [reels, k, shown["hands"][k], seen])
	# (3/5)^3 from DESIGN.md: three tuna among five cards.
	var five := [fish_card("tuna", "a"), fish_card("tuna", "b"), fish_card("tuna", "c"),
		fish_card("shark", "d"), fish_card("whale", "e")]
	var o: Dictionary = Hands.odds(five, 3)["hands"]
	# THREE is 0.216 less the tuna triples (3 x 0.2^3).
	ok(absf(float(o.get("THREE", 0.0)) + 3 * 0.008 - 0.216) < 0.0001, "three tuna 21.6%")


func test_slot_serpent() -> void:
	var rng := RandomNumberGenerator.new()
	var serpent := fish_card("serpent", "s")
	var result := Slot.spin([serpent], 3, rng)
	ok(result["landed"].size() == 3, "three reels land")
	ok(result["hand"]["name"] == "TRIPLE", "three serpents")
	ok(result["effects"].size() == 3, "serpents don't copy serpents")


func test_maps() -> void:
	var bad := 0
	for s in 2000:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var broken := MapGen.check(MapGen.generate(rng))
		if not broken.is_empty():
			bad += 1
			if bad <= 5:
				print("  map %d breaks: %s" % [s, broken])
	ok(bad == 0, "2000 maps keep every rule (%d broke one)" % bad)
	var a := RandomNumberGenerator.new()
	a.seed = 99
	var b := RandomNumberGenerator.new()
	b.seed = 99
	ok(str(MapGen.generate(a)) == str(MapGen.generate(b)), "the same seed gives the same map")


func test_sewing() -> void:
	var plain := fish_card("tuna")
	var once := fish_card("tuna")
	once.sewn.append("x")
	ok(is_equal_approx(Rules.sew_chance(plain, plain), 0.7), "sew 70%")
	ok(is_equal_approx(Rules.sew_chance(once, plain), 0.5), "sew 50%")
	var thrice := fish_card("tuna")
	thrice.sewn.assign(["x", "y", "z"])
	ok(is_equal_approx(Rules.sew_chance(thrice, plain), 0.1), "sew 10%")
	ok(Rules.sew_chance(thrice, once) == 0.0, "sew never")


func test_card_round_trip() -> void:
	var c := Card.of_fish(FishDB.get_fish("golden_snapper"), true)
	c.sewn.append("abc")
	var back := Card.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	ok(back.key() == c.key(), "a card survives the save")
	ok(c.mod == "gold", "golden snapper's card is gold")


func test_scenes_load() -> void:
	for path in ["res://game/main.tscn", "res://game/sea/fish_models/whale.tscn"]:
		ok(load(path) != null, "loads " + path)
	for script in ["res://game/main.gd", "res://game/fight/fight.gd", "res://game/ui/screens.gd"]:
		if ResourceLoader.exists(script):
			ok(load(script) != null, "compiles " + script)
