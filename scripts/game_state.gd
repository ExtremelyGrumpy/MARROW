class_name PitGame
extends Node
## The run: rounds, spawning, payouts, multikills, mines, frenzy gold,
## win/lose. Owns the player and the run stats.

var state := "idle"  # idle | countdown | fight | cleared | shop | over
var round_num := 0
var round_active := false
var shop_open := false
var run_over := false
var victory := false
var autotest := false

var player: PitPlayer = null
var fx: Fx = null
var abilities: PitAbilities = null
var world: PitWorld = null

var run_time := 0.0
var kills := 0
var gold_earned := 0
var boss_ref: PitBoss = null

var _countdown := 0.0
var _countdown_tick := -1
var _wave_queue: Array = []
var _spawn_timer := 0.0
var _pending_spawns := 0
var _trickle_timer := 0.0
var _clear_timer := 0.0
var kill_times: Array = []
var mines: Array = []
var frenzy_gold_t := 1.0
var _crystal_round := 0

var _autotest_t := 0.5
var _autotest_i := 0

func _process(delta: float) -> void:
	if state == "idle" or state == "over":
		if autotest and state == "over":
			_autotest_finish()
		return
	run_time += delta
	match state:
		"countdown":
			_countdown -= delta
			var tick := int(ceil(_countdown))
			if tick != _countdown_tick and tick > 0:
				_countdown_tick = tick
				Events.announce.emit(str(tick), "")
			if _countdown <= 0.0:
				_start_round()
		"fight":
			_tick_fight(delta)
		"cleared":
			_clear_timer -= delta
			if _clear_timer <= 0.0:
				state = "shop"
				shop_open = true
				Events.shop_opened.emit()
	_tick_mines(delta)
	_tick_frenzy(delta)
	if autotest:
		_autotest_tick(delta)

# -- Run start -----------------------------------------------------------------

func start_run(weapon: String, tint: int, pname: String) -> void:
	Save.settings["player_name"] = pname
	Save.settings["tint"] = tint
	Save.save_settings()
	run_over = false
	victory = false
	round_num = 0
	kills = 0
	gold_earned = 0
	run_time = 0.0
	kill_times = []
	boss_ref = null
	player = PitPlayer.new()
	player.setup(weapon, self, tint)
	if autotest:
		player.max_hp = 800.0  # dummy bot must survive to exercise the late game
		player.hp = player.max_hp
	world.root.add_child(player)
	player.global_position = Vector3(0, 0.1, 4)
	player.died.connect(_on_unit_died)
	world.cam.target = player
	Events.announce.emit("ENTER THE PIT", "They killed the beast. Now entertain them.")
	state = "countdown"
	_countdown = 3.0
	_countdown_tick = -1
	Audio.play("round", -4.0)

# -- Rounds --------------------------------------------------------------------

func _start_round() -> void:
	round_num += 1
	round_active = true
	var waves: Array = Data.rounds[round_num - 1]
	_wave_queue = waves.duplicate(true)
	_spawn_timer = 0.6
	if round_num == 8:
		_spawn_boss()
		_trickle_timer = 12.0
	if round_num >= 2 and _crystal_round < round_num:
		_spawn_crystal()
		_crystal_round = round_num
	var flavor: String = Data.ROUND_FLAVOR[mini(round_num - 1, Data.ROUND_FLAVOR.size() - 1)]
	Events.announce.emit("ROUND %d" % round_num, flavor)
	Events.round_started.emit(round_num)
	Audio.play("round", -4.0)
	state = "fight"

func _tick_fight(delta: float) -> void:
	if _wave_queue.size() > 0:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			var wave: Array = _wave_queue.pop_front()
			for entry in wave:
				for i in int(entry[1]):
					spawn_enemy(entry[0])
			_spawn_timer = Data.WAVE_GAP
	if round_num == 8:
		_trickle_timer -= delta
		if _trickle_timer <= 0.0:
			_trickle_timer = 16.0
			if get_tree().get_nodes_in_group("enemies").size() < 6:
				spawn_enemy("thrall")
				spawn_enemy("thrall")
	if _wave_queue.is_empty() and _pending_spawns <= 0:
		var alive := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and not e.dead:
				alive += 1
		if alive == 0:
			_round_cleared()

