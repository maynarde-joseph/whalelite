# Whalelite: plan

What the game is: [DESIGN.md](DESIGN.md). This file is the order it gets
built in. Each milestone answers one question with something playable before
the next starts, and says in advance what result would change course.

Sizes are rough, for one developer working with Claude.

## Milestones

| # | Milestone | The question | Done when | Change course if | Size |
| --- | --- | --- | --- | --- | --- |
| M0 | Port and scaffold | (none) | The Crowned Whale swims in a lit underwater scene among 200 fish | (none) | 2–3 days |
| M1 | The whale's feel | Is being the whale fun for two minutes with no goal? | Three testers keep playing past two minutes without being asked | The beam and orbs still feel weak after tuning: try a top-down camera | 1 week |
| M2 | The slot | Does the slot make the fight better, rather than interrupt it? | Testers Blow as soon as the spout is full, and talk about their spins | Testers ignore it or hate the slow-down: spin at the shrine only | 1 week |
| M3 | Vertical slice | Do players start a second run without being asked? | 60% or more of testers start a second run | Under 30%: find which loop is flat (spin, shop or fight) before adding content | 2 weeks |
| M4 | Four depths | (content) | A full run can be won in 25–30 minutes | (none) | 4 weeks |
| M5 | The meta | (content) | A save carries Tribute, unlocks and the card book between runs | (none) | 2 weeks |
| M6 | Balance and juice | Are the odds and the economy right? | Odds tests pass; a typical first win comes on run 8 to 12 | (none) | 2 weeks |
| M7 | Ship | (shipping) | Demo out for a Steam Next Fest; full release | (none) | 2+ weeks |

About 4 to 5 weeks to the vertical slice, 3.5 to 4 months in all.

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
- The beam (heat, overheat, push back), orbs from magic circles, surge,
  gulp, tail slap, breach.
- `swarm.gd`: 500 fish in packed arrays with boids, a spatial hash and
  MultiMesh drawing; the beam and orbs damage through the hash.
- Juice: a pause on big kills, screen shake, a burst of bubbles, a pop of
  scales.
- Try the Breath meter here; keep it only if testers like it.

## M2: the slot

- `cards/card.gd`, `tank.gd`, `card_effects.csv` with the 8 archetypes.
- `gamble/slot.gd` (pure logic): the draw, the effects, the 8 lines, the
  jackpot, Hold and Nudge, and the odds of a card per cell and per line.
- The spout meter and Blow; `ui/slot_view` with the slow-down, columns
  stopping in turn, the slowed column that could finish a line, lines
  flashing.
- Tests: across 100,000 seeded spins, how often each card lands matches the
  odds shown, within 0.5%.

## M3: vertical slice (Depth 1, the whole loop)

- `tide_director.gd`: three tides with a budget; the golden snapper.
- The shrine: packs (with their odds and the 5th-pack promise), tide bets,
  sewing (70/50/30/10%), the shredder, banking.
- The Crab, rebuilt for an underwater fight with flew's model; the Fish
  God's Wheel; Bank or Dive.
- Death, Tribute and a restart in under 3 seconds.
- Watch testers play; count how many start a second run unasked.

## M4: four depths

- Depths 2–4: fog, lights and seabeds by sea; each sea's fish from
  `fish_table.csv`.
- The Serpent, the Kraken, and the Hunter (flew's glider pilot).
- Gliders, chum slicks, dynamite, nets, harpoon boats; Barnacle, Hook and
  Dynamite cards.
- 60 card effects; 40 relics; clams and Mimics.

## M5: the meta

- `meta.gd`: a versioned JSON save, written to a temporary file then
  renamed; a test that loads every older version.
- The Sunken Temple: 13 whales, the card pool, relics, capped upgrades,
  looks.
- The card book (from flew's `card_book.gd`), with sets by sea.
- Stakes 1–8. The Daily Dive: a seed from the date, one scored try.

## M6: balance and juice

- A bot that plays seeded runs headless; 10,000 runs a night to chart pearls
  a tide, how often runs bank, and how deep they die.
- Tune the economy to DESIGN.md's targets.
- Sound: reels, pearls, whale song, music that ducks under spins.
- Performance: 1500 fish at 60 fps on a mid-range GPU, checked in the
  profiler.

## M7: ship

- A Steam page as early as M3, for wishlists.
- A Depth 1 demo for a Steam Next Fest.
- Exports for Windows, macOS and Linux; the age rating questionnaire (IARC),
  answered for in-game gambling with no real money.

## Decisions for the owner

1. **The camera.** A 3D chase camera (recommended: it's what makes being a
   huge whale feel huge) or top-down (an easier horde to read). M1 tests it.
2. **How it's sold.** One price, no paid randomness (recommended, see
   DESIGN.md's guardrails), or free to play.
3. **Dying.** Lose every unbanked pearl (recommended: it's the bet) or lose
   half.
4. **Breath.** In or out, after M1.
5. **The name.** BLOWHOLE is a placeholder.
