extends Node
## Static data + tuning for MARROW: weapons, abilities, enemies, rounds,
## shop items, stats, houses. Also registers input actions at startup.

const ARENA_RADIUS := 16.0
const KEYS := ["Q", "W", "E", "R", "F", "G"]

const WAVE_GAP := 5.5
const ENEMY_HP_SCALE := 1.0
const ENEMY_DMG_SCALE := 1.0

const MARROW_WEAPON_COSTS := [3, 5, 7]
const WEAPON_TIER_NAMES := ["Pit-Forged", "Marrow-Etched", "Dragon-Bound", "Ossathar's Edge"]
const TRADE_GOLD := 120
const PERK_COST := 5

const ARMOR_TINTS := [
	Color(0.75, 0.70, 0.60),
	Color(0.52, 0.32, 0.20),
	Color(0.38, 0.40, 0.43),
	Color(0.62, 0.45, 0.20),
	Color(0.22, 0.20, 0.18),
]
const TINT_NAMES := ["Bone", "Rust", "Ash", "Bronze", "Charcoal"]

const MULTIKILL_NAMES := ["", "", "DOUBLE KILL", "TRIPLE KILL", "RAMPAGE", "MASSACRE"]

const ROUND_FLAVOR := [
	"Fresh meat for the pit.",
	"The captors lean closer.",
	"They smell gold on your blood.",
	"Something heavier walks below.",
	"The marrow hums louder.",
	"No one claps for the dying. They clap anyway.",
	"The ribs shake. The beast remembers.",
	"GOREHIDE. Tyrant of the Pit.",
]

# -- Weapons -------------------------------------------------------------------

const WEAPON_ORDER := ["bastion", "fang", "warden", "colossus", "herald"]

var weapons := {
	"bastion": {
		"name": "Shield & Mace", "tag": "Bulwark of the Houses",
		"desc": "Tanky, defensive, punishing counters. +40 max HP.",
		"damage": 14.0, "interval": 1.05, "range": 2.1, "speed": 5.8,
		"bonus_hp": 40.0, "cleave": 1, "dodge": 0.0, "roar_mult": 1.0,
		"color": Color(0.62, 0.68, 0.78),
	},
	"fang": {
		"name": "Twin Daggers", "tag": "Quick and cruel",
		"desc": "Fast, burst damage. 15% chance to dodge a hit.",
		"damage": 8.0, "interval": 0.55, "range": 1.8, "speed": 6.6,
		"bonus_hp": 0.0, "cleave": 1, "dodge": 0.15, "roar_mult": 1.0,
		"color": Color(0.90, 0.30, 0.25),
	},
	"warden": {
		"name": "Chain & Hook", "tag": "Drag them to ruin",
		"desc": "Pulls enemies, controls position. Long reach.",
		"damage": 12.0, "interval": 0.90, "range": 2.7, "speed": 6.0,
		"bonus_hp": 10.0, "cleave": 1, "dodge": 0.0, "roar_mult": 1.0,
		"color": Color(0.40, 0.70, 0.60),
	},
	"colossus": {
		"name": "Great Maul", "tag": "Slow. Heavy. Final.",
		"desc": "Slow, heavy, breaks terrain. Cleaves a second foe. +20 max HP.",
		"damage": 30.0, "interval": 1.60, "range": 2.3, "speed": 5.2,
		"bonus_hp": 20.0, "cleave": 2, "dodge": 0.0, "roar_mult": 1.0,
		"color": Color(0.85, 0.45, 0.20),
	},
	"herald": {
		"name": "War Horn & Spear", "tag": "The crowd loves you",
		"desc": "Rallies the crowd and builds Roar. +25% Roar gain.",
		"damage": 16.0, "interval": 1.00, "range": 2.9, "speed": 6.2,
		"bonus_hp": 0.0, "cleave": 1, "dodge": 0.0, "roar_mult": 1.25,
		"color": Color(0.95, 0.80, 0.40),
	},
}

# -- Abilities -----------------------------------------------------------------
# slot 0..5 -> keys Q W E R F G. "unlock_level" gates availability.
# "p" holds parameters; keys listed in "scales" grow 25% per rank (shop upgrade).

