extends RefCounted
class_name Rules
## Every number the game is tuned by, in one place. DESIGN.md says what they
## mean; change them here.

## The four seas, top to bottom: their name, the fish_table.csv region their
## fish come from, how deep the water is (m), the fog's colour, the sand's,
## the Tithe at the boss's gate, the rate pearls bank at.
const SEAS: Array[Dictionary] = [
	{"name": "Coral Shallows", "region": "coral", "depth": 45.0, "fog": Color(0.16, 0.42, 0.52),
		"sand": Color(0.78, 0.66, 0.5), "tithe": 250, "bank_rate": 1.0},
	{"name": "Kelp Rocks", "region": "rocky", "depth": 70.0, "fog": Color(0.1, 0.3, 0.3),
		"sand": Color(0.45, 0.42, 0.36), "tithe": 600, "bank_rate": 1.5},
	{"name": "Ice Trench", "region": "ice", "depth": 100.0, "fog": Color(0.12, 0.22, 0.38),
		"sand": Color(0.72, 0.8, 0.86), "tithe": 1300, "bank_rate": 2.0},
	{"name": "Ash Abyss", "region": "volcanic", "depth": 130.0, "fog": Color(0.12, 0.1, 0.13),
		"sand": Color(0.22, 0.2, 0.2), "tithe": 2800, "bank_rate": 3.0},
]
## Taking the crown back banks at this rate.
const CROWN_RATE := 5.0
## How far the arena reaches from its middle (m).
const ARENA_RADIUS := 110.0

## Card tiers by the fish's value: name, colour, the least value, how fast it
## sinks (m/s), how much it multiplies an effect.
const TIERS: Array[Dictionary] = [
	{"name": "COMMON", "color": Color("#c08a55"), "from": 0, "sink": 2.0, "mult": 1.0},
	{"name": "UNCOMMON", "color": Color("#b7c3cf"), "from": 40, "sink": 2.5, "mult": 1.5},
	{"name": "RARE", "color": Color("#f0c23b"), "from": 120, "sink": 3.5, "mult": 2.25},
	{"name": "LEGEND", "color": Color("#b07cff"), "from": 400, "sink": 5.0, "mult": 3.5},
]
## A card lies on the seabed this long (s) before it's lost to the Deep Pile.
const SEABED_TIME := 6.0
## Shiny cards: one in this many.
const SHINY_ONE_IN := 10
## A school fish drops its card one time in this many; predators always.
const SCHOOL_DROP_ONE_IN := 12

## What each archetype (fish_table.csv's scene column) does when it lands.
const ARCHETYPES := {
	"tuna": {"label": "School", "glyph": "S", "color": Color("#6fc3df"),
		"does": "+2 pearls, +1 per other School landed; a swarm of darts"},
	"barracuda": {"label": "Strike", "glyph": "B", "color": Color("#e07a5f"),
		"does": "Fires water darts at the nearest enemies"},
	"flying_fish": {"label": "Lure", "glyph": "F", "color": Color("#81b29a"),
		"does": "Pulls every sinking card in 60 m to you"},
	"shark": {"label": "Summon", "glyph": "K", "color": Color("#9aa5b1"),
		"does": "An ally shark for 10 s"},
	"serpent": {"label": "Chain", "glyph": "N", "color": Color("#c77dff"),
		"does": "Copies the reels either side of it"},
	"whale": {"label": "Song", "glyph": "W", "color": Color("#4ea8de"),
		"does": "Heals 15 and refills 35 air"},
	"golden_snapper": {"label": "Wild", "glyph": "G", "color": Color("#ffd166"),
		"does": "Counts as any archetype; +10 pearls"},
	"ghost_shark": {"label": "Cursed", "glyph": "X", "color": Color("#f4f1de"),
		"does": "Its hand pays x3, then a random Keepsake is destroyed"},
	"crown": {"label": "Crown", "glyph": "C", "color": Color("#ffd700"),
		"does": "Three Crowns: Fish God Mode"},
	"barnacle": {"label": "Barnacle", "glyph": "-", "color": Color("#5c5c5c"),
		"does": "Nothing"},
	"hook": {"label": "Hook", "glyph": "H", "color": Color("#8d99ae"),
		"does": "5 damage to you"},
	"dynamite": {"label": "Dynamite", "glyph": "D", "color": Color("#d62828"),
		"does": "Blows up on you or the fish, 50/50"},
}
## Archetypes that never make a hand.
const JUNK := ["barnacle", "hook", "dynamite"]

## Hands: name, what it pays (x), and what it needs (see Hands.evaluate).
const HANDS := {
	"FIVE": 12.0, "TRIPLE": 10.0, "FOUR": 6.0, "FULL HOUSE": 5.0, "THREE": 3.0,
	"THREE CROWNS": 3.0, "TWO PAIRS": 2.0, "PAIR": 1.5, "CHAOS": 1.0, "NOTHING": 1.0,
}
const MAX_REELS := 5

