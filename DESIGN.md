# Whalelite: design

Name: **whalelite** (for now). How it gets built is
in [PLAN.md](PLAN.md).

## Pitch

A 3D roguelike. You are the Crowned Whale, the boss of flew. The spearfisher
beat you, took your gold crown and left you in the Ash Sea. Now you dive back
down through four seas to take it back, choosing your route on a branching
dive chart.

Blast fish with a torrent of water and balls of water conjured out of magic
circles. **Every fish you kill drops its card, and the card starts to sink.**
Catch it before it's gone. Fill your belly with cards, then blow: three magic
circles open round you and spin like a slot machine's reels, each one landing
on one of the cards you caught and summoning that fish to fight for you. What
you catch is what you can roll.

In one line: Slay the Spire's map, a 3D horde fight, and a slot machine whose
reels are whatever you managed to catch.

## Pillars

1. **Be the boss.** Overpowered from the first minute. Hundreds of fish die
   a minute; the fun is how big it gets, not scraping by.
2. **You rig the machine.** The slot rolls only what you caught. Chasing the
   right sinking card, at the right risk, is how you bend the odds. The odds
   are shown, and they are the real odds.
3. **Every choice is a bet.** The route, the cards you chase, how long you
   hold them, what you bank: all of it trades safety for a bigger payout.
4. **One more dive.** A run is about 30 minutes, death is final, a restart
   takes 3 seconds, and there is always something banked or unlocked.

## Decided

- **A roguelike on a branching map**, like Slay the Spire: four seas, a map
  each, a boss at the bottom of each.
- **A 3D chase camera**, behind and a little above the whale.
- **Dying ends the run.** Every unbanked pearl is lost; banked Tribute stays.
- **The Tithe is a wall.** Can't pay it at the boss's gate, and the run ends.
- **Breath powers the beam.** The beam spends air; the surface refills it.
- **The gambling is in the game only.** Pearls, Tribute and every random
  reward are earned by playing. Nothing random is sold for real money, and
  nothing earned can be cashed out.

## What carries over from flew

All from flew's `claude/ecstatic-volta-fukngj` branch (its `main` holds only
the aerodynamics addon).

| Thing | In flew | In whalelite |
| --- | --- | --- |
| The Crowned Whale | `game/sea/fish_models/whale.tscn` (`assets/creatures/whale/glb/whale_opthora_striala.glb`); crown from `game/bosses/whale_boss.gd` (`crown_radius`, `crown_at`) | The player |
| 12 other whale species | `game/sea/fish_table.csv` rows with `scene` = whale, `assets/creatures/whale/` | Unlockable playable whales |
| Water beam | `game/fx/water_beam.gdshader`; charge and burst in `whale_boss.gd` (`laser_charge`, `laser_burst`, `_show_orb`, the OVERHEAT phase) | Main attack |
| Magic circles | `game/bosses/magic_circle.gd`, `magic_circle.gdshader` (the boss conjured a whale in a circle and hurled it) | The slot's reels, and conjuring water orbs |
| 164 fish | `game/sea/fish_table.csv`, `fish_catalog.gd`, `fish_models/*.tscn`, `fish_model.gd`, `assets/creatures/` | Enemies and cards |
| Fish cards | `game/ui/fish_card.gd` (tiers by value: COMMON, UNCOMMON 40+, RARE 120+, LEGEND 400+; shiny), `card_float.gdshader`, `card_tilt.gdshader`, `holo_card_fish.gdshader`, `fish_icons.gd`, `card_book.gd` | Cards, rewards, the card book |
| Sewing | `game/meta/progress.gd` (`SEW_CHANCE` 0.7, `SEW_LESS` 0.2) | The Shrine's sewing, same odds |
| Today's card | `shop_card` seeded by the day's number | The Daily Dive seed |
| Fish schools on the GPU | `game/sea/swimmers.gdshader`, `pool_swimmers.gd` (one MultiMesh per kind, swimming done in the vertex shader) | The horde |
| Special fish | `golden_snapper`, `ghost_shark`, `orca.tscn`, `god_fish.tscn` | Jackpot fish, cursed card, orca packs, the Fish God |
| Bosses and the glider | `crab_boss.gd`, `kraken_boss.gd`, serpents, the glider | Bosses and enemies. Their models and look carry over; their logic is built round a flying player and gets rewritten |
| Chum | `whale_boss.gd` (chum lured the whale) | Chum still lures you; the Casino sells it to bring a kind of fish |
| Lore | The Fish God cult (`whale_boss.gd`, `statue.gd`), messages in bottles | The cult runs the casinos; bottles turn up in Whirlpool events |