func spawn_enemy(id: String, gate := -1) -> void:
	var g := gate if gate >= 0 else randi() % world.gates.size()
	var pos: Vector3 = world.gates[g]
	_pending_spawns += 1
	fx.telegraph(pos, 1.0, 1.1, Color(0.85, 0.2, 0.12))
	get_tree().create_timer(1.1).timeout.connect(_materialize.bind(id, pos))

func spawn_minions(n: int) -> void:
	for i in n:
		spawn_enemy("thrall")

func _materialize(id: String, pos: Vector3) -> void:
	_pending_spawns -= 1
	if run_over:
		return
	var e
	if id == "gorehide":
		e = PitBoss.new()
		e.setup_boss(self)
		boss_ref = e
		Events.boss_spawned.emit(e)
		Events.announce.emit("GOREHIDE", "Tyrant of the Pit")
		Audio.play("boss_roar", 0.0)
		Events.shake.emit(0.7)
	else:
		e = PitEnemy.new()
		e.setup(id, self)
	world.root.add_child(e)
	e.global_position = pos + Vector3(randf_range(-0.8, 0.8), 0.1, randf_range(-0.8, 0.8))
	e.died.connect(_on_unit_died)
	fx.burst(pos, Color(0.7, 0.2, 0.1), 10, 4.0, 0.4, 0.12)

func _spawn_boss() -> void:
	var pos: Vector3 = world.gates[randi() % world.gates.size()]
	_pending_spawns += 1
	fx.telegraph(pos, 3.0, 1.6, Color(0.9, 0.15, 0.1))
	get_tree().create_timer(1.6).timeout.connect(_materialize.bind("gorehide", pos))

func _spawn_crystal() -> void:
	var ang := randf() * TAU
	var r := randf_range(5.0, 11.0)
	var pos := Vector3(cos(ang) * r, 0, sin(ang) * r)
	var c := StaticBody3D.new()
	c.collision_layer = 1
	c.collision_mask = 0
	c.add_to_group("crystals")
	c.set_meta("amount", 1)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.55
	sh.height = 1.6
	cs.shape = sh
	cs.position.y = 0.8
	c.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.7, 1.6, 0.7)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.45, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.12)
	mat.emission_energy_multiplier = 1.6
	mi.material_override = mat
	mi.position.y = 0.8
	c.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.15)
	l.omni_range = 5.0
	l.light_energy = 1.2
	l.position.y = 1.4
	c.add_child(l)
	world.root.add_child(c)
	c.global_position = pos
	fx.ring(pos, 1.2, UiKit.AMBER, 0.8, 0.1)

# -- Kills / rewards --------------------------------------------------------------

func _on_unit_died(u) -> void:
	if u == player:
		_run_end(false)
		return
	if u.is_in_group("enemies"):
		kills += 1
		_multikill()
		if player != null and is_instance_valid(player):
			player.add_xp(u.xpg)
			fx.orb(u.global_position, "gold", u.goldg)
			if randf() < u.marrow_chance:
				fx.orb(u.global_position, "marrow", 1)
			var low_hp: bool = player.hp < player.max_hp * 0.3
			player.add_roar(6.0 + (8.0 if low_hp else 0.0))
		world.crowd.pulse(0.35)
		Audio.play_at("die", u.global_position, -6.0)
		fx.burst(u.global_position, Color(0.5, 0.15, 0.1), 12, 5.0, 0.5, 0.14)
		if u.is_boss:
			boss_ref = null
			Events.boss_gone.emit()
			for i in 5:
				fx.orb(u.global_position, "gold", 80)
			for i in 3:
				fx.orb(u.global_position, "marrow", 1)
			_run_end(true)

