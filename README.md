# whalelite

A 3D roguelike: you are the Crowned Whale, the boss of flew. Dive through
four seas on a branching chart. Kill fish with your water beam and orbs;
their cards sink, and you catch them in your belly. Blow, and magic circles
spin like a slot machine's reels over what you caught.

The design is in [DESIGN.md](DESIGN.md); the plan and where it stands in
[PLAN.md](PLAN.md).

## Play

Open the folder in Godot 4.6 and press F5 (main scene `game/main.tscn`).

| Action | Keys |
| --- | --- |
| Swim toward where you look | W A S D, mouse |
| Up, down | Shift, Ctrl |
| Water beam (spends air: surface to refill) | Hold left mouse |
| Water orbs | Hold right mouse to conjure, let go to fire |
| Surge (grabs cards on the way) | Space |
| Tail slap | Q |
| Blow: spin the slot (3+ cards in your belly) | E |
| Pause | Esc |

## Tests and tools

```bash
godot --headless --import
```

```bash
godot --headless --script res://tests/run_tests.gd
```

The tests check the hands, the odds shown against 100,000 spins, 2000 maps
against every map rule, sewing odds and saves.

`tools/autoplay.gd` runs the game by itself:

- `godot --path . -- --autoplay=feed --shots=<dir>` plays a fight and saves
  screenshots (`boss`, `map` and `casino` too).
- `godot --headless --path . -- --autoplay=bot` lets a bot play a Feeding
  Ground (`KIND=den` or `KIND=boss`, `SEA=0..3`) and prints how it went.
- `godot --headless --path . -- --autoplay=monkey` presses random buttons
  through every screen, to find errors (`MONKEY_SEED=n`). It writes to the
  game's save.

## Where things are

| Folder | What |
| --- | --- |
| `game/core/` | `rules.gd` (every number), `run.gd` (the run, autoload), `meta.gd` (the save, autoload), `card.gd`, `fish_db.gd` |
| `game/gamble/` | `hands.gd` (hands and their odds), `slot.gd` |
| `game/map/` | `map_gen.gd` (the seeded chart and its rules), `map_view.gd` |
| `game/fight/` | `fight.gd` (a fight), `whale.gd`, `swarm.gd` (schools, MultiMesh), `predator.gd`, `boss.gd`, `drops.gd` (sinking cards), `slot_show.gd`, `projectiles.gd`, `hud.gd` |
| `game/ui/`, `game/main.gd` | The screens, built in code |
| `game/fx/` | Shaders; `water_beam` and `magic_circle` are flew's |
| `game/sea/`, `assets/creatures/`, `data/fish_table.csv` | flew's fish models and table (38 models copied; copy more and they join) |
