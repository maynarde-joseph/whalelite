# Whalelite: plan

What the game is: [DESIGN.md](DESIGN.md). This file is the order it gets
built in. Each milestone answers one question with something playable before
the next starts, and says in advance what result would change course.

Sizes are rough, for one developer working with Claude.

## Where it stands

**A playable prototype of the whole run** (M0 to M3, much of M4 and M5):
four seas with their maps, every node but Surface, sinking cards, the belly
slot with live odds, bets, packs, sewing, three table games, the Tithe, the
Deep Pile, four bosses, the Wheel, Bank or Dive, the Temple, saves.

Not yet: sound; gliders, chum slicks, nets, harpoon boats and the Surface
node; Barnacle, Hook and Dynamite cards in fights; the card book screen;
Fathoms; most of the 60 card effects and 40 relics (16 relics and 12
mutations are in); bosses from flew's crab and kraken; balance beyond a
bot's runs; playtesting with people.

## Milestones

| # | Milestone | The question | Done when | Change course if | Size |
| --- | --- | --- | --- | --- | --- |
| M0 | Port and scaffold | (none) | The Crowned Whale swims in a lit underwater scene among 200 fish | (none) | 2–3 days |
| M1 | The whale's feel | Is being the whale fun for two minutes with no goal? | Three testers keep playing past two minutes without being asked | The beam and orbs still feel weak after tuning | 1 week |
| M2 | Sinking cards and the slot | Is chasing sinking cards fun, and does the spin make the fight better? | Testers chase gold cards on their own, and Blow as soon as they can | Chasing feels like a chore: slow the sinking, widen the pull. The spin interrupts: shorten the slow-down | 1–1.5 weeks |
| M3 | Vertical slice: Sea 1 | Do players start a second run without being asked? | 60% or more of testers start a second run | Under 30%: find which loop is flat (fight, map or slot) before adding content | 2–3 weeks |
| M4 | Four seas | (content) | A full run can be won in about 30 minutes | (none) | 4 weeks |
| M5 | The meta | (content) | A save carries Tribute, unlocks and the card book between runs | (none) | 2 weeks |
| M6 | Balance and juice | Are the odds and the economy right? | Odds tests pass; a typical first win comes on run 8 to 12 | (none) | 2 weeks |
| M7 | Ship | (shipping) | Demo out for a Steam Next Fest; full release | (none) | 2+ weeks |

About 5 to 6 weeks to the vertical slice, 4 months in all.

## M0: port and scaffold

1. Copy from flew (`claude/ecstatic-volta-fukngj`): `game/sea/fish_model.gd`,
   `fish_models/whale.tscn` and its `.glb`, 6 fish (one tuna, barracuda,
   flying fish, shark, serpent and the golden snapper) with their `.glb` and
   `.png`, `fish_table.csv`, `fish_catalog.gd`.
2. Copy `game/fx/water_beam.gdshader` and
   `game/bosses/magic_circle.gd` + `.gdshader`. Cut the circle's one tie to
   `Boss`.
3. Copy `game/ui/fish_card.gd` and its three shaders and `fish_icons.gd`.
   Replace its ties to `UiColors`, `GameFont`, `Settings` and `Progress`
   with constants (or port `UiColors` and `GameFont`).
4. Port `swimmers.gdshader` from fish circling a pool at the surface to fish
   swimming freely in 3D (instance data: heading and tail phase).
5. An underwater test scene: fog, a seabed, the surface overhead, light from
   above.
6. A headless test runner (`tests/run.gd`) that exits non-zero on a failure,
   with one test that loads every ported scene.

## M1: the whale's feel

- `whale.gd`: swimming in 3D toward where the camera looks, a seabed below
  and the surface above. `whale_camera.gd`: a chase camera, a little above
  and behind, with a crosshair.
- The beam (heat, overheat, push back), orbs from magic circles, surge, tail
  slap, breach.
