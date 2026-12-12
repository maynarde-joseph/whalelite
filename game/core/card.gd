extends RefCounted
class_name Card
## A card: a fish (or a Crown, a Barnacle, a Hook or Dynamite), its tier, and
## what's been done to it.

## The fish's id in the fish table; for a card that isn't a fish, its kind.
var species := ""
var archetype := ""
var tier := 0
var shiny := false
## "", "gold", "glass", "lucky" or "stone".
var mod := ""
## Species sewn onto it (each adds its effect).
var sewn: Array[String] = []


static func of_fish(fish: Dictionary, shiny_card := false) -> Card:
	var card := Card.new()
	card.species = fish["id"]
	card.archetype = fish["archetype"]
	card.tier = fish["tier"]
	card.shiny = shiny_card
	if card.archetype == "golden_snapper":
		card.mod = "gold"
	return card


static func special(kind: String) -> Card:
	var card := Card.new()
	card.species = kind
	card.archetype = kind
	card.tier = 2 if kind == "crown" else 0
	return card


func is_fish() -> bool:
	return not (archetype in Rules.JUNK or archetype == "crown")


func is_wild() -> bool:
	return archetype == "golden_snapper"


func is_junk() -> bool:
	return archetype in Rules.JUNK


func title() -> String:
	if not is_fish():
		return String(Rules.ARCHETYPES[archetype]["label"])
	var fish := FishDB.get_fish(species)
	return String(fish.get("name", species))


func color() -> Color:
	return Rules.TIERS[tier]["color"]


func sink_speed() -> float:
	var speed: float = Rules.TIERS[tier]["sink"]
	return speed * (2.0 if mod == "gold" else 1.0)


## How hard its effect works: its tier, gold, shiny, glass.
func power() -> float:
	var p: float = Rules.TIERS[tier]["mult"]
	if mod == "gold":
		p *= 2.0
	if mod == "glass":
		p *= 3.0
	if shiny:
		p *= 2.0
	return p


## The model it's drawn with.
func model() -> String:
	if is_fish():
		return String(FishDB.get_fish(species).get("model", ""))
	return ""


## Same species, archetype and the rest, for grouping odds.
func key() -> String:
	return "%s|%s|%d|%s|%s|%s" % [species, archetype, tier, shiny, mod, ",".join(sewn)]


func copy() -> Card:
	return Card.from_dict(to_dict())


func to_dict() -> Dictionary:
	return {"species": species, "archetype": archetype, "tier": tier, "shiny": shiny,
		"mod": mod, "sewn": Array(sewn)}


static func from_dict(d: Dictionary) -> Card:
	var card := Card.new()
	card.species = d.get("species", "")
	card.archetype = d.get("archetype", "")
	card.tier = int(d.get("tier", 0))
	card.shiny = bool(d.get("shiny", false))
	card.mod = d.get("mod", "")
	for s in d.get("sewn", []):
		card.sewn.append(String(s))
	return card
