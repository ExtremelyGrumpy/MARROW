class_name PitPlayer
extends PitUnit
## The gladiator. Click-to-move, click-to-attack, six weapon abilities,
## XP/gold/marrow economy, buffs, Roar, harvesting and shopping.

const ROAR_MAX := 100.0
const CHANNEL_TIME := 3.0

var weapon_id := "bastion"
var wdef: Dictionary = {}
var level := 1
var xp_total := 0
var xp_bank := 0
var gold := 60
var marrow := 0
var roar := 0.0

var buffs := {}          # id -> {t: float, stats: Dictionary}
var slots := []          # 6 x {id, def, cd_left, rank}
var potion_count := 0
var bomb_count := 0
var gloves := 0
var wrath := 0
var might := 0
var alacrity := 0
var swiftness := 0
var vigor := 0
var weapon_tier := 0
var house := ""

# orders
var move_target := Vector3.ZERO
var has_move := false
var attack_target: PitUnit = null
var harvest_target: Node = null
var channel_t := -1.0

var flurry_left := 0
var weapon_pivot: Node3D = null
var weapon_mats: Array = []
var crystal_label: Label3D = null

var _atk_timer := 0.0
var _swing_tween: Tween = null
var _cuts_acc := 0.0
var _aura_acc := 0.0

# -- Setup ---------------------------------------------------------------------

func setup(weapon: String, g: Node, tint_idx: int) -> void:
	game = g
	team = "player"
	add_to_group("player")
	weapon_id = weapon
	wdef = Data.weapons[weapon]
	display_name = "You"
	max_hp = 100.0 + float(wdef["bonus_hp"])
	hp = max_hp
	base_damage = float(wdef["damage"])
	attack_interval = float(wdef["interval"])
	attack_range = float(wdef["range"])
	move_speed = float(wdef["speed"])
	var tint: int = clampi(tint_idx, 0, Data.ARMOR_TINTS.size() - 1)
	setup_body(0.42, 1.5, Data.ARMOR_TINTS[tint], Color(1.0, 0.63, 0.16))
	# always show the gladiator's marker ring
	_bar_shown = true
	if _bar_root:
		_bar_root.visible = true
	_build_weapon()
	_init_slots()

func _build_weapon() -> void:
	weapon_pivot = Node3D.new()
	weapon_pivot.position = Vector3(0.32, 1.15, 0.1)
	body_root.add_child(weapon_pivot)
	var col: Color = wdef["color"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.5
	mat.metallic = 0.4
	weapon_mats = [mat]
	match weapon_id:
		"bastion":
			_weapon_part(weapon_pivot, Vector3(0.0, -0.15, 0.0), Vector3(0.06, 0.8, 0.06), mat)  # mace handle
			var head := _weapon_part(weapon_pivot, Vector3(0.0, 0.3, 0.0), Vector3(0.26, 0.26, 0.26), mat)
			head.scale = Vector3.ONE
			var shield := StandardMaterial3D.new()
			shield.albedo_color = Color(0.5, 0.52, 0.58)
			shield.roughness = 0.6
			weapon_mats.append(shield)
			var s := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.08, 0.7, 0.55)
			s.mesh = bm
			s.material_override = shield
			s.position = Vector3(-0.55, 0.0, 0.05)
			weapon_pivot.add_child(s)
		"fang":
			_weapon_part(weapon_pivot, Vector3(0.05, -0.1, 0.35), Vector3(0.05, 0.05, 0.55), mat)
			_weapon_part(weapon_pivot, Vector3(-0.15, -0.1, 0.35), Vector3(0.05, 0.05, 0.55), mat)
		"warden":
			_weapon_part(weapon_pivot, Vector3(0.0, -0.1, 0.3), Vector3(0.06, 0.06, 0.5), mat)
			var hook := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.1
			tm.outer_radius = 0.18
			hook.mesh = tm
			hook.material_override = mat
			hook.position = Vector3(0, -0.1, 0.62)
			hook.rotation.x = PI * 0.5
			weapon_pivot.add_child(hook)
		"colossus":
			_weapon_part(weapon_pivot, Vector3(0.0, -0.25, 0.0), Vector3(0.09, 1.1, 0.09), mat)
			_weapon_part(weapon_pivot, Vector3(0.0, 0.42, 0.0), Vector3(0.55, 0.4, 0.4), mat)
		"herald":
			_weapon_part(weapon_pivot, Vector3(0.0, 0.0, 0.45), Vector3(0.05, 0.05, 1.7), mat)
			var tip := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.07
			cm.height = 0.3
			tip.mesh = cm
			tip.material_override = mat
			tip.position = Vector3(0, 0, 1.4)
			tip.rotation.x = PI * 0.5
			weapon_pivot.add_child(tip)
			var horn := MeshInstance3D.new()
			var tm2 := TorusMesh.new()
			tm2.inner_radius = 0.12
			tm2.outer_radius = 0.2
			horn.mesh = tm2
			horn.material_override = mat
			horn.position = Vector3(0, 0, -0.42)
			horn.rotation.x = PI * 0.5
			weapon_pivot.add_child(horn)

