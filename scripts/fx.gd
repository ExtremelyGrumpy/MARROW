class_name Fx
extends Node3D
## Transient visual effects: floating numbers, rings, telegraphs,
## loot orbs, projectiles and thrown bombs. Everything self-cleans.

var game: Node = null

var _orbs: Array = []   # {node, kind, amount, vel, t, home}
var _bolts: Array = []  # {node, target, speed, dmg, src, last}
var _lobs: Array = []   # {node, from, to, t, dur, cb}

func _process(delta: float) -> void:
	_tick_orbs(delta)
	_tick_bolts(delta)
	_tick_lobs(delta)
	# idle spin for marrow crystals
	for c in get_tree().get_nodes_in_group("crystals"):
		if is_instance_valid(c):
			c.rotation.y += delta * 0.8

# -- Floating damage numbers ---------------------------------------------------

func dmg_num(pos: Vector3, txt: String, color := Color(1, 0.95, 0.85), big := false) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font_size = 74 if big else 50
	l.pixel_size = 0.005
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.35, 0.35), 1.7, randf_range(-0.35, 0.35))
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 1.5, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

# -- Simple shapes -------------------------------------------------------------

func _unshaded(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func _glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color * 0.4
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

func ring(pos: Vector3, radius: float, color := Color(1, 0.63, 0.16), dur := 0.45, thick := 0.10) -> void:
	var mi := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = maxf(0.02, radius - thick * 0.5)
	m.outer_radius = radius + thick * 0.5
	mi.mesh = m
	mi.material_override = _unshaded(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.06, 0)
	mi.scale = Vector3.ONE * 0.15
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE, dur * 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "transparency", 1.0, dur).set_delay(dur * 0.3)
	tw.chain().tween_callback(mi.queue_free)

func burst(pos: Vector3, color := Color(1, 0.63, 0.16), n := 14, speed := 7.0, life := 0.5, size := 0.13) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = n
	p.lifetime = life
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, -14, 0)
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	p.color = color
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.material = mat
	p.mesh = qm
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)

func slash(pos: Vector3, dir: Vector3, color := Color(1, 0.8, 0.5), size := 1.0) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2 * size, 0.05, 0.30 * size)
	mi.mesh = bm
	mi.material_override = _unshaded(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3(0, 1.1, 0) + dir * 0.5
	mi.rotation.y = atan2(dir.x, dir.z)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.5, 1, 1.5), 0.18)
	tw.tween_property(mi, "transparency", 1.0, 0.2)
	tw.chain().tween_callback(mi.queue_free)

func line_fx(from: Vector3, to: Vector3, color := Color(1, 0.8, 0.5), width := 0.15, dur := 0.28) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var flat_from := Vector3(from.x, 0, from.z)
	var flat_to := Vector3(to.x, 0, to.z)
	var len := flat_from.distance_to(flat_to)
	bm.size = Vector3(maxf(0.1, len), 0.03, width)
	mi.mesh = bm
	mi.material_override = _unshaded(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var mid := (from + to) * 0.5
	mi.global_position = Vector3(mid.x, 1.1, mid.z)
	var d := flat_to - flat_from
	if d.length() > 0.01:
		mi.rotation.y = atan2(d.x, d.z)
	var tw := create_tween()
	tw.tween_property(mi, "transparency", 1.0, dur)
	tw.tween_callback(mi.queue_free)

func spear_visual(pos: Vector3, dir: Vector3, len: float, color := Color(0.9, 0.85, 0.7)) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.07, len * 0.5)
	mi.mesh = bm
	mi.material_override = _glow_mat(color, 0.8)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	mi.rotation.y = atan2(dir.x, dir.z)
	var end_pos := pos + dir * len
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "global_position", end_pos, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "transparency", 1.0, 0.3).set_delay(0.12)
	tw.chain().tween_callback(mi.queue_free)

