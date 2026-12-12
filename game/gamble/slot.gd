extends RefCounted
class_name Slot
## The Blowhole Slot: each reel lands on one card of the spin pool (the
## belly's cards and the Keepsakes), at random; a lucky card counts twice.
## Pure logic.

## Spin: {"landed": Array[Card], "hand": Dictionary, "effects": Array of
## {"card", "mult", "reel"}: what fires, a serpent's copies included}.
static func spin(pool: Array, reels: int, rng: RandomNumberGenerator, hand_bonus := 1.0) -> Dictionary:
	var reel := Hands.entries(pool)
	var landed := []
	for r in reels:
		if reel.is_empty():
			break
		landed.append(reel[rng.randi() % reel.size()])
	var hand := Hands.evaluate(landed)
	var effects := []
	for r in landed.size():
		var card: Card = landed[r]
		var mult := 1.0
		if r in hand["members"]:
			mult = float(hand["mult"]) * hand_bonus
		effects.append({"card": card, "mult": mult, "reel": r})
		if card.archetype == "serpent":
			for side in [r - 1, r + 1]:
				if side >= 0 and side < landed.size() and (landed[side] as Card).archetype != "serpent":
					effects.append({"card": landed[side], "mult": mult, "reel": r})
	return {"landed": landed, "hand": hand, "effects": effects}