var abilities := {
	# ---- BASTION : Shield & Mace ----
	"bash": {"weapon": "bastion", "slot": 0, "name": "Shield Bash", "unlock_level": 1,
		"desc": "Smash ahead. Damage in an arc, stuns.", "cooldown": 6.0, "cast": "cone",
		"color": Color(0.62, 0.68, 0.78), "scales": ["damage"],
		"p": {"damage": 18.0, "range": 2.6, "arc": 95.0, "stun": 1.0}},
	"bulwark": {"weapon": "bastion", "slot": 1, "name": "Bulwark Stance", "unlock_level": 1,
		"desc": "Plant the shield. 55% less damage, slower, 5s.", "cooldown": 14.0, "cast": "buff",
		"color": Color(0.62, 0.68, 0.78), "scales": [],
		"p": {"duration": 5.0, "dr": 0.55, "move": 0.8}},
	"icounter": {"weapon": "bastion", "slot": 2, "name": "Iron Counter", "unlock_level": 2,
		"desc": "Parry window. If struck: blast damage + stun nearby.", "cooldown": 12.0, "cast": "counter",
		"color": Color(0.55, 0.80, 0.95), "scales": ["damage"],
		"p": {"duration": 1.6, "damage": 30.0, "stun": 1.2, "radius": 3.2}},
	"aegis": {"weapon": "bastion", "slot": 3, "name": "Aegis Ring", "unlock_level": 3,
		"desc": "Shockwave around you. Knocks foes back, brief invuln.", "cooldown": 16.0, "cast": "aoe_self",
		"color": Color(0.62, 0.68, 0.78), "scales": ["damage"],
		"p": {"damage": 22.0, "radius": 3.2, "knock": 8.0}},
	"quake": {"weapon": "bastion", "slot": 4, "name": "Mace Quake", "unlock_level": 4,
		"desc": "Slam the ground at the cursor. Damage + slow.", "cooldown": 18.0, "cast": "aoe_point",
		"color": Color(0.80, 0.70, 0.50), "scales": ["damage"],
		"p": {"damage": 38.0, "radius": 3.0, "range": 8.0, "slow": 0.35, "slow_dur": 2.0}},
	"unbreak": {"weapon": "bastion", "slot": 5, "name": "Unbreakable", "unlock_level": 5,
		"desc": "6s: 70% less damage, heal 8 HP/s, slightly slower.", "cooldown": 30.0, "cast": "buff",
		"color": Color(1.00, 0.90, 0.50), "scales": [],
		"p": {"duration": 6.0, "dr": 0.7, "heal": 8.0, "move": 0.9}},

	# ---- FANG : Twin Daggers ----
	"flurry": {"weapon": "fang", "slot": 0, "name": "Flurry", "unlock_level": 1,
		"desc": "Next 4 basic attacks strike twice.", "cooldown": 10.0, "cast": "buff",
		"color": Color(0.90, 0.30, 0.25), "scales": [],
		"p": {"duration": 5.0, "hits": 4.0}},
	"shadowstep": {"weapon": "fang", "slot": 1, "name": "Shadowstep", "unlock_level": 1,
		"desc": "Blink through foes toward the cursor, cutting them.", "cooldown": 8.0, "cast": "dash",
		"color": Color(0.60, 0.45, 0.75), "scales": ["damage"],
		"p": {"distance": 8.0, "damage": 22.0}},
	"fan": {"weapon": "fang", "slot": 2, "name": "Fan of Knives", "unlock_level": 2,
		"desc": "Blades burst out in all directions.", "cooldown": 9.0, "cast": "aoe_self",
		"color": Color(0.90, 0.30, 0.25), "scales": ["damage"],
		"p": {"damage": 16.0, "radius": 4.0}},
	"hemorr": {"weapon": "fang", "slot": 3, "name": "Hemorrhage", "unlock_level": 3,
		"desc": "Open the target: bleeding damage over time, stacks x3.", "cooldown": 7.0, "cast": "dot",
		"color": Color(0.85, 0.15, 0.15), "scales": ["dps"],
		"p": {"dps": 6.0, "duration": 5.0}},
	"adren": {"weapon": "fang", "slot": 4, "name": "Adrenal Rush", "unlock_level": 4,
		"desc": "5s: +45% attack speed, +15% move speed.", "cooldown": 16.0, "cast": "buff",
		"color": Color(1.00, 0.55, 0.30), "scales": [],
		"p": {"duration": 5.0, "atk": 1.45, "move": 1.15}},
	"cuts": {"weapon": "fang", "slot": 5, "name": "Thousand Cuts", "unlock_level": 5,
		"desc": "3s storm: slice a random nearby foe every 0.25s.", "cooldown": 26.0, "cast": "channel",
		"color": Color(0.90, 0.30, 0.25), "scales": ["damage"],
		"p": {"duration": 3.0, "damage": 9.0, "radius": 3.8, "tick": 0.25}},

	# ---- WARDEN : Chain & Hook ----
	"hook": {"weapon": "warden", "slot": 0, "name": "Hook", "unlock_level": 1,
		"desc": "Yank the nearest foe ahead to you. Damage + stun.", "cooldown": 8.0, "cast": "hook",
		"color": Color(0.40, 0.70, 0.60), "scales": ["damage"],
		"p": {"damage": 14.0, "range": 7.0, "arc": 18.0, "stun": 0.6}},
	"lash": {"weapon": "warden", "slot": 1, "name": "Chain Lash", "unlock_level": 1,
		"desc": "Crack the chain in a line. Damage + slow.", "cooldown": 9.0, "cast": "line",
		"color": Color(0.40, 0.70, 0.60), "scales": ["damage"],
		"p": {"damage": 20.0, "length": 9.0, "width": 1.4, "slow": 0.4, "slow_dur": 2.0}},
	"snare": {"weapon": "warden", "slot": 2, "name": "Snare Trap", "unlock_level": 2,
		"desc": "Place a trap that roots the first foe to step on it.", "cooldown": 12.0, "cast": "trap",
		"color": Color(0.70, 0.75, 0.45), "scales": ["damage"],
		"p": {"damage": 15.0, "root": 2.5, "range": 8.0, "max": 2.0}},
	"whirl": {"weapon": "warden", "slot": 3, "name": "Whirl Drag", "unlock_level": 3,
		"desc": "Spin the chain: drag all nearby foes to you. Damage.", "cooldown": 15.0, "cast": "pull",
		"color": Color(0.40, 0.70, 0.60), "scales": ["damage"],
		"p": {"damage": 18.0, "radius": 5.0}},
	"anchor": {"weapon": "warden", "slot": 4, "name": "Anchor", "unlock_level": 4,
		"desc": "Root yourself 4s: 50% less damage, damaging aura.", "cooldown": 16.0, "cast": "buff",
		"color": Color(0.55, 0.60, 0.70), "scales": ["aura_dps"],
		"p": {"duration": 4.0, "dr": 0.5, "aura_dps": 8.0, "aura_radius": 3.0}},
	"reel": {"weapon": "warden", "slot": 5, "name": "Reel of Ruin", "unlock_level": 5,
		"desc": "Reel every foe near the cursor into one point. Stun.", "cooldown": 26.0, "cast": "aoe_point",
		"color": Color(0.40, 0.70, 0.60), "scales": ["damage"],
		"p": {"damage": 30.0, "radius": 4.0, "range": 10.0, "stun": 1.2}},

	# ---- COLOSSUS : Great Maul ----
	"maulsmash": {"weapon": "colossus", "slot": 0, "name": "Maul Smash", "unlock_level": 1,
		"desc": "Heavy overhead arc. Big damage, knocks back.", "cooldown": 7.0, "cast": "cone",
		"color": Color(0.85, 0.45, 0.20), "scales": ["damage"],
		"p": {"damage": 40.0, "range": 2.9, "arc": 110.0, "knock": 3.0}},
	"seismic": {"weapon": "colossus", "slot": 1, "name": "Seismic Slam", "unlock_level": 1,
		"desc": "Leap-slam at the cursor. Damage + stun.", "cooldown": 13.0, "cast": "aoe_point",
		"color": Color(0.85, 0.45, 0.20), "scales": ["damage"],
		"p": {"damage": 34.0, "radius": 3.5, "range": 7.0, "stun": 0.8}},
	"crater": {"weapon": "colossus", "slot": 2, "name": "Crater", "unlock_level": 2,
		"desc": "Break terrain: leave a crater that slows foes, 6s.", "cooldown": 15.0, "cast": "terrain",
		"color": Color(0.55, 0.40, 0.28), "scales": ["damage"],
		"p": {"damage": 22.0, "radius": 3.2, "range": 9.0, "slow": 0.5, "duration": 6.0}},
	"titan": {"weapon": "colossus", "slot": 3, "name": "Titan Swing", "unlock_level": 3,
		"desc": "Colossal sweep. Huge damage, hurls foes away.", "cooldown": 18.0, "cast": "cone",
		"color": Color(1.00, 0.60, 0.25), "scales": ["damage"],
		"p": {"damage": 55.0, "range": 3.0, "arc": 140.0, "knock": 7.0}},
	"momentum": {"weapon": "colossus", "slot": 4, "name": "Momentum", "unlock_level": 4,
		"desc": "Wind up: your next basic attack hits for triple.", "cooldown": 14.0, "cast": "buff",
		"color": Color(1.00, 0.75, 0.30), "scales": [],
		"p": {"duration": 6.0}},
	"earthbreak": {"weapon": "colossus", "slot": 5, "name": "Earthbreaker", "unlock_level": 5,
		"desc": "Shatter the pit: damage, knockback, rubble blocks paths.", "cooldown": 28.0, "cast": "aoe_self",
		"color": Color(0.85, 0.45, 0.20), "scales": ["damage"],
		"p": {"damage": 50.0, "radius": 6.0, "knock": 9.0, "rubble": 3.0}},

	# ---- HERALD : War Horn & Spear ----
	"skewer": {"weapon": "herald", "slot": 0, "name": "Skewer", "unlock_level": 1,
		"desc": "Thrust through everything in a line.", "cooldown": 6.0, "cast": "line",
		"color": Color(0.95, 0.80, 0.40), "scales": ["damage"],
		"p": {"damage": 24.0, "length": 9.0, "width": 1.2}},
	"warcry": {"weapon": "herald", "slot": 1, "name": "War Cry", "unlock_level": 1,
		"desc": "Terrify nearby foes and rile the crowd. +Roar.", "cooldown": 12.0, "cast": "roar",
		"color": Color(1.00, 0.70, 0.25), "scales": ["damage"],
		"p": {"roar": 15.0, "fear": 2.0, "damage": 6.0, "radius": 6.0}},
	"phalanx": {"weapon": "herald", "slot": 2, "name": "Phalanx", "unlock_level": 2,
		"desc": "Brace: block frontal hits for 1.5s and counter-thrust.", "cooldown": 12.0, "cast": "counter",
		"color": Color(0.85, 0.85, 0.70), "scales": ["damage"],
		"p": {"duration": 1.5, "damage": 25.0, "stun": 0.6}},
	"rally": {"weapon": "herald", "slot": 3, "name": "Rally Horn", "unlock_level": 3,
		"desc": "Blast the horn: +Roar, +gold, 5s attack speed.", "cooldown": 20.0, "cast": "rally",
		"color": Color(1.00, 0.85, 0.30), "scales": [],
		"p": {"roar": 35.0, "gold": 20.0, "duration": 5.0, "atk": 1.3}},
	"impale": {"weapon": "herald", "slot": 4, "name": "Impale", "unlock_level": 4,
		"desc": "Hurl the spear, pinning everything in its path.", "cooldown": 10.0, "cast": "line",
		"color": Color(0.95, 0.80, 0.40), "scales": ["damage"],
		"p": {"damage": 30.0, "length": 12.0, "width": 1.0}},
	"stampede": {"weapon": "herald", "slot": 5, "name": "Stampede", "unlock_level": 5,
		"desc": "Charge through foes, goring each. Builds Roar.", "cooldown": 24.0, "cast": "dash",
		"color": Color(1.00, 0.70, 0.25), "scales": ["damage"],
		"p": {"distance": 10.0, "damage": 18.0, "roar": 3.0}},
}