func _weapon_part(parent: Node3D, pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _apply_weapon_tint() -> void:
	for m in weapon_mats:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.55, 0.12)
		m.emission_energy_multiplier = 0.4 + 0.6 * weapon_tier
		m.albedo_color = m.albedo_color.lerp(Color(1.0, 0.6, 0.2), 0.25)

func _init_slots() -> void:
	slots.clear()
	var ids: Array = Data.abilities_for(weapon_id)
	for i in 6:
		var id: String = ids[i]
		var def: Dictionary = Data.abilities[id].duplicate()
		def["id"] = id
		slots.append({"id": id, "def": def, "cd_left": 0.0, "rank": 1})

# -- Input ---------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if game == null or game.run_over or dead:
		return
	if game.shop_open or get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			_handle_click(event.position)
	elif event is InputEventKey and event.pressed:
		if event.is_action_pressed("ability_1"):
			try_cast(0)
		elif event.is_action_pressed("ability_2"):
			try_cast(1)
		elif event.is_action_pressed("ability_3"):
			try_cast(2)
		elif event.is_action_pressed("ability_4"):
			try_cast(3)
		elif event.is_action_pressed("ability_5"):
			try_cast(4)
		elif event.is_action_pressed("ability_6"):
			try_cast(5)
		elif event.is_action_pressed("roar"):
			try_roar()
		elif event.is_action_pressed("potion"):
			drink_potion()
		elif event.is_action_pressed("bomb"):
			throw_bomb()