## The loops

```
IN A FIGHT (~60–75 s)
  beam, orbs, surge ──► fish die ──► cards pop out and SINK
        ▲                                │ catch them (belly holds 5)
        │                                ▼
        └── summoned fish fight ◄── BLOW: 3 circles spin on your belly cards

ON THE MAP (a sea, ~8 min)
  pick a node ► play it ► reward (a Keepsake, a mutation, pearls) ► pick the next
  ... six nodes down ... ► Tithe ► BOSS ► Wheel ► BANK or DIVE

BETWEEN RUNS
  banked Tribute ► the Temple: whales, fish in the drop pool, relics, Fathoms
                 ► the card book fills
```

## The whale

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Swim (toward where the camera looks) | WASD + mouse | Left stick + right stick |
| Water beam | Hold left mouse | Hold RT |
| Conjure orb, release to fire | Right mouse | LT |
| Surge (dash, grabs cards and gulps fish on the way) | Space | A |
| Tail slap | Q | B |
| Blow (spin) | E | Y |

Numbers below are starting points to tune, not promises.

- **Water beam.** A continuous torrent from the mouth: 10 damage a second to
  every fish in a 2 m wide capsule, piercing. Heat fills in 4 s; overheated,
  it locks for 1.5 s; let go early and it vents. A small push back on the
  whale sells the force. The look is flew's beam shader and the swelling orb
  at the mouth.
- **Water orbs.** Each press conjures a magic circle beside the whale
  (0.3 s) and a ball of water from it. Up to 3 orbit you; release fires them
  all, homing.
- **Surge.** A 12 m dash with 0.3 s of invulnerability. It grabs every card
  it passes and gulps small fish (+1 health each).
- **Tail slap.** A cone behind you with knockback, to clear what is chasing.
- **Breach.** Surge up through the surface: the whale leaps and slams down,
  a 15 m shockwave that also hits boats and gliders at the surface.
- **Breath.** Air drains slowly, and the beam spends it fast (20 a
  second); the surface refills it, and a breach refills it all. Out of air,
  the beam stops and you drown slowly.

## Sinking cards

- **The drop.** A killed fish pops out its card, glowing its tier's colour,
  and it starts to sink. Schools drop a card one time in 4; predators every
  time; the golden snapper always, and it's always gold.
- **Heavier is faster.** COMMON sinks 2 m/s, UNCOMMON 2.5, RARE 3.5,
  LEGEND 5; a gold card twice as fast. Greed means diving after it.
- **The seabed.** A card that reaches the bottom lies there glowing for 6 s,
  then it's lost to the **Deep Pile** (below). Deeper seas have more water
  under you: more time to catch a card, further to swim for it.
- **Catching.** Swim through a card to gulp it; Surge grabs everything on
  its path. Upgrades add a pull range and a bubble net that slows the cards
  round you.
- **The belly** holds 5 cards to start, shown on the HUD like rounds in a
  magazine. Full, the next card you touch is pushed away and keeps sinking.
- **Holding is a bet.** A hit spills a card from your belly (a big hit, 2),
  and it sinks again.
- **Pearls** drop from fish too, but they don't sink: they're gulped from
  a few metres away.

## The Blowhole Slot

- **When.** Blow with 3 or more cards in your belly. More cards mean more
  to roll; holding them means risking a spill.
- **The spin pool** is your belly's cards plus your **Keepsakes** (below).
- **The reels.** Three magic circles open round the whale and spin. Each
  one lands on one card from the spin pool, picked at random, and summons
  that fish as a water spirit that fights. Upgrades add a 4th and 5th reel.
- **The show.** The game slows to 30% for 1.2 s. The circles stop one by
  one; the last one, if it could make a hand, slows and shakes. A big win:
  a freeze frame, a fountain of pearls, the cult cheering.
- **After.** The belly empties. A Keepsake stays.
- **The odds.** The HUD shows the chance of each hand from what's in your
  belly right now ("Shark three: 6%"), computed by the same code that rolls.
  With 3 tuna among 5 cards, three tuna come up (3/5)³ = 21.6% of the time.

**What each card does when it lands** (by its archetype, the row's `scene`
in `fish_table.csv`):

| Archetype (kinds) | Its spirit |
| --- | --- |
| tuna (89) | A school that nibbles and drops pearls: +2 pearls, +1 for every other tuna landed |
| barracuda (26) | Fires water darts at the nearest enemies |
| flying fish (11) | Lure: pulls every sinking card within 60 m to you |
| shark (12) | An ally shark for 10 s |
| serpent (12) | Copies the reels on either side of it |
| whale (12) | A song: the beam ×1.5 wide for 10 s, or 20 health |
| golden snapper | Wild: counts as any archetype |
| ghost shark | Cursed: the hand pays ×3, then destroys a random Keepsake |