# -- Enemies -------------------------------------------------------------------

var enemy_types := {
	"thrall": {"name": "Pit Thrall", "hp": 45.0, "damage": 8.0, "interval": 1.1,
		"range": 1.9, "speed": 4.3, "xp": 12, "gold": 7, "marrow": 0.0,
		"scale": 1.0, "kind": "melee", "color": Color(0.45, 0.28, 0.20)},
	"slinger": {"name": "Ash Slinger", "hp": 32.0, "damage": 7.0, "interval": 1.7,
		"range": 11.0, "speed": 3.8, "xp": 14, "gold": 10, "marrow": 0.0,
		"scale": 0.95, "kind": "ranged", "color": Color(0.62, 0.58, 0.52)},
	"spearman": {"name": "House Spearman", "hp": 70.0, "damage": 13.0, "interval": 1.3,
		"range": 2.5, "speed": 4.7, "xp": 18, "gold": 12, "marrow": 0.0,
		"scale": 1.05, "kind": "melee", "color": Color(0.35, 0.34, 0.38)},
	"brute": {"name": "Rib Brute", "hp": 220.0, "damage": 22.0, "interval": 1.8,
		"range": 2.2, "speed": 3.1, "xp": 40, "gold": 30, "marrow": 0.6,
		"scale": 1.45, "kind": "brute", "color": Color(0.30, 0.18, 0.14)},
	"gorehide": {"name": "Gorehide", "hp": 2600.0, "damage": 30.0, "interval": 1.6,
		"range": 3.1, "speed": 3.6, "xp": 250, "gold": 400, "marrow": 0.0,
		"scale": 2.3, "kind": "boss", "color": Color(0.16, 0.10, 0.09)},
}