func _multikill() -> void:
	var now := run_time
	kill_times.append(now)
	kill_times = kill_times.filter(func(t): return now - t <= 3.0)
	var n := kill_times.size()
	if n >= 2:
		var txt: String = Data.MULTIKILL_NAMES[mini(n, 5)]
		Events.multikill.emit(txt)
		if player != null and is_instance_valid(player):
			player.add_gold(8 * n)
			player.add_roar(4.0 * (n - 1))
		world.crowd.pulse(0.6)

# -- Round clear / shop ------------------------------------------------------------

func _round_cleared() -> void:
	state = "cleared"
	round_active = false
	var g := 25 + round_num * 12
	var x := 20 + round_num * 6
	player.add_gold(g)
	player.add_xp(x)
	var extra := ""
	if round_num in [3, 5, 7]:
		player.add_marrow(1)
		extra = "   +1 marrow"
	Events.announce.emit("ROUND CLEARED", "+%d gold   +%d XP%s" % [g, x, extra])
	Events.round_cleared.emit(round_num)
	Audio.play("coin", -4.0)
	world.crowd.pulse(0.8)
	_clear_timer = 1.8

func continue_next() -> void:
	shop_open = false
	Events.shop_closed.emit()
	get_tree().paused = false
	state = "countdown"
	_countdown = 2.4
	_countdown_tick = -1

# -- Income ------------------------------------------------------------------------

func gold_mult() -> float:
	return 1.5 if (player != null and player.house == "coins") else 1.0

func add_mine() -> bool:
	if mines.size() >= 2:
		return false
	var pos: Vector3 = world.mine_spots[mines.size()]
	var m := Node3D.new()
	world.root.add_child(m)
	m.global_position = pos
	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.1
	cm.height = 0.5
	base.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.28, 0.24)
	mat.roughness = 0.9
	base.material_override = mat
	base.position.y = 0.25
	m.add_child(base)
	var hut := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 0.9, 1.0)
	hut.mesh = bm
	hut.material_override = mat
	hut.position.y = 0.95
	m.add_child(hut)
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	lamp.mesh = sm
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.3, 0.2, 0.1)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.7, 0.2)
	lamp_mat.emission_energy_multiplier = 1.8
	lamp.material_override = lamp_mat
	lamp.position.y = 1.6
	m.add_child(lamp)
	mines.append({"node": m, "t": 0.0})
	fx.ring(pos, 1.5, Color(1.0, 0.8, 0.3), 0.6, 0.1)
	Audio.play("build", -4.0)
	return true

func _tick_mines(delta: float) -> void:
	if not round_active or player == null or not is_instance_valid(player) or player.dead:
		return
	for m in mines:
		m["t"] += delta
		if float(m["t"]) >= 5.0:
			m["t"] = 0.0
			player.add_gold(4)
			fx.orb(m["node"].global_position + Vector3(0, 1.6, 0), "gold", 4, true)
			Audio.play_at("coin", m["node"].global_position, -14.0)

func on_frenzy_started() -> void:
	frenzy_gold_t = 0.2

