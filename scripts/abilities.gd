class_name PitAbilities
extends Node
## Executes the 30 weapon abilities; manages traps, craters and rubble.

var game: Node = null
var traps: Array = []    # {node, pos, arm, damage, root, color}
var craters: Array = []  # {pos, radius, slow, until, node}
var t := 0.0

func _process(delta: float) -> void:
	t += delta
	_tick_traps()
	_tick_craters()

func _tick_traps() -> void:
	var i := traps.size() - 1
	while i >= 0:
		var tr: Dictionary = traps[i]
		var n: Node3D = tr["node"]
		if not is_instance_valid(n):
			traps.remove_at(i)
			i -= 1
			continue
		if t >= float(tr["arm"]):
			var sprung := false
			for e in game.get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and not e.dead and e.global_position.distance_to(tr["pos"]) < 1.1:
					e.take_damage(float(tr["damage"]), game.player, Vector3.ZERO, {"color": tr["color"]})
					e.apply_root(float(tr["root"]))
					game.fx.burst(tr["pos"], tr["color"], 10, 4.0, 0.35, 0.1)
					n.queue_free()
					traps.remove_at(i)
					sprung = true
					break
			if sprung:
				i -= 1
				continue
		i -= 1

func _tick_craters() -> void:
	var i := craters.size() - 1
	while i >= 0:
		var c: Dictionary = craters[i]
		if t >= float(c["until"]):
			if is_instance_valid(c["node"]):
				c["node"].queue_free()
			craters.remove_at(i)
			i -= 1
			continue
		for e in game.get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and not e.dead and e.global_position.distance_to(c["pos"]) < float(c["radius"]):
				e.apply_slow(float(c["slow"]), 0.12)
		i -= 1

# -- Queries ---------------------------------------------------------------------

func enemies_in_radius(pos: Vector3, r: float) -> Array:
	var out := []
	for e in game.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(pos) <= r:
			out.append(e)
	return out

func enemies_in_cone(from: Vector3, dir: Vector3, max_range: float, arc_deg: float) -> Array:
	var out := []
	var cos_half := cos(deg_to_rad(arc_deg * 0.5))
	for e in game.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: Vector3 = e.global_position - from
		d.y = 0.0
		var dist := d.length()
		if dist > max_range or dist < 0.001:
			continue
		if d.normalized().dot(dir) >= cos_half:
			out.append(e)
	return out

func enemies_in_line(from: Vector3, dir: Vector3, length: float, width: float) -> Array:
	var out := []
	for e in game.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: Vector3 = e.global_position - from
		d.y = 0.0
		var along := d.dot(dir)
		if along < -0.4 or along > length:
			continue
		var perp := (d - dir * along).length()
		if perp <= width * 0.5 + 0.35:
			out.append(e)
	return out

# -- Helpers -----------------------------------------------------------------------

func sc(def: Dictionary, key: String, rank: int) -> float:
	var p: Dictionary = def["p"]
	var base := float(p.get(key, 0.0))
	var scales: Array = def.get("scales", [])
	if scales.has(key):
		base *= 1.0 + 0.25 * (rank - 1)
	return base

func _aim_dir(pl: PitPlayer, aim_pos: Vector3) -> Vector3:
	var d := aim_pos - pl.global_position
	d.y = 0.0
	if d.length() < 0.4:
		return pl.aim_dir()
	return d.normalized()

func _clamp_arena(p: Vector3) -> Vector3:
	var r := Data.ARENA_RADIUS - 1.0
	var f := Vector2(p.x, p.z)
	if f.length() > r:
		f = f.normalized() * r
	return Vector3(f.x, 0.0, f.y)

func deal(pl: PitPlayer, e, amount: float, col: Color, from_pos: Vector3, big := false) -> void:
	var dmg := amount * pl.ability_power()
	e.take_damage(dmg, pl, (e.global_position - from_pos).normalized(), {"color": col, "big": big})
	pl.on_damage_dealt(dmg)