func _handle_click(screen_pos: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var space := get_world_3d().direct_space_state
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 80.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var col = hit["collider"]
		if col.is_in_group("enemies") and not col.dead:
			attack_target = col
			has_move = false
			harvest_target = null
			if channel_t >= 0.0:
				cancel_harvest("")
			return
		if col.is_in_group("crystals"):
			request_harvest(col)
			return
	# otherwise: move to the ground point
	var p = _mouse_ground_point()
	if p == null:
		return
	var pos: Vector3 = p
	var flat := Vector2(pos.x, pos.z)
	var rad: float = Data.ARENA_RADIUS - 0.8
	if flat.length() > rad:
		flat = flat.normalized() * rad
		pos = Vector3(flat.x, 0.0, flat.y)
	if channel_t >= 0.0:
		cancel_harvest("Moved")
	move_target = pos
	has_move = true
	attack_target = null
	harvest_target = null
	game.fx.click_marker(pos)

func _mouse_ground_point():
	# In headless autotest there is no mouse: aim at the nearest enemy instead.
	if game != null and game.autotest:
		var e := _nearest_enemy(40.0)
		if e != null:
			return e.global_position
		return global_position + aim_dir() * 3.0
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var mp := get_viewport().get_mouse_position()
	var origin := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	var plane := Plane(Vector3.UP, 0.0)
	var hit = plane.intersects_ray(origin, dir)
	if typeof(hit) == TYPE_NIL:
		return null
	return hit

func _aim_pos(max_range := 100.0) -> Vector3:
	var p = _mouse_ground_point()
	if p == null:
		return global_position + aim_dir() * 3.0
	var pos: Vector3 = p
	var d := pos - global_position
	d.y = 0.0
	if d.length() > max_range:
		d = d.normalized() * max_range
		pos = global_position + d
	return pos

# -- Movement / attack brain -----------------------------------------------------

func _ai_move(_delta: float) -> Vector3:
	if channel_t >= 0.0:
		_tick_channel(_delta)
		return Vector3.ZERO
	if buffs.has("anchor"):
		return Vector3.ZERO
	if attack_target != null:
		if not is_instance_valid(attack_target) or attack_target.dead:
			attack_target = null
		else:
			var to := attack_target.global_position - global_position
			to.y = 0.0
			if to.length() <= attack_range * 0.92:
				has_face_target = true
				face_target = attack_target.global_position
				return Vector3.ZERO
			return to.normalized() * effective_speed()
	if has_move:
		var to := move_target - global_position
		to.y = 0.0
		if to.length() < 0.25:
			has_move = false
			_after_move_arrive()
			return Vector3.ZERO
		return to.normalized() * effective_speed()
	if game and not game.run_over:
		var e := _nearest_enemy(5.5)
		if e != null:
			attack_target = e
	return Vector3.ZERO

func _after_move_arrive() -> void:
	if harvest_target != null and is_instance_valid(harvest_target):
		if global_position.distance_to(harvest_target.global_position) < 2.4:
			channel_t = 0.0
			has_move = false

func _nearest_enemy(max_dist: float) -> PitUnit:
	var best: PitUnit = null
	var bd := max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = e
	return best

func _enemy_near(aim: Vector3) -> PitUnit:
	var best: PitUnit = null
	var bd := 1.8
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = aim.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = e
	if best != null:
		return best
	return _nearest_enemy(3.5)

# -- Per-frame -----------------------------------------------------------------

func _process(delta: float) -> void:
	if dead:
		return
	_tick_buffs(delta)
	for s in slots:
		s["cd_left"] = maxf(0.0, float(s["cd_left"]) - delta)
	_tick_regen(delta)
	_tick_cuts(delta)
	_tick_aura(delta)
	if channel_t < 0.0 and attack_target != null and is_instance_valid(attack_target) and not attack_target.dead:
		if global_position.distance_to(attack_target.global_position) <= attack_range * 1.05:
			_atk_timer -= delta
			if _atk_timer <= 0.0:
				_atk_timer = eff_interval()
				_basic_attack()

func _tick_buffs(delta: float) -> void:
	var expired := []
	for id in buffs:
		buffs[id]["t"] -= delta
		if float(buffs[id]["t"]) <= 0.0:
			expired.append(id)
	for id in expired:
		buffs.erase(id)

func _tick_regen(delta: float) -> void:
	var r := 0.6 + 0.4 * vigor + _sum_buff_stat("heal_s")
	if r > 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + r * delta)

func _tick_cuts(delta: float) -> void:
	if not buffs.has("cuts") or game == null:
		return
	var st: Dictionary = buffs["cuts"]["stats"]
	_cuts_acc += delta
	if _cuts_acc < float(st.get("tick", 0.25)):
		return
	_cuts_acc = 0.0
	var list = game.abilities.enemies_in_radius(global_position, float(st.get("cuts_radius", 3.8)))
	if list.is_empty():
		return
	var e = list[randi() % list.size()]
	var dmg: float = float(st.get("cuts_dmg", 9.0)) * ability_power()
	e.take_damage(dmg, self, Vector3.ZERO, {"color": wdef["color"]})
	on_damage_dealt(dmg)
	game.fx.slash(e.global_position, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(), wdef["color"], 0.8)