- `swarm.gd`: 500 fish in packed arrays with boids, a spatial hash and
  MultiMesh drawing; the beam and orbs damage through the hash.
- Juice: a pause on big kills, screen shake, a burst of bubbles, a pop of
  scales.
- Try the Breath meter here; keep it only if testers like it.

## M2: sinking cards and the slot

- `card_drop.gd`: a pooled sinking card, glowing its tier's colour with a
  trail; sinking by tier; lying 6 s on the seabed, then lost. Catching by
  touch and by Surge.
- `belly.gd`: 5 slots on the HUD; a hit spills a card.
- `gamble/slot.gd` and `hands.gd` (pure logic): the spin pool, 3 reels, the
  hands, the odds of each hand from a given belly.
- The 8 archetypes' spirits from `card_effects.csv`.
- `ui/slot_view`: three magic circles round the whale, the slow-down,
  circles stopping in turn, the last one slowing when it could make a hand;
  the live odds on the HUD.
- Tests: across 100,000 seeded spins, how often each hand comes up matches
  the odds shown, within 0.5%.

## M3: vertical slice (Sea 1, the whole loop)

- `map/map_gen.gd` (pure logic, seeded) and `map_view.gd`, the dive chart.
- Tests: 10,000 seeded maps all keep DESIGN.md's rules (rows 1, 3 and 6 fixed;
  no Casino before row 2, no Den before row 3; no two Casinos or Shrines in a
  row; paths never cross; every node reachable; the boss reachable from
  every path).
- Nodes: Feeding Ground (`fight_director.gd`, with the golden snapper and the
  bets), Den, Casino (packs, modifiers, chum, one table game), Shrine
  (healing, sewing at 70/50/30/10%, banking, mutations), Wreck, Whirlpool
  (5 events).
- Rewards: a Keepsake pick from the cards caught; XP and mutations.
- The Crab, rebuilt for an underwater fight with flew's model, eating sunk
  cards; the Deep Pile; the Tithe; the Wheel; Bank or Dive.
- Death, Tribute and a restart in under 3 seconds; a run saved at every node.
- Watch testers play; count how many start a second run unasked.

## M4: four seas

- Seas 2–4: water depth, fog, lights and seabeds by sea; each sea's fish
  from `fish_table.csv`.
- The Dealer, the Kraken, and the Hunter (flew's glider pilot).
- Scavengers, thief remoras, gliders, chum slicks, currents, dynamite, nets,
  harpoon boats; Barnacle, Hook and Dynamite cards; the Surface node.
- 4th and 5th reels and their hands; card modifiers.
- 60 card effects; 40 relics; 25 Whirlpool events; all six table games.

## M5: the meta

- `meta.gd`: a versioned JSON save, written to a temporary file then
  renamed; a test that loads every older version.
- The Sunken Temple: 13 whales, the drop pool, relics, capped upgrades,
  looks.
- The card book (from flew's `card_book.gd`), with sets by sea.
- Fathoms 1–8. The Daily Dive: a seed from the date, one scored try.

## M6: balance and juice

- A bot that plays seeded runs headless, picking routes and Blowing by simple
  rules; 10,000 runs a night to chart pearls a fight, cards lost to the Deep
  Pile, how often runs bank, and how deep they die.
- Tune the economy to DESIGN.md's targets.
- Sound: card chimes by tier, circles ticking, pearls, whale song, music that
  ducks under spins.
- Performance: 1500 fish and 64 sinking cards at 60 fps on a mid-range GPU,
  checked in the profiler.

## M7: ship

- A Steam page as early as M3, for wishlists.
- A Sea 1 demo for a Steam Next Fest.
- Exports for Windows, macOS and Linux; the age rating questionnaire (IARC),
  answered for in-game gambling with no real money.

## Decisions

A branching-map roguelike; a 3D chase camera; gambling in the game only,
never sold; dying ends the run (unbanked pearls lost); an unpaid Tithe ends
the run; breath powers the beam; the name is whalelite for now.
