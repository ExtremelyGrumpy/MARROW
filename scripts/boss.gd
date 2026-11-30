class_name PitBoss
extends PitEnemy
## GOREHIDE, Tyrant of the Pit. Telegraphed slams, charges,
## summons minions at 66%/33% health, enrages below 25%.

var _slam_cd := 4.0
var _charge_cd := 8.0
var _summoned := {}
var _enraged := false
var _charge := -1.0
var _charge_dir := Vector3.ZERO
var _charge_hits := {}

func setup_boss(g: Node) -> void:
	setup("gorehide", g)
	is_boss = true
	display_name = "Gorehide, Tyrant of the Pit"
	move_speed = 3.6
	add_to_group("boss")
	# horns
	var horn_mat := StandardMaterial3D.new()
	horn_mat.albedo_color = Color(0.85, 0.8, 0.7)
	horn_mat.roughness = 0.6
	for side in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.16
		cm.height = 0.9
		horn.mesh = cm
		horn.material_override = horn_mat
		horn.position = Vector3(0.45 * side, body_h + 0.25, 0.1)
		horn.rotation.z = -0.7 * side
		body_root.add_child(horn)
	# glowing eyes
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.2, 0.05, 0.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.4, 0.1)
	eye_mat.emission_energy_multiplier = 2.5
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		eye.mesh = sm
		eye.material_override = eye_mat
		eye.position = Vector3(0.18 * side, body_h * 0.82, -0.34)
		body_root.add_child(eye)
	# nameplate
	var l := Label3D.new()
	l.text = "GOREHIDE, TYRANT OF THE PIT"
	l.font_size = 52
	l.pixel_size = 0.005
	l.modulate = Color(1.0, 0.45, 0.2)
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.position.y = body_h + 0.9

func _ai_move(delta: float) -> Vector3:
	if game == null or game.run_over:
		return Vector3.ZERO
	var player: PitUnit = game.player
	if player == null or not is_instance_valid(player) or player.dead:
		return Vector3.ZERO
	_slam_cd -= delta
	_charge_cd -= delta
	if not _enraged and hp < max_hp * 0.25:
		_enraged = true
		move_speed *= 1.35
		attack_interval *= 0.7
		Events.announce.emit("GOREHIDE IS ENRAGED", "The tyrant smells his own blood.")
		Audio.play("boss_roar", -2.0)
		Events.shake.emit(0.6)
	# mid-fight summons
	if not _summoned.has(66) and hp < max_hp * 0.66:
		_summoned[66] = true
		game.spawn_minions(3)
	if not _summoned.has(33) and hp < max_hp * 0.33:
		_summoned[33] = true
		game.spawn_minions(3)
	# charging
	if _charge >= 0.0:
		_charge -= delta
		for p in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and not p.dead and not _charge_hits.has(p):
				if global_position.distance_to(p.global_position) < 1.8:
					_charge_hits[p] = true
					var kd: Vector3 = (p.global_position - global_position).normalized()
					p.take_damage(base_damage * 0.9, self, kd)
					p.kb += kd * 12.0
		return _charge_dir * 18.0
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var dir := to_p.normalized() if dist > 0.001 else Vector3.FORWARD
	_atk_cd -= delta
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			_strike(player, dist)
		return Vector3.ZERO
	if _charge_cd <= 0.0 and dist > 4.0 and dist < 16.0:
		_charge_cd = 9.0
		_charge_dir = dir
		_charge_hits = {}
		_charge = 0.9
		has_face_target = true
		face_target = player.global_position
		game.fx.telegraph_line(global_position, dir, dist + 2.0, 2.4, 0.9, Color(0.9, 0.2, 0.12))
		Audio.play_at("boss_roar", global_position, -6.0)
		return Vector3.ZERO
	if _slam_cd <= 0.0 and dist < 5.5:
		_slam_cd = 6.5
		has_face_target = true
		face_target = player.global_position
		var pos := player.global_position
		game.fx.telegraph(pos, 4.2, 1.0, Color(0.9, 0.2, 0.12))
		get_tree().create_timer(1.0).timeout.connect(_slam_boom.bind(pos))
		return Vector3.ZERO
	if dist <= attack_range:
		if _atk_cd <= 0.0:
			_atk_cd = attack_interval
			_windup = 0.4
			has_face_target = true
			face_target = player.global_position
		return Vector3.ZERO
	return dir * effective_speed()

func _slam_boom(pos: Vector3) -> void:
	if dead or game == null:
		return
	game.fx.ring(pos, 4.2, Color(0.95, 0.3, 0.12), 0.5, 0.2)
	game.fx.burst(pos, Color(0.6, 0.25, 0.1), 20, 8.0, 0.5, 0.16)
	Events.shake.emit(0.55)
	Audio.play_at("bomb", pos, -4.0)
	var player = game.player
	if player != null and is_instance_valid(player) and not player.dead:
		if player.global_position.distance_to(pos) < 4.2:
			player.take_damage(base_damage * 1.3, self, (player.global_position - pos).normalized())
			player.kb += (player.global_position - pos).normalized() * 10.0

func _strike(player: PitUnit, dist: float) -> void:
	has_face_target = false
	if dist <= attack_range * 1.45:
		var dir := _dir_to(player)
		player.take_damage(base_damage * 1.2, self, dir)
		player.kb += dir * 9.0
		Audio.play_at("hit", player.global_position, -6.0)
		game.fx.slash(player.global_position, dir, Color(0.9, 0.3, 0.15), 1.4)
		Events.shake.emit(0.35)
