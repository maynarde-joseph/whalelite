# Whalelite: design

Working title **BLOWHOLE** (repo codename: whalelite). How it gets built is
in [PLAN.md](PLAN.md).

## Pitch

You are the Crowned Whale, the boss of flew. The spearfisher beat you, took
your gold crown and left you in the Ash Sea. Now you dive back down through
four seas to take it back. Blast schools of fish with a torrent of water,
conjure balls of water out of magic circles, and gulp whatever is left.

Every fish you eat fills your spout. Blow it and the **Blowhole Slot** spins
a 3×3 grid drawn from your own fish cards, and whatever lands, fires. Between
tides the Fish God's cult deals bets, card packs and double-or-nothing at its
shrine. Bank your pearls, or dive deeper for more.

In one line: a 3D swimming horde game, where your build is a slot machine
you deckbuild, and every depth is a double-or-nothing bet.

## Pillars

1. **Be the boss.** Overpowered from the first minute. Hundreds of fish die
   a minute; the fun is how big it gets, not scraping by.
2. **Every reward is a spin.** Power, money and cards all come through a
   gamble the player sees coming and can bend.
3. **The player rigs the machine.** Odds are shown and they are the real
   odds. Luck decides a spin; the player's choices decide a run.
4. **One more dive.** Runs of about 25 minutes, a restart in 3 seconds, and
   always something banked or unlocked at the end.

## What carries over from flew

All from flew's `claude/ecstatic-volta-fukngj` branch (its `main` holds only
the aerodynamics addon).

| Thing | In flew | In whalelite |
| --- | --- | --- |
| The Crowned Whale | `game/sea/fish_models/whale.tscn` (`assets/creatures/whale/glb/whale_opthora_striala.glb`); crown from `game/bosses/whale_boss.gd` (`crown_radius`, `crown_at`) | The player |
| 12 other whale species | `game/sea/fish_table.csv` rows with `scene` = whale, `assets/creatures/whale/` | Unlockable playable whales |
| Water beam | `game/fx/water_beam.gdshader`; charge and burst in `whale_boss.gd` (`laser_charge`, `laser_burst`, `_show_orb`, the OVERHEAT phase) | Main attack |
| Magic circles | `game/bosses/magic_circle.gd`, `magic_circle.gdshader` | Conjuring water orbs; the ultimate hurls a small whale out of a circle, the boss's own attack |
| 164 fish | `game/sea/fish_table.csv`, `fish_catalog.gd`, `fish_models/*.tscn`, `fish_model.gd`, `assets/creatures/` | Enemies and cards |
| Fish cards | `game/ui/fish_card.gd` (tiers by value: COMMON, UNCOMMON 40+, RARE 120+, LEGEND 400+; shiny), `card_float.gdshader`, `card_tilt.gdshader`, `holo_card_fish.gdshader`, `fish_icons.gd`, `card_book.gd` | Cards, pack openings, the card book |
| Sewing and the shredder | `game/meta/progress.gd` (`SEW_CHANCE` 0.7, `SEW_LESS` 0.2; `SHRED_COUNT` 5) | Kept with the same odds |
| Today's card | `shop_card` seeded by the day's number | The Daily Dive seed |
| Fish schools on the GPU | `game/sea/swimmers.gdshader`, `pool_swimmers.gd` (one MultiMesh per kind, swimming done in the vertex shader) | The horde |
| Special fish | `golden_snapper`, `ghost_shark`, `orca.tscn`, `god_fish.tscn` | Jackpot fish, cursed card, orca packs, the Fish God |
| Bosses and the glider | `crab_boss.gd`, `kraken_boss.gd`, serpents, the glider | Enemies. Their models and look carry over; their logic is built round a flying player and gets rewritten |
| Lore | The Fish God cult, chum and dynamite (`whale_boss.gd`, `statue.gd`) | The cult runs the casino; hunters throw chum and dynamite at you |

## The loops

```
SECOND TO SECOND: a Tide (~75 s)
  swim, beam, conjure, gulp ──► fish die ──► pearls + spout
        ▲                                      │ spout full
        └──── effects fire ◄── SLOT SPINS ◄── BLOW

MINUTE TO MINUTE: a Depth (~6 min)
  Tide ► Shrine ► Tide ► Shrine ► Tide ► Shrine ► BOSS ► Wheel ► BANK or DIVE

RUN TO RUN: the meta
  banked Tribute ► the Temple: whales, fish in the card pool, relics, stakes
                 ► the card book fills
```