**Hands**, judged on what landed:

| Hand | Reels | Pays |
| --- | --- | --- |
| Pair: two of an archetype | 3+ | Those two ×1.5 |
| Three of an archetype | 3+ | One giant spirit, ×3 |
| Chaos: all different archetypes | 3+ | A random strong effect |
| Triple: three of one species | 3+ | Jackpot: ×10 |
| Three Crowns | 3+ | Fish God Mode: 10 s of a god beam, pearls ×2 |
| Two pairs; Full house | 5 | ×2; ×5 |
| Four; Five of an archetype | 4; 5 | ×6; ×12 |

**Tier** multiplies a card's effect: ×1, ×1.5, ×2.25, ×3.5.

## Keepsakes and card modifiers

**Keepsakes** are the deck that lasts the run: cards that join every spin
pool. They come from fight rewards, packs and events. There are 3 slots to
start (up to 6). Every Keepsake also dilutes your catch, so a small, sharp
set rolls better than a big one.

**Modifiers** on a card (bought, or from events):

| Modifier | Does |
| --- | --- |
| Gold | Worth ×2; sinks twice as fast |
| Glass | ×3 effect; breaks after it lands |
| Lucky | Counts twice on a reel |
| Stone | No effect, a big pearl payout |
| Shiny (1 in 10, as in flew) | Wild for its own archetype |
| Sewn | Two cards' effects in one (the Shrine) |
| Barnacle | A dead card. Nets force it into your belly |

Cards that aren't fish: **Crown** (from bosses), **Barnacle**, **Hook**
(5 damage to you when it lands), **Dynamite** (from gliders: blows up on you
or the fish, 50/50).

## The run: four seas, each a branching map

| Sea | Water | New fish | Hazards | Boss |
| --- | --- | --- | --- | --- |
| 1 Coral Shallows | 45 m deep | tuna schools, barracuda | Gliders dive in with spears | The Glutton, a giant shark: eats your sunk cards to heal |
| 2 Kelp Rocks | 70 m | flying fish | Chum slicks that pull you in; dynamite; currents that carry cards away | The Dealer, a great whale with its own slot; its reel shows its next attack |
| 3 Ice Trench | 100 m | sharks, orca packs | Nets that add Barnacles | The Pale Serpent: summons your lost fish |
| 4 Ash Abyss, your old lair | 130 m | everything, the ghost shark | Cultist circles hurling whales | The Usurper: the ghost shark wearing your crown |

`fish_table.csv`'s regions map to seas, so each sea's fish are its own.

### The dive chart

Each sea is a map drawn as a sea chart in flew's ink-line look: the surface
at the top, the boss's lair at the bottom, currents between the nodes. You
see the whole map; Whirlpools stay a question mark until you get there.
Choosing a node, the whale swims down its current (3 s, while the next
arena loads).

**Its shape** (all from the run's seed, so the Daily Dive has the same map
for everyone):

- 6 rows of nodes, 4 lanes wide, then the boss.
- 4 paths from the top. Each step goes to the lane below, or one to either
  side. Paths may share nodes but never cross each other.
- Row 1 is always a Feeding Ground. Row 3 is always a Wreck. Row 6 is always
  a Shrine.
- No Casino before row 2; no Den before row 3.
- No two Casinos or two Shrines one after the other on a path.
- Where a path splits, the two nodes below are of different kinds.
- Otherwise, by weight: Feeding Ground 45, Whirlpool 20, Den 12, Casino 10,
  Surface 8, Wreck 5.

A path visits 6 nodes and the boss: about 3 to 4 fights, 8 minutes a sea,
30 minutes a run.

### The nodes