func _tick_aura(delta: float) -> void:
	if not buffs.has("anchor") or game == null:
		return
	_aura_acc += delta
	if _aura_acc < 0.5:
		return
	_aura_acc = 0.0
	var st: Dictionary = buffs["anchor"]["stats"]
	var radius := float(st.get("aura_radius", 3.0))
	var dps := float(st.get("aura_dps", 8.0)) * ability_power() * 0.5
	for e in game.abilities.enemies_in_radius(global_position, radius):
		e.take_damage(dps, self, Vector3.ZERO, {"color": wdef["color"], "silent_num": true})
		on_damage_dealt(dps)
	game.fx.ring(global_position, radius, wdef["color"], 0.45, 0.06)

# -- Combat --------------------------------------------------------------------

func _basic_attack() -> void:
	if attack_target == null or not is_instance_valid(attack_target) or attack_target.dead:
		return
	_swing()
	Audio.play_at("swing", global_position, -8.0)
	var dmg := eff_damage()
	var big := false
	if buffs.has("momentum"):
		dmg *= 3.0
		buffs.erase("momentum")
		big = true
	var hits := 1
	if buffs.has("flurry") and flurry_left > 0:
		hits = 2
		flurry_left -= 1
	for i in hits:
		attack_target.take_damage(dmg, self, _dir_to(attack_target), {"color": Color(1, 0.95, 0.85), "big": big})
		on_damage_dealt(dmg)
	if int(wdef["cleave"]) > 1:
		for e in game.abilities.enemies_in_radius(attack_target.global_position, 2.2):
			if e != attack_target:
				e.take_damage(dmg * 0.5, self, _dir_to(e), {"color": wdef["color"]})
				on_damage_dealt(dmg * 0.5)
	add_roar(0.8)