## Card modifiers.
const MODS := {
	"gold": "Worth x2; sinks twice as fast",
	"glass": "x3 effect; breaks after it lands",
	"lucky": "Counts twice on a reel",
	"stone": "No effect; 25 pearls",
}

## Sewing (flew's odds): 70% with no stitches, 20 less a stitch.
const SEW_CHANCE := 0.7
const SEW_LESS := 0.2

## Packs: tier odds (COMMON, UNCOMMON, RARE, LEGEND), the price, every Nth
## pack RARE or better.
const PACK_ODDS := [60, 28, 10, 2]
const PACK_PRICE := 30
const PACK_PITY := 5

## Shop prices.
const PRICES := {"gold": 40, "lucky": 40, "glass": 30, "chum": 15, "heal": 25, "relic_min": 90, "relic_max": 130}
## The wheel's paid re-spins.
const WHEEL_RESPINS := [20, 40, 80]

## The whale's base numbers.
const WHALE := {
	"hp": 100.0, "air": 100.0, "speed": 18.0, "surge_speed": 55.0, "surge_time": 0.28,
	"surge_cooldown": 1.4, "beam_dps": 45.0, "beam_width": 1.6, "beam_range": 70.0,
	"beam_air": 14.0, "air_drain": 0.8, "air_refill": 45.0, "orb_damage": 60.0,
	"orbs": 3, "pickup": 6.0, "pull": 0.0, "belly": 5, "reels": 3, "keepsakes": 3,
	"slap_damage": 40.0, "length": 20.0,
}

## Mutations, picked on a level up: id, name, what it does.
const MUTATIONS: Array[Dictionary] = [
	{"id": "beam_dps", "name": "Pressure Jet", "text": "Beam damage +25%"},
	{"id": "beam_width", "name": "Wide Mouth", "text": "Beam width +30%"},
	{"id": "lungs", "name": "Deep Lungs", "text": "Air +25; the beam uses 15% less"},
	{"id": "orbs", "name": "Fourth Circle", "text": "+1 water orb"},
	{"id": "orb_damage", "name": "Heavy Water", "text": "Orb damage +35%"},
	{"id": "surge", "name": "Strong Fluke", "text": "Surge cooldown -30%"},
	{"id": "pull", "name": "Baleen Comb", "text": "Pull cards from 8 m further"},
	{"id": "float", "name": "Bubble Skin", "text": "Cards near you sink 25% slower"},
	{"id": "belly", "name": "Second Stomach", "text": "Belly +1"},
	{"id": "hp", "name": "Thick Blubber", "text": "Max health +20, healed"},
	{"id": "feed", "name": "Glutton", "text": "Heal 1 per 10 fish eaten"},
	{"id": "reel", "name": "Fifth Eye", "text": "+1 reel (up to 5)"},
]

## Relics, the Crown Jewels: id, name, what it does.
const RELICS: Array[Dictionary] = [
	{"id": "loaded_die", "name": "Loaded Die", "text": "Your first lost bet each sea is refunded"},
	{"id": "lucky_remora", "name": "Lucky Remora", "text": "Shiny cards twice as often"},
	{"id": "bubble_net", "name": "Bubble Net", "text": "Cards within 15 m sink at half speed"},
	{"id": "second_stomach", "name": "Second Stomach", "text": "Belly +2"},
	{"id": "keepsake_box", "name": "Keepsake Box", "text": "+1 Keepsake slot"},
	{"id": "house_edge", "name": "House Edge", "text": "Bets pay +1x; a lost bet costs double"},
	{"id": "golden_baleen", "name": "Golden Baleen", "text": "+1 pearl per school fish eaten"},
	{"id": "spout_valve", "name": "Spout Valve", "text": "Every spin refills 25 air"},
	{"id": "crown_shard", "name": "Crown Shard", "text": "Start each sea with a Crown in your belly"},
	{"id": "magnet_jaw", "name": "Magnet Jaw", "text": "Pull cards from 10 m further"},
	{"id": "glass_heart", "name": "Glass Heart", "text": "Hands pay +50%; max health -15"},
	{"id": "whale_song", "name": "Whale Song", "text": "Song cards work twice as hard"},
	{"id": "shark_tooth", "name": "Shark Tooth", "text": "Ally sharks last twice as long"},
	{"id": "pearl_oyster", "name": "Pearl Oyster", "text": "10% interest on your pearls at every node (up to 25)"},
	{"id": "sunk_cost", "name": "Sunk Cost", "text": "Each card lost to the seabed pays 3 pearls"},
	{"id": "keen_eye", "name": "Keen Eye", "text": "The shell game shows you one empty clam"},
]