func _aoe_point(pl: PitPlayer, def: Dictionary, rank: int, dir: Vector3, col: Color, stun := false) -> void:
	var fx: Fx = game.fx
	var qpos := pl.global_position + dir * minf(sc(def, "range", rank), pl.global_position.distance_to(pl._aim_pos()))
	qpos = _clamp_arena(qpos)
	var radius := sc(def, "radius", rank)
	fx.ring(qpos, radius, col, 0.5, 0.2)
	fx.burst(qpos + Vector3(0, 0.4, 0), col, 14, 7.0, 0.5, 0.14)
	Audio.play("hit", 0.0, 0.6)
	Events.shake.emit(0.4)
	for e in enemies_in_radius(qpos, radius):
		deal(pl, e, sc(def, "damage", rank), col, qpos, true)
		if stun:
			e.apply_stun(sc(def, "stun", rank))
		else:
			e.apply_slow(sc(def, "slow", rank), sc(def, "slow_dur", rank))

func _cone_attack(pl: PitPlayer, def: Dictionary, rank: int, dir: Vector3, col: Color) -> void:
	var fx: Fx = game.fx
	fx.slash(pl.global_position + Vector3(0, 1.0, 0), dir, col, 1.2 + rank * 0.1)
	Audio.play("hit", -4.0, 0.8)
	for e in enemies_in_cone(pl.global_position, dir, sc(def, "range", rank), sc(def, "arc", rank)):
		deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
		if def["p"].has("knock"):
			e.kb += dir * sc(def, "knock", rank)
		if def["p"].has("stun"):
			e.apply_stun(sc(def, "stun", rank))

func _line_attack(pl: PitPlayer, def: Dictionary, rank: int, dir: Vector3, col: Color) -> void:
	var fx: Fx = game.fx
	var length := sc(def, "length", rank)
	var width := sc(def, "width", rank)
	for e in enemies_in_line(pl.global_position, dir, length, width):
		deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
		if def["p"].has("slow"):
			e.apply_slow(sc(def, "slow", rank), sc(def, "slow_dur", rank))
	fx.line_fx(pl.global_position + Vector3(0, 1.1, 0), pl.global_position + dir * length + Vector3(0, 1.1, 0), col, width * 0.5, 0.3)
	Audio.play("swing", -3.0, 0.9)

# -- The big switch ------------------------------------------------------------------

