extends RefCounted
class_name Hands
## The slot's hands, judged on the cards that landed, and their odds from a
## spin pool. Pure logic: no nodes, no UI.

## The best hand in what landed: {"name", "mult", "members" (indices into
## landed), "cursed", "god"}.
static func evaluate(landed: Array) -> Dictionary:
	var n := landed.size()
	var wild_idx: Array[int] = []
	var crowns: Array[int] = []
	var by_arch := {}
	var by_species := {}
	var cursed := false
	for i in n:
		var c: Card = landed[i]
		if c.archetype == "crown":
			crowns.append(i)
		elif c.is_wild():
			wild_idx.append(i)
		elif not c.is_junk():
			if not by_arch.has(c.archetype):
				by_arch[c.archetype] = []
			by_arch[c.archetype].append(i)
			if not by_species.has(c.species):
				by_species[c.species] = []
			by_species[c.species].append(i)
		if c.archetype == "ghost_shark":
			cursed = true
	var options: Array[Dictionary] = []
	var wilds := wild_idx.size()
	if crowns.size() >= 3:
		options.append(_hand("THREE CROWNS", crowns, true))
	# Archetype groups, biggest first; wilds join the biggest.
	var groups: Array = by_arch.values()
	groups.sort_custom(func(a, b): return a.size() > b.size())
	var best: Array = groups[0].duplicate() if not groups.is_empty() else []
	var best_n := best.size() + wilds
	var with_wilds := best + wild_idx
	if best_n >= 5:
		options.append(_hand("FIVE", with_wilds))
	if best_n >= 4:
		options.append(_hand("FOUR", with_wilds))
	for members in by_species.values():
		if members.size() + wilds >= 3:
			options.append(_hand("TRIPLE", members + wild_idx))
	if best_n >= 3:
		options.append(_hand("THREE", with_wilds))
		if groups.size() >= 2 and groups[1].size() >= 2:
			options.append(_hand("FULL HOUSE", with_wilds + groups[1]))
	if groups.size() >= 2 and groups[0].size() >= 2 and groups[1].size() >= 2:
		options.append(_hand("TWO PAIRS", groups[0] + groups[1]))
	if best_n >= 2:
		options.append(_hand("PAIR", with_wilds))
	if options.is_empty():
		var all_fish := crowns.is_empty() and wilds == 0
		for c in landed:
			if (c as Card).is_junk():
				all_fish = false
		if all_fish and n >= 3 and by_arch.size() == n:
			options.append(_hand("CHAOS", range(n)))
		else:
			options.append(_hand("NOTHING", []))
	options.sort_custom(func(a, b): return a["mult"] > b["mult"])
	var hand: Dictionary = options[0]
	if cursed and hand["name"] != "NOTHING":
		hand["mult"] = hand["mult"] * 3.0
		hand["cursed"] = true
	return hand


static func _hand(name: String, members: Array, god := false) -> Dictionary:
	var unique: Array[int] = []
	for m in members:
		if not unique.has(int(m)):
			unique.append(int(m))
	return {"name": name, "mult": float(Rules.HANDS[name]), "members": unique, "cursed": false, "god": god}


## The pool as reel entries: a lucky card counts twice.
static func entries(pool: Array) -> Array:
	var out := []
	for c in pool:
		out.append(c)
		if (c as Card).mod == "lucky":
			out.append(c)
	return out


## The chance of each hand being the one paid, from a spin pool and a number
## of reels: {hand name: chance}. Exact (every outcome counted) when that's
## cheap; otherwise from 4000 seeded spins, with "exact" false.
static func odds(pool: Array, reels: int) -> Dictionary:
	var reel := entries(pool)
	if reel.is_empty():
		return {"exact": true, "hands": {}}
	# Group identical cards: same key, same hand.
	var groups := {}
	for c in reel:
		var k := (c as Card).key()
		if not groups.has(k):
			groups[k] = {"card": c, "w": 0}
		groups[k]["w"] += 1
	var kinds: Array = groups.values()
	var total := float(reel.size())
	var hands := {}
	var combos := int(pow(kinds.size(), reels))
	if combos <= 20000:
		var idx: Array[int] = []
		idx.resize(reels)
		idx.fill(0)
		for _i in combos:
			var landed := []
			var p := 1.0
			for r in reels:
				landed.append(kinds[idx[r]]["card"])
				p *= float(kinds[idx[r]]["w"]) / total
			var name: String = evaluate(landed)["name"]
			hands[name] = float(hands.get(name, 0.0)) + p
			for r in reels:
				idx[r] += 1
				if idx[r] < kinds.size():
					break
				idx[r] = 0
		return {"exact": true, "hands": hands}
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var samples := 4000
	for _i in samples:
		var landed := []
		for r in reels:
			landed.append(reel[rng.randi() % reel.size()])
		var name: String = evaluate(landed)["name"]
		hands[name] = float(hands.get(name, 0.0)) + 1.0 / samples
	return {"exact": false, "hands": hands}