# -- Rounds --------------------------------------------------------------------
# Each round is a list of waves; each wave is a list of [enemy_id, count].

var rounds := [
	[[["thrall", 4]]],
	[[["thrall", 4]], [["thrall", 2], ["slinger", 1]]],
	[[["thrall", 4]], [["slinger", 2], ["spearman", 1]], [["thrall", 2], ["spearman", 1]]],
	[[["thrall", 3], ["slinger", 1]], [["brute", 1], ["thrall", 2]], [["spearman", 2]]],
	[[["thrall", 5]], [["slinger", 2], ["brute", 1]], [["thrall", 3], ["brute", 1]]],
	[[["spearman", 3], ["slinger", 2]], [["brute", 2]], [["thrall", 4], ["spearman", 2]]],
	[[["thrall", 6], ["slinger", 2]], [["spearman", 3], ["brute", 2]], [["thrall", 4], ["slinger", 2], ["brute", 1]]],
	[],  # Round 8: the boss, plus a trickle of adds handled by the game.
]

# -- Shop ----------------------------------------------------------------------

var items := [
	{"id": "potion", "name": "Health Potion", "desc": "Drink with 1. Restores 60 HP.", "cost": 45, "kind": "potion", "max": 5},
	{"id": "bomb", "name": "Pit Bomb", "desc": "Throw with 2. Big blast, knocks foes back.", "cost": 55, "kind": "bomb", "max": 6},
	{"id": "gloves", "name": "Gloves of Swiftness", "desc": "+15% attack speed. Stacks up to 3.", "cost": 90, "kind": "gloves", "max": 3},
	{"id": "wrath", "name": "Scroll of Wrath", "desc": "+3 damage. Stacks up to 5.", "cost": 80, "kind": "wrath", "max": 5},
	{"id": "heart", "name": "Idol of the Heart", "desc": "+25 max HP and heals 25.", "cost": 75, "kind": "heart", "max": 5},
	{"id": "mine", "name": "Gold Mine", "desc": "Digs 4 gold every 5s during rounds. Max 2.", "cost": 130, "kind": "mine", "max": 2},
]