func _tick_frenzy(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.dead:
		return
	if player.buffs.has("frenzy"):
		frenzy_gold_t -= delta
		if frenzy_gold_t <= 0.0:
			frenzy_gold_t = 1.0
			player.add_gold(6)
			for i in 3:
				fx.orb(world.crowd.random_stand_pos(), "gold", 2, true)
	Audio.set_crowd(0.25 + 0.75 * (player.roar / PitPlayer.ROAR_MAX))

# -- Run end ------------------------------------------------------------------------

func _run_end(vic: bool) -> void:
	if run_over:
		return
	run_over = true
	victory = vic
	state = "over"
	round_active = false
	shop_open = false
	Events.run_ended.emit(vic)
	if vic:
		Audio.play("victory", -2.0)
		Events.announce.emit("THE PIT FALLS SILENT", "Gorehide is slain. The captors are... quiet.")
	else:
		Audio.play("death", -2.0)
		Events.announce.emit("YOU HAVE FALLEN", "The pit drinks deep. Another will take your place.")

func score() -> int:
	var s := round_num * 150 + kills * 12
	if victory:
		s += 3000 + int(maxf(0.0, 2400.0 - run_time))
	return s

func run_stats() -> Dictionary:
	return {
		"name": Save.settings["player_name"],
		"tint": Save.settings["tint"],
		"victory": victory,
		"round": round_num,
		"kills": kills,
		"gold": gold_earned,
		"time": run_time,
		"score": score(),
	}

# -- Headless autotest (MARROW_AUTOTEST=weapon_id) -----------------------------------

func _autotest_tick(delta: float) -> void:
	_autotest_t -= delta
	if _autotest_t > 0.0:
		return
	_autotest_t = 0.6
	_autotest_i += 1
	if _autotest_i % 20 == 0:
		var dbg := ""
		if player and is_instance_valid(player):
			dbg = " ppos=(%.0f, %.0f) move=%s tgt=%s harv=%s ch=%.1f" % [player.global_position.x,
				player.global_position.z, str(player.has_move),
				str(player.attack_target != null and is_instance_valid(player.attack_target)),
				str(player.harvest_target != null and is_instance_valid(player.harvest_target)), player.channel_t]
			var n := 0
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and not e.dead:
					dbg += " | %s hp=%d d=%.1f e=(%.0f, %.0f)" % [e.eid, int(e.hp),
						player.global_position.distance_to(e.global_position),
						e.global_position.x, e.global_position.z]
					n += 1
					if n >= 3:
						break
		print("AUTOTEST t=%d state=%s round=%d hp=%d/%d gold=%d marrow=%d lvl=%d kills=%d%s" % [
			int(run_time), state, round_num, int(player.hp) if player and is_instance_valid(player) else -1,
			int(player.max_hp) if player and is_instance_valid(player) else -1,
			player.gold if player and is_instance_valid(player) else -1,
			player.marrow if player and is_instance_valid(player) else -1,
			player.level if player and is_instance_valid(player) else -1, kills, dbg])
	if player != null and is_instance_valid(player) and not player.dead and state == "fight":
		# harvest only when the pit is clear of living foes — same rule a human follows
		var harvesting := false
		var any_alive := false
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and not e.dead:
				any_alive = true
				break
		if not any_alive:
			for c in get_tree().get_nodes_in_group("crystals"):
				if is_instance_valid(c):
					harvesting = true
					if player.channel_t < 0.0:
						player.request_harvest(c)
					break
		if not harvesting:
			# kite like a terrified gladiator: wander, chase, cast
			if _autotest_i % 3 == 0:
				var ang := randf() * TAU
				var r := randf_range(3.0, 12.0)
				player.move_target = Vector3(cos(ang) * r, 0, sin(ang) * r)
				player.has_move = true
				player.attack_target = null
				player.harvest_target = null
			else:
				player.attack_target = player._nearest_enemy(30.0)
			player.try_cast(_autotest_i % 6)
		if _autotest_i % 5 == 0 and player.bomb_count > 0:
			player.throw_bomb()
		if player.hp < player.max_hp * 0.5 and player.potion_count > 0:
			player.drink_potion()
		if player.hp < player.max_hp * 0.6:
			player.heal(200.0)  # keep the dummy alive so the boss fight gets exercised
		if player.roar >= PitPlayer.ROAR_MAX:
			player.try_roar()
	if state == "shop":
		player.buy_item("potion")
		player.buy_stat("might")
		player.rank_up(0)
		player.rank_up(1)
		player.buy_item("gloves")
		player.upgrade_weapon()
		player.take_house("blood")
		player.trade_marrow()
		continue_next()
	if round_num == 8 and boss_ref != null and is_instance_valid(boss_ref) and run_time > 240.0:
		boss_ref.take_damage(99999.0, player)
	if run_time > 320.0:
		print("AUTOTEST TIMEOUT state=", state, " round=", round_num, " kills=", kills)
		get_tree().quit()

func _autotest_finish() -> void:
	print("AUTOTEST DONE victory=", victory, " round=", round_num, " kills=", kills,
		" gold=", gold_earned, " time=", int(run_time), " score=", score())
	get_tree().quit()
