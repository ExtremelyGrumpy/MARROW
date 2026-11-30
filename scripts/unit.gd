class_name PitUnit
extends CharacterBody3D
## Base for everything that walks the pit and can bleed.
## Subclasses decide what to do via _ai_move(); the base handles
## statuses, knockback, movement, facing, HP bars and death.

signal died(unit)

const GRAV := -18.0

var team := "enemy"
var display_name := "Unit"
var max_hp := 50.0
var hp := 50.0
var base_damage := 8.0
var attack_interval := 1.2
var attack_range := 2.0
var move_speed := 4.0

var dead := false
var game: Node = null
var is_boss := false

# statuses (times are in self._time seconds)
var stun_until := 0.0
var root_until := 0.0
var fear_until := 0.0
var slow_until := 0.0
var slow_factor := 1.0
var bleed_dps := 0.0
var bleed_until := 0.0
var bleed_stacks := 0
var kb := Vector3.ZERO

var body_mat: StandardMaterial3D = null
var body_root: Node3D = null
var body_h := 1.0
var face_target := Vector3.ZERO
var has_face_target := false
var _time := 0.0
var _flash_tween: Tween = null
var _geom: Array = []
var _bar_root: Node3D = null
var _bar_fg: MeshInstance3D = null
var _bar_radius := 0.6
var _bar_shown := false

func setup_body(radius: float, height: float, color: Color, bar_color := Color(0.85, 0.2, 0.12)) -> void:
	body_h = height
	collision_layer = 2
	collision_mask = 1 | 2
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	cs.shape = cap
	cs.position.y = height * 0.5
	add_child(cs)
	body_root = Node3D.new()
	add_child(body_root)
	var mesh := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	mesh.mesh = cm
	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = color
	body_mat.roughness = 0.75
	mesh.material_override = body_mat
	mesh.position.y = height * 0.5
	body_root.add_child(mesh)
	_geom.append(mesh)
	_build_bar(maxf(0.55, radius + 0.25), bar_color)

func _build_bar(radius: float, fg_col: Color) -> void:
	_bar_radius = radius
	_bar_root = Node3D.new()
	add_child(_bar_root)
	var bg := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0 + 0.12, radius * 2.0 + 0.12)
	bg.mesh = pm
	bg.material_override = _bar_mat(Color(0.05, 0.04, 0.03, 0.7))
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar_root.add_child(bg)
	bg.position.y = 0.02
	_geom.append(bg)
	_bar_fg = MeshInstance3D.new()
	var pm2 := PlaneMesh.new()
	pm2.size = Vector2(radius * 2.0, radius * 2.0)
	_bar_fg.mesh = pm2
	_bar_fg.material_override = _bar_mat(fg_col)
	_bar_fg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar_root.add_child(_bar_fg)
	_bar_fg.position.y = 0.035
	_geom.append(_bar_fg)
	_bar_root.visible = false

func _bar_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

# -- Statuses ------------------------------------------------------------------

func effective_speed() -> float:
	var s := move_speed
	if _time < slow_until:
		s *= slow_factor
	return s

func apply_slow(factor: float, dur: float) -> void:
	slow_factor = minf(slow_factor if _time < slow_until else 1.0, factor)
	slow_until = maxf(slow_until, _time + dur)

func apply_stun(dur: float) -> void:
	stun_until = maxf(stun_until, _time + dur)

func apply_root(dur: float) -> void:
	root_until = maxf(root_until, _time + dur)

func apply_fear(dur: float) -> void:
	fear_until = maxf(fear_until, _time + dur)

func apply_bleed(dps: float, dur: float) -> void:
	bleed_stacks = mini(bleed_stacks + 1, 3)
	bleed_dps = bleed_stacks * dps
	bleed_until = _time + dur

# -- Damage --------------------------------------------------------------------