## The whale

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Swim (toward where the camera looks) | WASD + mouse | Left stick + right stick |
| Water beam | Hold left mouse | Hold RT |
| Conjure orb, release to fire | Right mouse | LT |
| Surge (dash, gulps on the way) | Space | A |
| Tail slap | Q | B |
| Blow (spin the slot) | E | Y |

Numbers below are starting points to tune, not promises.

- **Water beam.** A continuous torrent from the mouth: 10 damage a second to
  every fish in a 2 m wide capsule, piercing. Heat fills in 4 s; overheated,
  it locks for 1.5 s; let go early and it vents. A small push back on the
  whale sells the force. The look is flew's beam shader and the swelling orb
  at the mouth.
- **Water orbs.** Each press conjures a magic circle beside the whale
  (0.3 s) and a ball of water from it. Up to 3 orbit you; release fires them
  all, homing. Cards change their count, size and burst.
- **Surge.** A 12 m dash with 0.3 s of invulnerability. Small fish in the
  path are gulped: +1 health and spout each.
- **Gulp.** Swimming mouth-first through a school eats it.
- **Tail slap.** A cone behind you with knockback, to clear what is chasing.
- **Breach.** Surge up through the surface: the whale leaps and slams down,
  a 15 m shockwave that also hits boats and gliders at the surface.