## A persistent glowing disc (craters, zones). Returns the node.
func long_disc(pos: Vector3, radius: float, dur: float, color := Color(0.25, 0.12, 0.06)) -> Node3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	mi.material_override = _unshaded(Color(color.r, color.g, color.b, 0.4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.025, 0)
	get_tree().create_timer(dur).timeout.connect(mi.queue_free)
	return mi

# -- Telegraphs ----------------------------------------------------------------

func telegraph(pos: Vector3, radius: float, dur: float, color := Color(0.9, 0.2, 0.15)) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = pos
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	disc.mesh = pm
	disc.material_override = _unshaded(Color(color.r, color.g, color.b, 0.25))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	disc.position.y = 0.03
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.02, radius - 0.07)
	tm.outer_radius = radius + 0.07
	rim.mesh = tm
	rim.material_override = _unshaded(Color(color.r, color.g, color.b, 0.85))
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rim)
	rim.position.y = 0.05
	rim.scale = Vector3.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(rim, "scale", Vector3.ONE, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(dur + 0.3).timeout.connect(root.queue_free)
	return root

func telegraph_line(pos: Vector3, dir: Vector3, len: float, width: float, dur: float, color := Color(0.9, 0.2, 0.15)) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var mid := pos + dir * (len * 0.5)
	root.global_position = Vector3(mid.x, 0.04, mid.z)
	root.rotation.y = atan2(dir.x, dir.z)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.02, len)
	mi.mesh = bm
	mi.material_override = _unshaded(Color(color.r, color.g, color.b, 0.4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "transparency", 0.9, dur * 0.4).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(dur + 0.2).timeout.connect(root.queue_free)
	return root

func click_marker(pos: Vector3) -> void:
	ring(pos, 0.45, Color(1.0, 0.75, 0.3), 0.3, 0.06)

# -- Loot orbs -------------------------------------------------------------------

func orb(pos: Vector3, kind: String, amount: float, auto_home := false) -> void:
	var mi := MeshInstance3D.new()
	if kind == "gold":
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		mi.mesh = sm
		mi.material_override = _glow_mat(Color(1.0, 0.72, 0.2), 1.6)
	else:
		var pm := PrismMesh.new()
		pm.size = Vector3(0.22, 0.42, 0.22)
		mi.mesh = pm
		mi.material_override = _glow_mat(Color(1.0, 0.55, 0.1), 2.4)
	add_child(mi)
	mi.global_position = pos + Vector3(randf_range(-0.4, 0.4), 0.7, randf_range(-0.4, 0.4))
	_orbs.append({"node": mi, "kind": kind, "amount": amount,
		"vel": Vector3(randf_range(-2.0, 2.0), 3.0, randf_range(-2.0, 2.0)),
		"t": 0.0, "home": auto_home})

func _tick_orbs(delta: float) -> void:
	var pl = get_tree().get_first_node_in_group("player")
	var i := _orbs.size() - 1
	while i >= 0:
		var o: Dictionary = _orbs[i]
		var n: Node3D = o["node"]
		if not is_instance_valid(n):
			_orbs.remove_at(i)
			i -= 1
			continue
		o["t"] += delta
		var vel: Vector3 = o["vel"]
		vel.y -= 22.0 * delta
		var pos: Vector3 = n.global_position + vel * delta
		if pos.y < 0.25:
			pos.y = 0.25
			vel = Vector3(vel.x * 0.4, absf(vel.y) * 0.35, vel.z * 0.4)
		var pulled := false
		if pl != null and is_instance_valid(pl) and not pl.dead:
			var d: Vector3 = pl.global_position + Vector3(0, 0.9, 0) - pos
			var dl := d.length()
			if o["home"] or dl < 6.5 or o["t"] > 12.0:
				vel += d.normalized() * 30.0 * delta
				pulled = true
				if dl < 0.8:
					_collect(o, pl)
					n.queue_free()
					_orbs.remove_at(i)
					i -= 1
					continue
		if not pulled:
			vel *= exp(-1.5 * delta)
		n.global_position = pos
		o["vel"] = vel
		if o["t"] > 40.0:
			n.queue_free()
			_orbs.remove_at(i)
		i -= 1

func _collect(o: Dictionary, pl) -> void:
	if o["kind"] == "gold":
		pl.add_gold(int(o["amount"]))
		Audio.play("coin", -14.0, 1.2)
		if o["amount"] >= 10.0:
			dmg_num(pl.global_position, "+%d" % int(o["amount"]), Color(1.0, 0.8, 0.3))
	else:
		pl.add_marrow(int(o["amount"]))
		Audio.play("marrow", -8.0)
		dmg_num(pl.global_position, "+%d MARROW" % int(o["amount"]), Color(1.0, 0.55, 0.1))

# -- Projectiles -----------------------------------------------------------------

func bolt(from: Vector3, target, speed: float, dmg: float, color := Color(0.9, 0.5, 0.2), src = null) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.3
	mi.mesh = sm
	mi.material_override = _glow_mat(color, 1.4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = from
	_bolts.append({"node": mi, "target": target, "speed": speed, "dmg": dmg, "src": src,
		"last": target.global_position + Vector3(0, 0.9, 0) if target != null and is_instance_valid(target) else from})

func _tick_bolts(delta: float) -> void:
	var i := _bolts.size() - 1
	while i >= 0:
		var b: Dictionary = _bolts[i]
		var n: Node3D = b["node"]
		if not is_instance_valid(n):
			_bolts.remove_at(i)
			i -= 1
			continue
		var t = b["target"]
		var tp: Vector3 = b["last"]
		if t != null and is_instance_valid(t) and not t.dead:
			tp = t.global_position + Vector3(0, 0.9, 0)
			b["last"] = tp
		var d := tp - n.global_position
		var step: float = b["speed"] * delta
		if d.length() <= maxf(step, 0.45):
			if t != null and is_instance_valid(t) and not t.dead:
				t.take_damage(b["dmg"], b["src"], d.normalized())
				burst(tp, Color(0.9, 0.4, 0.15), 6, 3.0, 0.3, 0.08)
			n.queue_free()
			_bolts.remove_at(i)
		else:
			var dirv := d.normalized()
			n.global_position += dirv * step
			n.look_at(n.global_position + dirv, Vector3.UP)
		i -= 1

func lob_bomb(from: Vector3, to: Vector3, dur: float, color := Color(0.2, 0.18, 0.16), cb := Callable()) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.4, 0.1)
	mat.emission_energy_multiplier = 0.8
	mi.material_override = mat
	add_child(mi)
	mi.global_position = from
	_lobs.append({"node": mi, "from": from, "to": to, "t": 0.0, "dur": dur, "cb": cb})

func _tick_lobs(delta: float) -> void:
	var i := _lobs.size() - 1
	while i >= 0:
		var l: Dictionary = _lobs[i]
		var n: Node3D = l["node"]
		if not is_instance_valid(n):
			_lobs.remove_at(i)
			i -= 1
			continue
		l["t"] += delta
		var f: float = l["t"] / maxf(0.01, float(l["dur"]))
		if f >= 1.0:
			var cb: Callable = l["cb"]
			if cb.is_valid():
				cb.call()
			burst(l["to"], Color(1, 0.6, 0.2), 18, 8.0, 0.5, 0.16)
			ring(l["to"], 3.5, Color(1, 0.5, 0.15), 0.4, 0.15)
			Events.shake.emit(0.5)
			Audio.play("bomb", 0.0)
			n.queue_free()
			_lobs.remove_at(i)
			continue
		var pos: Vector3 = l["from"].lerp(l["to"], f)
		pos.y += sin(f * PI) * 3.0
		n.global_position = pos
		n.rotation.y += delta * 12.0
		i -= 1
