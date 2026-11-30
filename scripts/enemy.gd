class_name PitEnemy
extends PitUnit
## Arena foes. Melee chase and wind up; ranged kite and sling;
## brutes hit like a cart. The boss overrides most of this.

var eid := "thrall"
var kind := "melee"
var xpg := 12
var goldg := 7
var marrow_chance := 0.0

var _atk_cd := 0.0
var _windup := -1.0
var _strafe_phase := 0.0

func setup(id: String, g: Node) -> void:
	game = g
	eid = id
	var d: Dictionary = Data.enemy_types[id]
	display_name = d["name"]
	kind = d.get("kind", "melee")
	max_hp = float(d["hp"]) * Data.ENEMY_HP_SCALE
	hp = max_hp
	base_damage = float(d["damage"]) * Data.ENEMY_DMG_SCALE
	attack_interval = float(d["interval"])
	attack_range = float(d["range"])
	move_speed = float(d["speed"])
	xpg = int(d["xp"])
	goldg = int(d["gold"])
	marrow_chance = float(d.get("marrow", 0.0))
	team = "enemy"
	add_to_group("enemies")
	var scl := float(d.get("scale", 1.0))
	setup_body(0.42 * scl, 1.5 * scl, d["color"], Color(0.85, 0.2, 0.12))
	_build_weapon_visual(d, scl)

func _build_weapon_visual(d: Dictionary, scl: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.52, 0.48)
	mat.roughness = 0.6
	var hand := Node3D.new()
	hand.position = Vector3(0.3, 1.0 * scl, 0.15)
	body_root.add_child(hand)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	match kind:
		"ranged":
			bm.size = Vector3(0.06, 0.06, 0.4)
		"brute":
			bm.size = Vector3(0.18, 0.18, 0.9)
		_:
			bm.size = Vector3(0.05, 0.05, 0.85)
	mi.mesh = bm
	mi.material_override = mat
	hand.add_child(mi)

func _ai_move(delta: float) -> Vector3:
	if game == null or game.run_over:
		return Vector3.ZERO
	var player: PitUnit = game.player
	if player == null or not is_instance_valid(player) or player.dead:
		return Vector3.ZERO
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var dir := to_p.normalized() if dist > 0.001 else Vector3.ZERO
	_atk_cd -= delta
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			_strike(player, dist)
		return Vector3.ZERO
	if kind == "ranged":
		return _ranged_move(player, dist, dir, delta)
	if dist <= attack_range:
		if _atk_cd <= 0.0:
			_atk_cd = attack_interval
			_windup = 0.32
			has_face_target = true
			face_target = player.global_position
			game.fx.ring(global_position, attack_range * 0.5, Color(0.9, 0.25, 0.15), 0.32, 0.05)
		return Vector3.ZERO
	return dir * effective_speed() + _separation_force()

func _ranged_move(player: PitUnit, dist: float, dir: Vector3, delta: float) -> Vector3:
	var vel := Vector3.ZERO
	if dist < 7.0:
		vel = -dir * effective_speed()
	elif dist > 11.0:
		vel = dir * effective_speed()
	else:
		_strafe_phase += delta * 1.7
		var side := Vector3(-dir.z, 0, dir.x)
		vel = side * sin(_strafe_phase) * effective_speed() * 0.5
	if dist <= attack_range and _atk_cd <= 0.0:
		_atk_cd = attack_interval
		has_face_target = true
		face_target = player.global_position
		Audio.play_at("swing", global_position, -14.0)
		game.fx.bolt(global_position + Vector3(0, 1.2, 0), player, 14.0, base_damage, Color(0.9, 0.5, 0.2), self)
	return vel + _separation_force()

func _strike(player: PitUnit, dist: float) -> void:
	has_face_target = false
	if dist <= attack_range * 1.45:
		var dir := _dir_to(player)
		player.take_damage(base_damage, self, dir)
		if kind == "brute":
			player.kb += dir * 7.0
		Audio.play_at("hit", player.global_position, -10.0)
		game.fx.slash(player.global_position, dir, Color(0.9, 0.3, 0.15), 0.9)

func _separation_force() -> Vector3:
	var push := Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e):
			continue
		var d: Vector3 = global_position - e.global_position
		d.y = 0.0
		var l := d.length()
		if l < 1.1 and l > 0.001:
			push += d.normalized() * (1.1 - l) * 4.0
	return push