func cast(pl: PitPlayer, def: Dictionary, rank: int, aim_pos: Vector3, target) -> bool:
	var id: String = def["id"]
	var col: Color = def["color"]
	var fx: Fx = game.fx
	var dir := _aim_dir(pl, aim_pos)
	match id:
		"bash":
			_cone_attack(pl, def, rank, dir, col)
			return true
		"bulwark":
			pl.add_buff("bulwark", sc(def, "duration", rank), {"dr": sc(def, "dr", rank), "move": sc(def, "move", rank)})
			fx.ring(pl.global_position, 1.6, col, 0.6, 0.12)
			return true
		"icounter":
			pl.add_buff("counter", sc(def, "duration", rank), {"counter": {
				"damage": sc(def, "damage", rank), "stun": sc(def, "stun", rank),
				"radius": sc(def, "radius", rank), "frontal": false, "thrust": false}})
			fx.ring(pl.global_position, 1.2, Color(0.6, 0.9, 1.0), 0.4, 0.1)
			return true
		"aegis":
			fx.ring(pl.global_position, sc(def, "radius", rank), col, 0.5, 0.18)
			fx.burst(pl.global_position + Vector3(0, 1, 0), col, 16, 8.0, 0.4, 0.12)
			Audio.play("hit", -2.0, 0.7)
			for e in enemies_in_radius(pl.global_position, sc(def, "radius", rank)):
				deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
				e.kb += (e.global_position - pl.global_position).normalized() * sc(def, "knock", rank)
			pl.add_buff("aegis_flash", 0.5, {"dr": 0.9})
			return true
		"quake":
			_aoe_point(pl, def, rank, dir, col, false)
			return true
		"unbreak":
			pl.add_buff("unbreak", sc(def, "duration", rank), {"dr": sc(def, "dr", rank), "heal_s": sc(def, "heal", rank), "move": sc(def, "move", rank)})
			fx.ring(pl.global_position, 2.0, Color(1.0, 0.9, 0.5), 0.7, 0.16)
			return true
		"flurry":
			pl.add_buff("flurry", sc(def, "duration", rank), {})
			pl.flurry_left = int(sc(def, "hits", rank))
			return true
		"shadowstep":
			var dist := minf(sc(def, "distance", rank), pl.global_position.distance_to(aim_pos))
			var dest := _clamp_arena(pl.global_position + dir * maxf(dist, 1.0))
			for e in enemies_in_line(pl.global_position, dir, pl.global_position.distance_to(dest) + 0.8, 1.4):
				deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
			fx.line_fx(pl.global_position + Vector3(0, 1.0, 0), dest + Vector3(0, 1.0, 0), col, 0.35, 0.3)
			fx.burst(pl.global_position + Vector3(0, 1.0, 0), Color(0.4, 0.4, 0.5), 8, 3.0, 0.3, 0.1)
			pl.global_position = dest
			return true
		"fan":
			fx.ring(pl.global_position, sc(def, "radius", rank), col, 0.4, 0.14)
			Audio.play("swing", -2.0, 1.3)
			for e in enemies_in_radius(pl.global_position, sc(def, "radius", rank)):
				deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
			return true
		"hemorr":
			if target == null or not is_instance_valid(target):
				return false
			target.apply_bleed(sc(def, "dps", rank), sc(def, "duration", rank))
			fx.dmg_num(target.global_position, "BLEED", col)
			return true
		"adren":
			pl.add_buff("adren", sc(def, "duration", rank), {"atk": sc(def, "atk", rank), "move": sc(def, "move", rank)})
			fx.burst(pl.global_position + Vector3(0, 1.2, 0), col, 10, 3.0, 0.4, 0.1)
			return true
		"cuts":
			pl.add_buff("cuts", sc(def, "duration", rank), {"cuts_dmg": sc(def, "damage", rank), "cuts_radius": sc(def, "radius", rank), "tick": sc(def, "tick", rank)})
			return true
		"hook":
			var list := enemies_in_cone(pl.global_position, dir, sc(def, "range", rank), sc(def, "arc", rank))
			if list.is_empty():
				return false
			list.sort_custom(func(a, b): return a.global_position.distance_to(pl.global_position) < b.global_position.distance_to(pl.global_position))
			var e = list[0]
			deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
			e.apply_stun(sc(def, "stun", rank))
			var pull: Vector3 = pl.global_position - e.global_position
			pull.y = 0.0
			e.kb += pull.normalized() * 26.0
			fx.line_fx(pl.global_position + Vector3(0, 1.1, 0), e.global_position + Vector3(0, 1.0, 0), col, 0.12, 0.25)
			return true
		"lash":
			_line_attack(pl, def, rank, dir, col)
			return true
		"snare":
			var tpos := pl.global_position + dir * minf(sc(def, "range", rank), pl.global_position.distance_to(aim_pos))
			tpos = _clamp_arena(tpos)
			if traps.size() >= int(sc(def, "max", rank)):
				var old: Node3D = traps[0]["node"]
				if is_instance_valid(old):
					old.queue_free()
				traps.pop_front()
			traps.append({"node": _make_trap_node(tpos, col), "pos": tpos, "arm": t + 0.6,
				"damage": sc(def, "damage", rank), "root": sc(def, "root", rank), "color": col})
			return true
		"whirl":
			for e in enemies_in_radius(pl.global_position, sc(def, "radius", rank)):
				deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
				var pull2: Vector3 = pl.global_position - e.global_position
				pull2.y = 0.0
				e.kb += pull2.normalized() * 20.0
			fx.ring(pl.global_position, sc(def, "radius", rank), col, 0.5, 0.2)
			Audio.play("swing", 0.0, 0.7)
			return true
		"anchor":
			pl.add_buff("anchor", sc(def, "duration", rank), {"dr": sc(def, "dr", rank), "aura_dps": sc(def, "aura_dps", rank), "aura_radius": sc(def, "aura_radius", rank)})
			fx.ring(pl.global_position, sc(def, "aura_radius", rank), col, 0.6, 0.14)
			return true
		"reel":
			var rpos := pl.global_position + dir * minf(sc(def, "range", rank), pl.global_position.distance_to(aim_pos))
			rpos = _clamp_arena(rpos)
			for e in enemies_in_radius(rpos, sc(def, "radius", rank)):
				deal(pl, e, sc(def, "damage", rank), col, rpos)
				e.apply_stun(sc(def, "stun", rank))
				var pull3: Vector3 = rpos - e.global_position
				pull3.y = 0.0
				e.kb += pull3.normalized() * minf(pull3.length() * 6.0, 30.0)
			fx.ring(rpos, sc(def, "radius", rank), col, 0.6, 0.2)
			return true
		"maulsmash":
			_cone_attack(pl, def, rank, dir, col)
			Events.shake.emit(0.3)
			return true
		"seismic":
			_aoe_point(pl, def, rank, dir, col, true)
			return true
		"crater":
			var cpos := pl.global_position + dir * minf(sc(def, "range", rank), pl.global_position.distance_to(aim_pos))
			cpos = _clamp_arena(cpos)
			for e in enemies_in_radius(cpos, sc(def, "radius", rank)):
				deal(pl, e, sc(def, "damage", rank), col, cpos)
			var node := fx.long_disc(cpos, sc(def, "radius", rank), sc(def, "duration", rank), Color(0.25, 0.12, 0.06))
			craters.append({"pos": cpos, "radius": sc(def, "radius", rank), "slow": sc(def, "slow", rank),
				"until": t + sc(def, "duration", rank), "node": node})
			Audio.play("hit", -2.0, 0.5)
			Events.shake.emit(0.4)
			return true
		"titan":
			_cone_attack(pl, def, rank, dir, col)
			Events.shake.emit(0.45)
			return true
		"momentum":
			pl.add_buff("momentum", sc(def, "duration", rank), {})
			fx.dmg_num(pl.global_position, "MOMENTUM", col)
			return true
		"earthbreak":
			for e in enemies_in_radius(pl.global_position, sc(def, "radius", rank)):
				deal(pl, e, sc(def, "damage", rank), col, pl.global_position, true)
				e.kb += (e.global_position - pl.global_position).normalized() * sc(def, "knock", rank)
			spawn_rubble(pl.global_position, int(sc(def, "rubble", rank)))
			fx.ring(pl.global_position, sc(def, "radius", rank), col, 0.6, 0.24)
			fx.burst(pl.global_position + Vector3(0, 0.5, 0), Color(0.45, 0.4, 0.34), 22, 9.0, 0.6, 0.18)
			Audio.play("hit", 2.0, 0.45)
			Events.shake.emit(0.7)
			return true
		"skewer":
			_line_attack(pl, def, rank, dir, col)
			return true
		"warcry":
			for e in enemies_in_radius(pl.global_position, sc(def, "radius", rank)):
				e.apply_fear(sc(def, "fear", rank))
				deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
			pl.add_roar(sc(def, "roar", rank))
			fx.ring(pl.global_position, sc(def, "radius", rank), Color(1.0, 0.8, 0.3), 0.6, 0.2)
			Audio.play("horn", -4.0)
			game.world.crowd.pulse(0.5)
			return true
		"phalanx":
			pl.add_buff("counter", sc(def, "duration", rank), {"counter": {
				"damage": sc(def, "damage", rank), "stun": sc(def, "stun", rank),
				"radius": 2.4, "frontal": true, "thrust": true}})
			fx.ring(pl.global_position, 1.1, col, 0.4, 0.1)
			return true
		"rally":
			pl.add_roar(sc(def, "roar", rank))
			pl.add_gold(int(sc(def, "gold", rank)))
			pl.add_buff("rally", sc(def, "duration", rank), {"atk": sc(def, "atk", rank)})
			for i in 6:
				fx.orb(game.world.crowd.random_stand_pos(), "gold", 2.0, true)
			fx.ring(pl.global_position, 4.0, Color(1.0, 0.85, 0.3), 0.7, 0.18)
			Audio.play("horn", 0.0)
			game.world.crowd.pulse(0.9)
			Events.announce.emit("THE CROWD THROWS COINS", "")
			return true
		"impale":
			_line_attack(pl, def, rank, dir, col)
			fx.spear_visual(pl.global_position + Vector3(0, 1.1, 0), dir, sc(def, "length", rank), Color(0.9, 0.85, 0.7))
			return true
		"stampede":
			var dist2 := minf(sc(def, "distance", rank), pl.global_position.distance_to(aim_pos))
			var dest2 := _clamp_arena(pl.global_position + dir * maxf(dist2, 1.0))
			for e in enemies_in_line(pl.global_position, dir, pl.global_position.distance_to(dest2) + 1.0, 1.6):
				deal(pl, e, sc(def, "damage", rank), col, pl.global_position)
				e.kb += dir * 3.0
				pl.add_roar(sc(def, "roar", rank))
			fx.line_fx(pl.global_position + Vector3(0, 1.0, 0), dest2 + Vector3(0, 1.0, 0), col, 0.5, 0.35)
			pl.global_position = dest2
			Audio.play("horn", -6.0, 1.2)
			return true
	return true