func _swing() -> void:
	if weapon_pivot == null:
		return
	if _swing_tween and _swing_tween.is_valid():
		_swing_tween.kill()
	weapon_pivot.rotation.x = 0.6
	_swing_tween = create_tween()
	_swing_tween.tween_property(weapon_pivot, "rotation:x", -1.5, 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_swing_tween.tween_property(weapon_pivot, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func take_damage(amount: float, source = null, hit_dir := Vector3.ZERO, opts := {}) -> float:
	if dead:
		return 0.0
	# dodge (Fang)
	if randf() < float(wdef["dodge"]):
		if game and game.fx:
			game.fx.dmg_num(global_position, "DODGE", Color(0.6, 0.9, 1.0))
		return 0.0
	# counters (Iron Counter / Phalanx)
	if buffs.has("counter") and source != null and source is PitUnit:
		var c: Dictionary = buffs["counter"]["stats"]["counter"]
		var ok := true
		if bool(c.get("frontal", false)):
			var to_att: Vector3 = source.global_position - global_position
			to_att.y = 0.0
			ok = to_att.normalized().dot(aim_dir()) > 0.1
		if ok:
			buffs.erase("counter")
			_respond_counter(c, source)
			return 0.0
	var final := amount * (1.0 - buff_dr())
	if channel_t >= 0.0:
		cancel_harvest("Interrupted!")
	if final > 0.0:
		Audio.play_at("hurt", global_position, -6.0)
		Events.shake.emit(minf(0.4, final / 80.0))
	return super.take_damage(final, source, hit_dir, opts)

func _respond_counter(c: Dictionary, source) -> void:
	var col: Color = Color(0.6, 0.9, 1.0)
	Audio.play("cast", -4.0, 1.2)
	if bool(c.get("thrust", false)):
		if is_instance_valid(source):
			var dmg: float = float(c.get("damage", 25.0)) * ability_power()
			source.take_damage(dmg, self, Vector3.ZERO, {"color": col, "big": true})
			on_damage_dealt(dmg)
			game.fx.slash(source.global_position, _dir_to(source), col, 1.0)
	else:
		var radius := float(c.get("radius", 3.2))
		game.fx.ring(global_position, radius, col, 0.45, 0.15)
		game.fx.burst(global_position + Vector3(0, 1.0, 0), col, 14, 7.0, 0.4, 0.12)
		for e in game.abilities.enemies_in_radius(global_position, radius):
			var dmg2: float = float(c.get("damage", 30.0)) * ability_power()
			e.take_damage(dmg2, self, Vector3.ZERO, {"color": col})
			on_damage_dealt(dmg2)
			e.apply_stun(float(c.get("stun", 1.0)))

func on_damage_dealt(amount: float) -> void:
	if house == "blood":
		heal(amount * 0.12)

# -- Stats ---------------------------------------------------------------------

func buff_mult(key: String) -> float:
	var m := 1.0
	for id in buffs:
		var st: Dictionary = buffs[id].get("stats", {})
		m *= float(st.get(key, 1.0))
	return m

func buff_dr() -> float:
	var d := 0.0
	for id in buffs:
		var st: Dictionary = buffs[id].get("stats", {})
		d += float(st.get("dr", 0.0))
	return minf(d, 0.85)

func _sum_buff_stat(key: String) -> float:
	var s := 0.0
	for id in buffs:
		var st: Dictionary = buffs[id].get("stats", {})
		s += float(st.get(key, 0.0))
	return s

func add_buff(id: String, dur: float, stats: Dictionary) -> void:
	buffs[id] = {"t": dur, "stats": stats}

func eff_damage() -> float:
	var d := base_damage + level * 1.0 + might * 3.0 + wrath * 3.0
	return d * ability_power()

func ability_power() -> float:
	return (1.0 + 0.35 * weapon_tier) * buff_mult("dmg")

func eff_interval() -> float:
	var iv := attack_interval / (1.0 + 0.05 * alacrity) / (1.0 + 0.15 * gloves)
	return iv / maxf(0.2, buff_mult("atk"))

func eff_speed() -> float:
	return move_speed * (1.0 + 0.04 * swiftness) * maxf(0.3, buff_mult("move"))

# -- Resources -----------------------------------------------------------------

func add_gold(n: int) -> void:
	var g := int(round(n * (1.5 if house == "coins" else 1.0)))
	gold += g
	if game:
		game.gold_earned += g
	Events.gold_changed.emit(gold)

func spend_gold(n: int) -> bool:
	if gold < n:
		return false
	gold -= n
	Events.gold_changed.emit(gold)
	return true

func add_marrow(n: int) -> void:
	marrow += n
	Events.marrow_changed.emit(marrow)

func add_xp(n: int) -> void:
	xp_total += n
	xp_bank += n
	var leveled := false
	while xp_total >= _cum_for(level + 1):
		level += 1
		leveled = true
		max_hp += 5.0
		base_damage += 1.0
		hp = minf(max_hp, hp + 30.0)
	if leveled:
		var unlocked := []
		for s in slots:
			var def: Dictionary = s["def"]
			if int(def["unlock_level"]) == level:
				unlocked.append("%s [%s]" % [def["name"], Data.KEYS[int(def["slot"])]])
		var sub := "  ·  ".join(unlocked) if unlocked.size() > 0 else ""
		Events.announce.emit("LEVEL %d" % level, sub)
		Audio.play("cast", -4.0, 1.25)
	Events.xp_changed.emit(xp_bank, level)

func _cum_for(l: int) -> int:
	var c := 0
	for i in range(1, l):
		c += Data.xp_to_next(i)
	return c

func spend_xp(n: int) -> bool:
	if xp_bank < n:
		return false
	xp_bank -= n
	Events.xp_changed.emit(xp_bank, level)
	return true

# -- Roar ----------------------------------------------------------------------

func add_roar(n: float) -> void:
	if roar >= ROAR_MAX:
		return
	var mult := float(wdef["roar_mult"]) * (1.5 if house == "roar" else 1.0)
	roar = minf(ROAR_MAX, roar + n * mult)
	if roar >= ROAR_MAX:
		Audio.play("cast", -8.0, 0.8)

func try_roar() -> void:
	if roar < ROAR_MAX or dead or game == null:
		return
	roar = 0.0
	add_buff("frenzy", 6.0, {"atk": 1.4, "dmg": 1.25, "move": 1.2})
	Events.announce.emit("THE CROWD ROARS", "Frenzy! The captors throw coins.")
	Audio.play("roar", 0.0)
	Events.shake.emit(0.7)
	game.fx.ring(global_position, 6.0, UiKit.AMBER, 0.7, 0.2)
	game.world.crowd.pulse(1.0)
	game.on_frenzy_started()

# -- Consumables ---------------------------------------------------------------

func drink_potion() -> void:
	if potion_count <= 0 or dead:
		return
	potion_count -= 1
	heal(60.0, true)
	Audio.play("potion", -4.0)
	if game:
		game.fx.burst(global_position, Color(0.4, 0.9, 0.4), 10, 3.0, 0.4, 0.1)

func throw_bomb() -> void:
	if bomb_count <= 0 or dead or game == null:
		return
	bomb_count -= 1
	var aim := _aim_pos(12.0)
	Audio.play("cast", -8.0, 0.7)
	game.fx.lob_bomb(global_position + Vector3(0, 1.4, 0), aim, 0.75, Color(0.2, 0.18, 0.16),
		func(): game.abilities.explode_bomb(self, aim, 110.0 * ability_power()))

# -- Abilities -----------------------------------------------------------------

func try_cast(i: int) -> void:
	if dead or game == null or game.run_over:
		return
	if game.shop_open or get_tree().paused:
		return
	if i < 0 or i >= slots.size():
		return
	var s: Dictionary = slots[i]
	var def: Dictionary = s["def"]
	if level < int(def["unlock_level"]):
		return
	if float(s["cd_left"]) > 0.0:
		return
	if channel_t >= 0.0:
		cancel_harvest("Moved")
	var aim := _aim_pos()
	var target := _enemy_near(aim)
	var ok: bool = game.abilities.cast(self, def, int(s["rank"]), aim, target)
	if ok:
		s["cd_left"] = float(def["cooldown"])
		Audio.play("cast", -10.0, randf_range(0.95, 1.1))

# -- Harvesting ------------------------------------------------------------------

func request_harvest(crystal: Node) -> void:
	harvest_target = crystal
	has_move = true
	attack_target = null
	move_target = crystal.global_position
	if channel_t >= 0.0:
		cancel_harvest("")

func cancel_harvest(reason: String) -> void:
	if channel_t < 0.0:
		return
	channel_t = -1.0
	harvest_target = null
	if crystal_label != null and is_instance_valid(crystal_label):
		crystal_label.queue_free()
	crystal_label = null
	if reason != "" and game and game.fx:
		game.fx.dmg_num(global_position, reason, Color(1, 0.4, 0.3))

func _tick_channel(delta: float) -> void:
	if game == null or harvest_target == null or not is_instance_valid(harvest_target):
		cancel_harvest("")
		return
	channel_t += delta
	var frac: float = clampf(channel_t / CHANNEL_TIME, 0.0, 1.0)
	if crystal_label == null:
		crystal_label = Label3D.new()
		crystal_label.font_size = 44
		crystal_label.pixel_size = 0.005
		crystal_label.modulate = UiKit.AMBER
		crystal_label.outline_size = 10
		crystal_label.outline_modulate = Color(0, 0, 0, 0.9)
		crystal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		crystal_label.no_depth_test = true
		harvest_target.add_child(crystal_label)
		crystal_label.position = Vector3(0, 2.3, 0)
	crystal_label.text = "HARVESTING %d%%" % int(frac * 100)
	if channel_t >= CHANNEL_TIME:
		var amt := 1
		if harvest_target.has_meta("amount"):
			amt = int(harvest_target.get_meta("amount"))
		var pos: Vector3 = harvest_target.global_position
		harvest_target.queue_free()
		add_marrow(amt)
		add_gold(15)
		add_roar(5.0)
		Audio.play("marrow", -2.0)
		Events.announce.emit("MARROW HARVESTED", "+%d marrow, the captors narrow their eyes." % amt)
		game.fx.burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.55, 0.1), 16, 5.0, 0.6, 0.12)
		game.fx.ring(pos, 2.0, Color(1.0, 0.55, 0.1), 0.6, 0.14)
		cancel_harvest("")