## Bets offered before a fight: id, name, what it takes, what it pays (x).
const BETS: Array[Dictionary] = [
	{"id": "glutton", "name": "Glutton", "text": "Eat 150 fish", "pays": 2.0},
	{"id": "untouched", "name": "Untouched", "text": "Take no hit", "pays": 3.0},
	{"id": "golden", "name": "Golden", "text": "Catch the golden snapper's card", "pays": 4.0},
	{"id": "beam_only", "name": "Beam Only", "text": "Fire no orbs", "pays": 3.0},
	{"id": "clean_catch", "name": "Clean Catch", "text": "Lose no card to the seabed", "pays": 4.0},
	{"id": "line_up", "name": "Line Up", "text": "Roll any Three or better", "pays": 2.0},
]
## The most you can stake on a bet, by sea.
const BET_CAPS := [50, 100, 200, 400]

## Pearls a fish is worth when it dies: its value times this.
const PEARL_RATE := 0.012
## XP to the next level: BASE + STEP * level.
const XP_BASE := 30.0
const XP_STEP := 25.0

## Playable whales: id, name, its model scene, stat changes, the Tribute it
## costs at the Temple.
const WHALES: Array[Dictionary] = [
	{"id": "crowned", "name": "The Crowned Whale", "model": "whale", "cost": 0,
		"text": "The boss of flew. Balanced.", "hp": 0.0, "belly": 0, "reels": 0, "beam": 1.0},
	{"id": "bruiser", "name": "Hiptodes the Bruiser", "model": "hiptodes_canlas", "cost": 500,
		"text": "+40 health, beam -15%.", "hp": 40.0, "belly": 0, "reels": 0, "beam": 0.85},
	{"id": "gambler", "name": "Acirrbus the Gambler", "model": "acirrbus_dorsus", "cost": 800,
		"text": "Four reels from the start; belly -1; 75 health.", "hp": -25.0, "belly": -1, "reels": 1, "beam": 1.0},
]

## The Temple's upgrades: id, name, what a level does, the cost of each level.
const UPGRADES: Array[Dictionary] = [
	{"id": "blubber", "name": "Thicker Blubber", "text": "+15 max health", "costs": [150, 300, 600]},
	{"id": "lungs", "name": "Deeper Lungs", "text": "+25 air", "costs": [200, 500]},
	{"id": "belly", "name": "Bigger Belly", "text": "+1 belly", "costs": [400, 900]},
	{"id": "keepsake", "name": "Keepsake Shelf", "text": "+1 Keepsake slot", "costs": [700]},
]

## The map.
const MAP_ROWS := 6
const MAP_LANES := 4
const MAP_PATHS := 4
## Node weights where no rule fixes the kind.
const NODE_WEIGHTS := {"feed": 50, "whirl": 20, "den": 12, "casino": 12, "wreck": 6}
const NODE_INFO := {
	"feed": {"name": "Feeding Ground", "glyph": "F", "color": Color("#6fc3df")},
	"den": {"name": "Den", "glyph": "D", "color": Color("#e07a5f")},
	"casino": {"name": "Casino", "glyph": "$", "color": Color("#ffd166")},
	"shrine": {"name": "Shrine", "glyph": "S", "color": Color("#81b29a")},
	"wreck": {"name": "Wreck", "glyph": "W", "color": Color("#c9ada7")},
	"whirl": {"name": "Whirlpool", "glyph": "?", "color": Color("#c77dff")},
	"boss": {"name": "Boss", "glyph": "B", "color": Color("#d62828")},
}

## Bosses by sea: name, model, size (m), health, what it does.
const BOSSES: Array[Dictionary] = [
	{"name": "The Glutton", "model": "alosthus_iculatum", "size": 30.0, "hp": 5000.0,
		"eats_cards": true, "telegraph": false, "text": "Eats your sunk cards to heal"},
	{"name": "The Dealer", "model": "hiptodes_canlas", "size": 38.0, "hp": 9000.0,
		"eats_cards": false, "telegraph": true, "text": "Spins its own slot: read it to dodge"},
	{"name": "The Pale Serpent", "model": "hipcadus_ena", "size": 60.0, "hp": 14000.0,
		"eats_cards": false, "telegraph": false, "text": "Summons your lost fish"},
	{"name": "The Usurper", "model": "telma_allaru", "size": 42.0, "hp": 22000.0,
		"eats_cards": true, "telegraph": true, "text": "The ghost shark wearing your crown"},
]


static func tier_of(value: float) -> int:
	for i in range(TIERS.size() - 1, -1, -1):
		if value >= float(TIERS[i]["from"]):
			return i
	return 0


static func relic(id: String) -> Dictionary:
	for each in RELICS:
		if each["id"] == id:
			return each
	return {}


static func mutation(id: String) -> Dictionary:
	for each in MUTATIONS:
		if each["id"] == id:
			return each
	return {}


static func whale(id: String) -> Dictionary:
	for each in WHALES:
		if each["id"] == id:
			return each
	return WHALES[0]


## Sewing two cards: the chance it holds.
static func sew_chance(base: Card, added: Card) -> float:
	return maxf(0.0, SEW_CHANCE - SEW_LESS * float(base.sewn.size() + added.sewn.size()))