var stats_def := [
	{"id": "might", "name": "Might", "desc": "+3 damage per rank.", "cost": 60, "step": 40, "max": 8},
	{"id": "alacrity", "name": "Alacrity", "desc": "+5% attack speed per rank.", "cost": 55, "step": 40, "max": 8},
	{"id": "swiftness", "name": "Swiftness", "desc": "+4% move speed per rank.", "cost": 50, "step": 35, "max": 8},
	{"id": "vigor", "name": "Vigor", "desc": "+25 max HP and +0.4 HP/s per rank.", "cost": 65, "step": 40, "max": 8},
]

var houses := [
	{"id": "coins", "name": "House of Coin", "desc": "All gold income +50% for the rest of the run."},
	{"id": "blood", "name": "House of Blood", "desc": "Heal for 12% of all damage you deal."},
	{"id": "roar", "name": "House of Thunder", "desc": "+50% Roar gain from everything."},
]

# -- Helpers -------------------------------------------------------------------

func abilities_for(weapon_id: String) -> Array:
	var out := []
	for id in abilities:
		if abilities[id]["weapon"] == weapon_id:
			out.append(id)
	out.sort_custom(func(a, b): return abilities[a]["slot"] < abilities[b]["slot"])
	return out

func xp_to_next(level: int) -> int:
	return 50 + 40 * (level - 1)

func item_def(id: String) -> Dictionary:
	for d in items:
		if d["id"] == id:
			return d
	return {}

func house_def(id: String) -> Dictionary:
	for h in houses:
		if h["id"] == id:
			return h
	return {}

func _ready() -> void:
	_register_keys()

func _register_keys() -> void:
	var bindings := {
		"ability_1": KEY_Q, "ability_2": KEY_W, "ability_3": KEY_E,
		"ability_4": KEY_R, "ability_5": KEY_F, "ability_6": KEY_G,
		"roar": KEY_SPACE, "potion": KEY_1, "bomb": KEY_2,
		"help": KEY_H, "pause": KEY_ESCAPE,
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = bindings[action]
		InputMap.action_add_event(action, ev)