# -- Shop purchases --------------------------------------------------------------

func _stat_count(id: String) -> int:
	match id:
		"might": return might
		"alacrity": return alacrity
		"swiftness": return swiftness
		"vigor": return vigor
	return 0

func buy_stat(id: String) -> bool:
	var def := {}
	for d in Data.stats_def:
		if d["id"] == id:
			def = d
	if def.is_empty():
		return false
	var count := _stat_count(id)
	if count >= int(def["max"]):
		return false
	var cost := int(def["cost"]) + int(def["step"]) * count
	if not spend_xp(cost):
		return false
	match id:
		"might": might += 1
		"alacrity": alacrity += 1
		"swiftness": swiftness += 1
		"vigor":
			vigor += 1
			max_hp += 25.0
			hp += 25.0
	Audio.play("coin", -8.0, 0.8)
	return true

func buy_item(id: String) -> bool:
	var def := Data.item_def(id)
	if def.is_empty():
		return false
	match id:
		"potion":
			if potion_count >= int(def["max"]) or not spend_gold(int(def["cost"])):
				return false
			potion_count += 1
		"bomb":
			if bomb_count >= int(def["max"]) or not spend_gold(int(def["cost"])):
				return false
			bomb_count += 1
		"gloves":
			if gloves >= int(def["max"]) or not spend_gold(int(def["cost"])):
				return false
			gloves += 1
		"wrath":
			if wrath >= int(def["max"]) or not spend_gold(int(def["cost"])):
				return false
			wrath += 1
		"heart":
			if not spend_gold(int(def["cost"])):
				return false
			max_hp += 25.0
			hp += 25.0
		"mine":
			if not spend_gold(int(def["cost"])):
				return false
			if not game.add_mine():
				gold += int(def["cost"])
				Events.gold_changed.emit(gold)
				return false
	Audio.play("coin", -6.0, 0.9)
	return true

