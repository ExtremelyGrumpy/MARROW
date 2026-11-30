# MARROW

*They killed the beast and built a pit inside its ribs. Now you fight for their pleasure.*

A single-player strategic gladiator arena game set inside the carcass of **Ossathar, the slain dragon**. Fight through the Marrow Pit, earn gold, build your champion, and survive as long as you can. Built with **Godot 4** (tested on 4.4.1).

This is a playable vertical slice of the *Marrow* one-pager (v1): one pit, one run, five weapons, a crowd that roars, and a tyrant at the bottom of it.

---

## Running it

1. Install [Godot 4.4+](https://godotengine.org/download) (standard build, no .NET needed).
2. Open Godot → **Import** → select this folder's `project.godot`.
3. Press **F5** (Play).

Or from a terminal:

```
godot --path .
```

## Controls

| Input | Action |
|---|---|
| Left / Right click | Move · click a foe to attack it |
| **Q W E R F G** | Your weapon's six abilities (unlock as you level) |
| **SPACE** | Unleash the Roar when the meter is full |
| **1** / **2** | Drink Health Potion / throw Pit Bomb at cursor |
| Click a glowing crystal | Walk to it and hold still 3s to harvest marrow |
| **ESC** / **H** | Pause / Help |

## The loop (from the one-pager)

1. **Fight a round** in the arena (8 rounds; the last wakes **GOREHIDE, Tyrant of the Pit**).
2. **Earn gold** from kills, round payouts, the crowd, and **gold mines** you build in the pit.
3. **Spend gold** between rounds: potions, bombs, Gloves of Swiftness, Scrolls of Wrath, idols, ability ranks.
4. **Gain XP** and spend it on stats: Might, Alacrity, Swiftness, Vigor.
5. **Spend marrow** carefully — it is rare: upgrade your weapon (+35% damage, three tiers), trade it to the captors for gold, or swear it to a **House** for a permanent run perk (Coin / Blood / Thunder).
6. Repeat until you die or the final boss falls. You're ranked on the local **leaderboard** by score (victory, speed, kills).

**Signature mechanic — Roar:** stylish and risky play (kills, multi-kills, kills at low HP, bombs, harvesting) fills the crowd's Roar meter. Unleash it for a 6-second frenzy and the captors throw coins into the pit.

## The five starter weapons

| Weapon | Style | Passive |
|---|---|---|
| **Shield & Mace** | Tanky, defensive, counters | +40 max HP |
| **Twin Daggers** | Fast, burst damage | 15% dodge |
| **Chain & Hook** | Pulls enemies, controls position | Long reach |
| **Great Maul** | Slow, heavy, breaks terrain (craters, rubble) | Cleaves, +20 HP |
| **War Horn & Spear** | Rallies the crowd, builds Roar | +25% Roar gain |

Each has **6 abilities** that unlock at levels 1, 1, 2, 3, 4 and 5 — 30 abilities total. Ability ranks (up to 5) are bought with gold and add +25% to damage-scaling effects per rank.

## Answers the prototype makes to the one-pager's open questions

- **Shop contents & prices** — see `scripts/data.gd` → `items` (potion 45g, bomb 55g, gloves 90g, wrath scroll 80g, idol 75g, gold mine 130g).
- **Ability unlocks** — by XP level (1/1/2/3/4/5); the "other way to upgrade" is buying ability **ranks** with gold in the market.
- Everything is data-driven in `scripts/data.gd`, so rebalancing is one-file work.

## Project layout

```
marrow/
├── project.godot          # Godot 4.4, Forward+, autoloads
├── scenes/main.tscn       # single scene; everything else is built in code
├── assets/sfx/*.wav       # procedurally generated sounds (see tools/gen_sfx.py)
├── tools/gen_sfx.py       # regenerates all audio (python tools/gen_sfx.py)
└── scripts/
    ├── data.gd            # ALL tuning: weapons, 30 abilities, enemies, rounds, shop
    ├── game_state.gd      # run flow: rounds, waves, payouts, mines, win/lose
    ├── player.gd          # movement, attacks, buffs, economy, harvesting
    ├── abilities.gd       # ability executor + traps/craters/rubble
    ├── enemy.gd / boss.gd # AI (melee/ranged/brute) and Gorehide
    ├── unit.gd            # base combatant: HP, statuses, death
    ├── world_builder.gd   # the pit: ribs, veins, stands, gates, lighting
    ├── fx.gd              # numbers, rings, telegraphs, orbs, projectiles
    ├── hud.gd / shop_ui.gd / screens.gd  # UI layers
    └── main.gd            # bootstrap + wiring
```

## Headless smoke test

The project ships with a self-playing test bot (kites, casts, shops, force-kills the boss):

```
MARROW_AUTOTEST=1 godot --headless --path . 
```

It prints progress and `AUTOTEST DONE victory=...` when the run ends, so you can verify the whole loop without a display.

## Deliberately out of scope (per the one-pager's "later")

- Co-op / PvP, fallen-fighter revival
- The 30-second appearance customizer (a simple armor-tint picker is included instead)
- Real navigation meshes (movement is direct steering + physics, which suits a flat pit)
- Story campaign — this is the repeatable arena run