- **Blow.** Spends a full spout on a slot spin. Up to 3 spouts can be stored.
- **Breath** (try it in the first prototype; keep it only if it's fun): 60 s
  of air, refilled at the surface, where the hunters wait.

## The sea

Four depths, one for each of flew's seas, each three tides and a boss.

| Depth | Sea | New fish | Hazards | Boss |
| --- | --- | --- | --- | --- |
| 1 Coral Shallows | Coral | tuna schools, barracuda | Gliders dive from the surface with spears | The Crab |
| 2 Kelp Rocks | Rock | flying fish | Chum slicks that pull you in; dynamite | The Sea Serpent |
| 3 Ice Trench | Ice | sharks, orca packs | Nets that add Barnacle cards | The Kraken |
| 4 Ash Abyss | Ash, your old lair | everything, the ghost shark | Cultist circles hurling whales | The Hunter: flew's glider pilot, wearing your crown |

`fish_table.csv`'s regions map to depths, so each depth's fish are its sea's.

**Tides.** A director spends a difficulty budget each second on spawns. One
golden snapper shows up each tide and flees: an 8 s window, worth a jackpot.

**What fights you:**

- **Schools** (tuna, 89 kinds): swarms of 50 to 300. They nibble; they're
  food.
- **Barracuda** (26): dash at you.
- **Flying fish** (11): leap out and dive back onto you.
- **Sharks and orcas** (12 sharks; orcas from flew's old whale fight): packs
  that flank.
- **Serpents** (12): elites with long bodies, hit segment by segment.
- **People**: gliders dive in from the sky with spears and dynamite. Chum is
  a slick that drags you toward it: it lured the whale in flew and it still
  does. Harpoon boats sit on the surface.
- **Curses**: nets and hooks barely hurt. Instead they put Barnacle and Hook
  cards into your Tank, poisoning the slot until you shred them.

## Fish cards

A card is a fish. Any fish killed might drop its card; predators drop more
often; the golden snapper always drops one.

Every card has its species (a row of `fish_table.csv`), its archetype (the
row's `scene`), its tier (from its value, flew's tiers), whether it's shiny,
and its stitches if it was sewn.

**Archetype decides what it does in the slot:**

| Archetype (kinds) | Role | When it lands, for example |
| --- | --- | --- |
| tuna (89) | School: weak alone, grows with numbers | +2 pearls, +1 for every other School on the grid. Three in a line: Bait Ball, fish pulled into a ball for 4 s |
| barracuda (26) | Strike | Fires water darts at the nearest enemies |
| flying fish (11) | Luck | Re-draws one random cell, or gives a Hold |
| shark (12) | Summon | An ally shark for 10 s |
| serpent (12) | Chain | Copies the effect of each card next to it once |
| whale (12) | Song | A big buff: beam ×1.5 wide for 10 s, or 20 health |
| golden snapper | Wild | Counts as any archetype; pearls ×2 on its lines |
| ghost shark | Cursed | Its line pays ×3, then destroys a random card in your Tank |

Cards that aren't fish: **Crown** (from bosses; three in a line is the
jackpot), **Barnacle** (does nothing, from nets), **Hook** (5 damage to you
when it lands), **Dynamite** (from gliders: blows up on you or the fish,
50/50).

**Tier** multiplies an effect: ×1, ×1.5, ×2.25, ×3.5. **Shiny** (1 in 10,
as in flew) counts as wild for its own archetype and doubles its own effect.
**A sewn card** holds both of its cards' effects in one cell.

The starting Tank: 12 cards (6 tuna, 2 barracuda, 2 flying fish, 1 shark,
1 whale). Each whale species starts with its own mix.

## The gambling, at the core

### 1. The Blowhole Slot (in the fight)

- **The draw.** Each Blow draws 9 cards at random from the Tank into a 3×3
  grid. More than 9 in the Tank and which 9 come up is the gamble; fewer, and
  the rest are blank. So what you add to the Tank, and what you leave out,
  is the build.
- **Paying out.** Every card fires its own effect, then the 8 lines (3 rows,
  3 columns, 2 diagonals) pay: three of one archetype ×3, three of one
  species ×10, three Crowns the jackpot (Fish God Mode: 10 s of a god beam,
  all pearls ×2).
- **The spout** fills from gulps and kills: about one Blow every 20 s of
  good play.
- **The show.** Blow and the whale spouts; the slot rises at the bottom of
  the screen; the game slows to 30% for 1.2 s; columns stop left to right.
  A column that could finish a line slows and shakes. Lines flash and their
  effects fire as each column lands. A big win: freeze frame, a fountain of
  pearls, the cult cheering.
- **Bending it.** A Hold keeps one column for the next Blow. A Nudge
  (5 pearls) re-draws one cell. Relics add re-spins.
- **The odds panel.** Hover any card in the Tank to see its chance per cell
  and per line. The odds shown are computed by the same code that rolls.

### 2. Tide bets (before each tide)

The Dealer, the cult's anglerfish croupier, offers three bets. Stake pearls
on one, or none. Most bets are on your own play, so skill moves the odds:

| Bet | Pays |
| --- | --- |
| Glutton: eat 250 fish | 2× |
| Untouched: take no hit | 3× |
| Golden: catch the golden snapper | 4× |
| Beam Only: no orbs | 3× |
| Blackout: no Blow this tide | 5× |
| Line Up: land any line of three (pure luck) | 2× |

The stake is capped by depth (50, 100, 200, 400). Lost, it's gone.

### 3. Bank or Dive (pearls at risk)

Pearls are money for this run; **Tribute** is what you keep between runs.
Banking turns pearls into Tribute at the depth's rate: Depth 1 ×1, Depth 2
×1.5, Depth 3 ×2, Depth 4 ×3, the crown taken back ×5. **Die and every
unbanked pearl is lost.**

At each shrine you can bank some. After each boss you choose: bank it all
and end the run, or dive. And pearls also buy packs. So every pearl has three
uses: power now, safety now, or a bigger payout later. That three-way pull
is the core tension.

### 4. Offering packs (the shrine's shop)

A pack is 3 cards; pick one for the Tank, or none (a lean Tank rolls better).
The odds are printed on the box: COMMON 60%, UNCOMMON 28%, RARE 10%,
LEGEND 2%; shiny 1 in 10. Packs come by archetype and depth (School pack,
Predator pack, Deep pack). Every 5th pack in a run is RARE or better, and a
counter shows it. Opening: the backs come up, the border glows its tier's
colour before each flip, and a shiny wears flew's holo shader.

### 5. The sewing table (from flew, same odds)

Two cards sewn into one: 70% with no stitches, 20 less for every stitch on
either card (70, 50, 30, 10, then never). A tear destroys the card being
added.

### 6. The shredder

Five cards for one random card, a tier above their average. The way to get
rid of Barnacles.

### 7. Clams (mid-tide)

A giant clam (flew's landmark) drifts in. Beam it open: 55% pearls, 25% a
card, 12% a relic, 8% a Mimic, a miniboss that drops a relic.

### 8. The Fish God's Wheel (after each boss)

Eight relics on a wheel. Spin it free; spin again for 20, 40, 80 pearls.

### Relics: the Crown Jewels

Passive rules that bend everything above; about 40 at launch. For example:
**Loaded Die** (one free bet each depth), **Lucky Remora** (shiny chance
×2), **Golden Baleen** (gulps give pearls), **Spout Valve** (store 4
spouts), **House Edge** (bets pay +1×, but a lost bet costs double).

## Economy (starting values)

- About 60 pearls a tide at Depth 1, ×1.4 each depth down.
- A pack 30; a Nudge 5; the wheel's re-spins 20, 40, 80; sewing and the
  shredder free.
- Targets: a new player banks about 150 Tribute a run; a strong run 2000 or
  more; the first new whale costs about 500.

## The meta: the Sunken Temple

Tribute buys:

- **Whales:** 13 to play (the Crowned Whale and the 12 whale species), each
  with its own starting Tank, a passive and a lean in its stats.
- **The card pool:** about 30 of the 164 fish at the start; the rest
  unlocked.
- **Relics** into the wheel's pool.
- **Small permanent upgrades**, capped, so the tension survives.
- **Looks:** crowns and whale paints.

**The card book** (flew's `card_book.gd`): all 164 fish and a shiny of each,
328 to collect, with sets by sea. A finished set unlocks a whale.

**Stakes** (Tides of Ruin 1 to 8): win to unlock the next; each adds a rule
(the house takes 10% of banks; more Barnacles; and so on).

**The Daily Dive:** one seed a day, as flew picks today's card, one scored
try, and a leaderboard.

## Why players come back

- A reward on a short cycle: a spin every 20 seconds, a shrine every 75.
- Anticipation drawn out: columns slowing, borders glowing before a flip.
- Near misses that show: two Crowns and the third column slows. They are
  real: the odds are never secretly bent.
- Push your luck at every boss.
- Building the machine: the Tank, sewing and relics give every run its own
  build.
- Collecting: 328 cards and 13 whales.
- The Daily Dive and its leaderboard.
- Short runs, an instant restart, and something new unlocked every run for
  the first twenty hours or so.
- Big numbers and juice: freeze frames, screen shake, fountains of pearls.

## Guardrails

**The gambling stays inside the game.** Pearls, Tribute and every random
reward are earned by playing. Nothing random is sold for real money, and
nothing earned can be cashed out. Paid random rewards are banned in Belgium,
must show their odds on the Apple and Google stores, and draw higher age
ratings in more places every year. The hits of this genre are premium games
with no paid randomness. So: **one price, no loot boxes for money.**

## Look and sound

- **Underwater:** fog by depth (warm coral down to ash grey), caustics on
  the seabed, god rays from the surface, marine snow, and the surface seen
  from below (flew's water shader as the ceiling). flew's ink lines and
  palette carry over.
- **The cult's casino:** a sunken cathedral, gold and candles, flew's gothic
  menus addon for the shrine and the Temple.
- **Sound:** reel ticks, a cascade of pearls, whale song for the jackpot,
  and music that ducks under each spin.

## Technology

Godot 4.6, statically typed GDScript, Jolt, Forward+: as whalelite is set up.

```
game/
  core/     run.gd (autoload Run: the run, its seeded RNG), meta.gd (autoload Meta: the save)
  whale/    whale.gd, whale_camera.gd, beam.gd, orb.gd, magic_circle.gd
  sea/      fish_table.csv, fish_catalog.gd, swarm.gd, swimmers.gdshader, tide_director.gd, depths/
  enemies/  hunter.gd (sharks, orcas, barracuda), glider.gd, boat.gd, bosses/
  cards/    card.gd, card_effects.csv, tank.gd, effects/
  gamble/   slot.gd, tide_bets.gd, packs.gd, sewing.gd, shredder.gd, wheel.gd, clam.gd, wager.gd
  ui/       hud, slot_view, shrine, temple, fish_card.gd (from flew), card_book.gd
tests/      headless runner: odds, simulations, the save
```

- **A horde without nodes.** School fish live in packed arrays: CPU boids on
  a spatial hash, drawn with one MultiMesh per species and flew's swim
  shader. Target 1500 fish at 60 fps, within 2 ms of CPU. The beam (a
  capsule) and orbs (spheres) test against the hash; school fish have no
  physics bodies. Nodes only for elites and bosses, fewer than 50.
- **The gambling is pure logic, apart from its UI, and seeded.** Every
  system takes its random numbers from `Run`. The same seed gives the same
  run: the Daily Dive, bug reports, and tests.
- **Data in spreadsheets**, as in flew: `fish_table.csv`, `card_effects.csv`,
  `relics.csv`, `bets.csv`.
- **The odds shown come from the code that rolls.**
- **The save:** versioned JSON, written to a temporary file and renamed.
- **Assets:** flew's creatures are about 116 MB. Copy what's needed as it's
  needed; consider Git LFS for `.glb` and `.png` before the repo grows.