func rank_up(i: int) -> bool:
	if i < 0 or i >= slots.size():
		return false
	var s: Dictionary = slots[i]
	var def: Dictionary = s["def"]
	if level < int(def["unlock_level"]):
		return false
	var rank := int(s["rank"])
	if rank >= 5:
		return false
	var cost := 70 + 70 * (rank - 1)
	if not spend_gold(cost):
		return false
	s["rank"] = rank + 1
	Audio.play("cast", -6.0, 1.1)
	return true

func upgrade_weapon() -> bool:
	if weapon_tier >= 3:
		return false
	var cost: int = Data.MARROW_WEAPON_COSTS[weapon_tier]
	if marrow < cost:
		return false
	marrow -= cost
	Events.marrow_changed.emit(marrow)
	weapon_tier += 1
	_apply_weapon_tint()
	Events.announce.emit(Data.WEAPON_TIER_NAMES[weapon_tier], "Your %s drinks the marrow. +35%% damage." % wdef["name"])
	Audio.play("marrow", 0.0)
	return true

func trade_marrow() -> bool:
	if marrow < 1:
		return false
	marrow -= 1
	Events.marrow_changed.emit(marrow)
	add_gold(Data.TRADE_GOLD)
	Audio.play("coin", -4.0)
	return true

func take_house(id: String) -> bool:
	if house != "":
		return false
	if marrow < Data.PERK_COST:
		return false
	marrow -= Data.PERK_COST
	Events.marrow_changed.emit(marrow)
	house = id
	var def := Data.house_def(id)
	Events.announce.emit(def["name"], def["desc"])
	Audio.play("horn", -4.0)
	return true