# -- Placed things -------------------------------------------------------------------

func _make_trap_node(pos: Vector3, col: Color) -> Node3D:
	var root := Node3D.new()
	game.world.root.add_child(root)
	root.global_position = pos
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.7
	rim.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.8
	rim.material_override = mat
	rim.position.y = 0.04
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rim)
	return root

func spawn_rubble(pos: Vector3, count := 3) -> void:
	for i in count:
		var ang := randf() * TAU
		var r := randf_range(0.5, 1.8)
		var spot := pos + Vector3(cos(ang) * r, 0, sin(ang) * r)
		# never bury a unit inside a boulder
		var blocked := false
		for u in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(u) and not u.dead and u.global_position.distance_to(spot) < 1.4:
				blocked = true
				break
		if game.player != null and is_instance_valid(game.player) and game.player.global_position.distance_to(spot) < 1.4:
			blocked = true
		if blocked:
			continue
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.75
		shape.height = 1.3
		cs.shape = shape
		cs.position.y = 0.65
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.45
		m.bottom_radius = 0.75
		m.height = 1.3
		m.radial_segments = 6
		mi.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.36, 0.33, 0.30)
		mat.roughness = 0.95
		mi.material_override = mat
		mi.position.y = 0.65
		b.add_child(mi)
		game.world.root.add_child(b)
		b.global_position = spot
		b.scale = Vector3(0.2, 0.1, 0.2)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(19.0)
		tw.tween_property(b, "scale", Vector3(0.01, 0.01, 0.01), 0.6)
		tw.tween_callback(b.queue_free)

func _dir_from(from: Vector3, to: Vector3, fallback := Vector3.FORWARD) -> Vector3:
	var d := to - from
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else fallback

func explode_bomb(pl: PitPlayer, pos: Vector3, dmg: float) -> void:
	var n := 0
	for e in enemies_in_radius(pos, 3.5):
		var dir := _dir_from(pos, e.global_position, Vector3.FORWARD)
		e.take_damage(dmg, pl, dir, {"color": Color(1.0, 0.6, 0.2), "big": true})
		e.kb += dir * 9.0
		n += 1
	if n > 0:
		pl.add_roar(minf(3.0 * n, 12.0))
	Audio.play("bomb", 0.0)
	Events.shake.emit(0.55)