| Node | What happens | Reward |
| --- | --- | --- |
| **Feeding Ground** (fight) | 60–75 s of schools and predators. Some carry a twist on their icon: Bait Ball (one huge school), Night (dark; cards glow brighter), Current (cards drift sideways) | Pearls; pick 1 of 3 cards you caught as a Keepsake, or none |
| **Den** (elite) | A shark pack, an orca pod or a serpent | A relic, and a RARE or better Keepsake pick |
| **Casino** (shop) | The cult's shop: card packs, modifiers, chum, relics, healing. One table game, different each time | Whatever you buy or win |
| **Shrine** (rest) | Choose one: heal 30%; sew two Keepsakes (flew's odds); a mutation; bank pearls | |
| **Wreck** (treasure) | Salvage a chest; 15% of the time it's a Mimic, a fight | Pearls and a relic |
| **Whirlpool** (?) | An event: a choice, often a gamble. A Fish God deal, a stranded glider, a bottle, a shell game | Depends |
| **Surface** (hunters) | A fight at the surface against gliders and harpoon boats; breaching matters | Pearls ×1.5 |
| **Boss** | Pay the Tithe, then the fight | The Wheel, then Bank or Dive |

After a fight, XP from the fish you ate can level you up: pick 1 of 3
**mutations** on the reward screen, never mid-fight.

## The gambling, at the core

Beside the slot:

### Bets before a fight

At a Feeding Ground or a Den, the Dealer offers three bets. Stake pearls on
one, or none. Most are on your own play, so skill moves the odds:

| Bet | Pays |
| --- | --- |
| Glutton: eat 250 fish | 2× |
| Untouched: take no hit | 3× |
| Golden: catch the golden snapper's card | 4× |
| Beam Only: no orbs | 3× |
| Clean Catch: lose no card to the seabed | 4× |
| Line Up: roll any Three (pure luck) | 2× |

The stake is capped by sea (50, 100, 200, 400).

### The Casino's table games

One a visit: a **shell game** (three clams, one pearl), **puffer dice**,
**coral pachinko** (drop a pearl through the coral), **Twenty-One Fathoms**
(blackjack with fish values), **crab races**, **whirlpool roulette** (bet on
a colour of fish).

### Card packs

A pack is 3 cards: pick one as a Keepsake, or none. The odds are printed on
the box: COMMON 60%, UNCOMMON 28%, RARE 10%, LEGEND 2%; shiny 1 in 10. Every
5th pack in a run is RARE or better, and a counter shows it. Opening: the
backs come up, the border glows its tier's colour before each flip, and a
shiny wears flew's holo shader.

### Sewing (from flew, same odds)

Two Keepsakes sewn into one: 70% with no stitches, 20 less for every stitch
on either card (70, 50, 30, 10, then never). A tear destroys the card being
added.

### The Tithe

At the boss's gate the Fish God takes its tithe: 150, 300, 600, 1200 pearls
by sea (250, 600, 1300, 2800 in the prototype). Short of it, the run is over.

### The Deep Pile

Every card lost to the seabed in a sea goes to the Deep Pile. That sea's boss
spins its own circles from the Deep Pile and summons your missed fish against
you. Catch well, and the boss is weaker.

### The Fish God's Wheel

After each boss: eight relics on a wheel. Spin it free; spin again for 20,
40, 80 pearls.

### Bank or Dive

Pearls are money for this run; **Tribute** is what you keep between runs.
Banking turns pearls into Tribute at the sea's rate: Sea 1 ×1, Sea 2 ×1.5,
Sea 3 ×2, Sea 4 ×3, the crown taken back ×5. Bank some at a Shrine; after
each boss, bank it all and end the run, or dive on. **Die and every unbanked
pearl is lost.**

So every pearl pulls three ways: power now (Casino), safety now (bank), or a
bigger rate later (dive). The Tithe keeps you from hoarding.

### Relics: the Crown Jewels

Passive rules that bend everything above; about 40 at launch. For example:
**Loaded Die** (one free bet each sea), **Lucky Remora** (shiny chance ×2),
**Bubble Net** (cards round you sink at half speed), **Second Stomach** (the
belly holds 2 more), **Keepsake Box** (a Keepsake slot), **House Edge** (bets
pay +1×, but a lost bet costs double).

## What fights you

- **Schools** (tuna, 89 kinds): swarms of 50 to 300. They nibble; they're
  food.
- **Barracuda** (26): dash at you.
- **Flying fish** (11): leap out and dive back onto you.
- **Sharks and orcas** (12 sharks; orcas from flew's old whale fight): packs
  that flank.
- **Serpents** (12): elites with long bodies, hit segment by segment.
- **Scavengers** (crabs, hagfish): race you to sunk cards and eat them. Kill
  one and every card it ate pops out.
- **Thief remoras**: latch on and steal a card from your belly.
- **People**: gliders dive in from the sky with spears and dynamite; chum
  slicks drag you toward them; harpoon boats sit on the surface.
- **Curses**: nets and hooks barely hurt. They put Barnacle and Hook cards
  in your belly.

## Economy (starting values)

- About 60 pearls a fight in Sea 1, ×1.4 each sea down.
- A pack 30; a modifier 40; chum 15; healing 25; the wheel's re-spins 20,
  40, 80; sewing free.
- Targets: a new player banks about 150 Tribute a run; a strong run 2000 or
  more; the first new whale costs about 500.

## The meta: the Sunken Temple

Tribute buys:

- **Whales:** 13 to play (the Crowned Whale and the 12 whale species), each
  with its own belly size, beam, starting Keepsakes and a passive.
- **The drop pool:** about 30 of the 164 fish at the start; the rest
  unlocked.
- **Relics** into the pool.
- **Small permanent upgrades**, capped, so the tension survives.
- **Looks:** crowns and whale paints.

**The card book** (flew's `card_book.gd`): all 164 fish and a shiny of each,
328 to collect, with sets by sea. A finished set unlocks a whale.

**Fathoms** 1 to 8: win to unlock the next; each adds a rule (the Tithe is
higher; cards sink faster; more Barnacles; and so on).

**The Daily Dive:** one seed a day, as flew picks today's card: the same map
and the same fish for everyone, one scored try, a leaderboard.

**Between runs:** the cult, the Hunter and the dock talk change as you win
(flew's dock talk by bosses beaten).

## Why players come back

- A reward on a short cycle: a spin every 20 seconds, a choice every node.
- Chasing a gold card as it sinks: a gamble made with your hands.
- Anticipation drawn out: circles slowing, borders glowing before a flip.
- Near misses that show: two Crowns and the third circle slows. They are
  real: the odds are never secretly bent.
- Push your luck at every boss, and every time you hold a full belly.
- Building the machine: Keepsakes, modifiers, sewing and relics make every
  run's build its own.
- Collecting: 328 cards and 13 whales.
- The Daily Dive and its leaderboard.
- Short runs, an instant restart, and something new unlocked every run for
  the first twenty hours or so.
- Big numbers and juice: freeze frames, screen shake, fountains of pearls.

## Look and sound

- **Underwater:** fog by sea (warm coral down to ash grey), caustics on the
  seabed, god rays from the surface, marine snow, and the surface seen from
  below (flew's water shader as the ceiling). flew's ink lines and palette
  carry over.
- **Sinking cards:** a card glows its tier's colour and leaves a faint trail
  of light as it sinks, so you can follow it into the dark.
- **The cult's casinos:** a sunken cathedral, gold and candles, flew's gothic
  menus addon for the Casino, the Shrine and the Temple.
- **Sound:** a chime per tier as a card drops, circles ticking as they spin,
  a cascade of pearls, whale song for the jackpot, and music that ducks
  under each spin.

## Technology

Godot 4.6, statically typed GDScript, Jolt, Forward+: as whalelite is set up.

```
game/
  core/     run.gd (autoload Run: the run, its seeded RNG), meta.gd (autoload Meta: the save)
  whale/    whale.gd, whale_camera.gd, beam.gd, orb.gd, magic_circle.gd, belly.gd
  sea/      fish_table.csv, fish_catalog.gd, swarm.gd, swimmers.gdshader, fight_director.gd, seas/
  cards/    card.gd, card_drop.gd (a sinking card), card_effects.csv, keepsakes.gd, effects/
  gamble/   slot.gd, hands.gd, bets.gd, packs.gd, sewing.gd, table_games/, wheel.gd, wager.gd
  map/      map_gen.gd, map_view.gd, nodes/
  enemies/  hunter.gd (sharks, orcas, barracuda), scavenger.gd, glider.gd, boat.gd, bosses/
  ui/       hud, slot_view, reward, casino, shrine, temple, fish_card.gd (from flew), card_book.gd
tests/      headless runner: odds, map rules, simulations, the save
```

- **A horde without nodes.** School fish live in packed arrays: CPU boids on
  a spatial hash, drawn with one MultiMesh per species and flew's swim
  shader. Target 1500 fish at 60 fps, within 2 ms of CPU. The beam (a
  capsule) and orbs (spheres) test against the hash; school fish have no
  physics bodies. Nodes only for elites and bosses, fewer than 50.
- **Sinking cards** are a pooled set of up to 64 at once, moved by one
  manager; no physics bodies.
- **The gambling and the map are pure logic, apart from their UI, and
  seeded.** Every system takes its random numbers from `Run`, in its own
  stream (map, drops, slot, shop), so a choice in one never shifts another.
  The same seed gives the same run: the Daily Dive, bug reports, and tests.
- **Data in spreadsheets**, as in flew: `fish_table.csv`, `card_effects.csv`,
  `relics.csv`, `bets.csv`, `events.csv`.
- **The odds shown come from the code that rolls.**
- **The save:** versioned JSON, written to a temporary file and renamed. A
  run in progress is saved at every node.
- **Assets:** flew's creatures are about 116 MB. Copy what's needed as it's
  needed; consider Git LFS for `.glb` and `.png` before the repo grows.