func take_damage(amount: float, source = null, hit_dir := Vector3.ZERO, opts := {}) -> float:
	if dead or amount <= 0.0:
		return 0.0
	hp = maxf(0.0, hp - amount)
	_flash()
	_bar_shown = true
	if _bar_root:
		_bar_root.visible = true
	if game and game.fx and not opts.get("silent_num", false):
		var col: Color = opts.get("color", Color(1.0, 0.93, 0.8))
		game.fx.dmg_num(global_position, str(int(round(amount))), col, opts.get("big", false))
	if hp <= 0.0:
		_die()
	return amount

func heal(amount: float, show := false) -> void:
	if dead:
		return
	var before := hp
	hp = minf(max_hp, hp + amount)
	if show and game and game.fx and hp - before >= 1.0:
		game.fx.dmg_num(global_position, "+%d" % int(hp - before), Color(0.5, 0.95, 0.5))

func _flash() -> void:
	if body_mat == null:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	body_mat.emission_enabled = true
	body_mat.emission = Color(1.0, 0.85, 0.6)
	body_mat.emission_energy_multiplier = 2.4
	_flash_tween = create_tween()
	_flash_tween.tween_property(body_mat, "emission_energy_multiplier", 0.0, 0.16)

func _die() -> void:
	if dead:
		return
	dead = true
	if _bar_root:
		_bar_root.visible = false
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	died.emit(self)
	var tw := create_tween()
	tw.set_parallel(true)
	if body_root:
		tw.tween_property(body_root, "rotation:x", -1.35, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(body_root, "position:y", -0.35, 0.9)
	for g in _geom:
		if is_instance_valid(g):
			tw.tween_property(g, "transparency", 1.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(queue_free)

# -- Per-frame -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if dead:
		return
	_time += delta
	# bleed
	if bleed_until > _time and bleed_dps > 0.0:
		hp = maxf(0.0, hp - bleed_dps * delta)
		if hp <= 0.0:
			_die()
			return
	elif bleed_until <= _time and bleed_stacks > 0:
		bleed_stacks = 0
		bleed_dps = 0.0
	# movement
	var vel := Vector3.ZERO
	var can_move := _time >= stun_until and _time >= root_until
	if _time < fear_until:
		var away := global_position - _player_pos()
		away.y = 0.0
		if away.length() > 0.01:
			vel = away.normalized() * move_speed * 1.15
	elif can_move:
		vel = _ai_move(delta)
	kb = kb * exp(-7.0 * delta)
	vel += kb
	vel.y = GRAV
	velocity = vel
	move_and_slide()
	# rescue: a unit that tunneled below the floor pops back up
	if global_position.y < -0.5:
		global_position.y = 0.15
		kb = Vector3.ZERO
	# arena bounds
	var p := global_position
	var flat := Vector2(p.x, p.z)
	var rad: float = Data.ARENA_RADIUS - 0.5
	if flat.length() > rad:
		flat = flat.normalized() * rad
		global_position = Vector3(flat.x, p.y, flat.y)
	_update_facing(delta)
	_update_bar()

func _ai_move(_delta: float) -> Vector3:
	return Vector3.ZERO

func _player_pos() -> Vector3:
	if game and game.player and is_instance_valid(game.player):
		return game.player.global_position
	return global_position + Vector3(1, 0, 0)

func aim_dir() -> Vector3:
	if body_root:
		return Vector3(sin(body_root.rotation.y), 0.0, cos(body_root.rotation.y))
	return Vector3.FORWARD

func _dir_to(other: Node3D) -> Vector3:
	var d := other.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD

func _update_facing(delta: float) -> void:
	if body_root == null:
		return
	var dir := Vector3.ZERO
	if has_face_target:
		dir = face_target - global_position
	elif velocity.length_squared() > 0.4:
		dir = Vector3(velocity.x, 0, velocity.z)
	dir.y = 0.0
	if dir.length_squared() > 0.01:
		var target_yaw := atan2(dir.x, dir.z)
		body_root.rotation.y = lerp_angle(body_root.rotation.y, target_yaw, minf(1.0, 12.0 * delta))

func _update_bar() -> void:
	if _bar_fg == null or not _bar_shown:
		return
	var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_bar_fg.scale = Vector3(ratio, 1.0, ratio)
	_bar_fg.visible = ratio > 0.01
