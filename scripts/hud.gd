class_name PitHUD
extends CanvasLayer
## In-run HUD: resources, ability bar, Roar meter, round info,
## boss bar, announcements and hints. Polls the game each frame.

var game: PitGame = null

var _root: Control
var _frenzy_rect: ColorRect
var _gold_label: Label
var _marrow_label: Label
var _xp_bar: ProgressBar
var _level_label: Label
var _round_label: Label
var _round_sub: Label
var _boss_panel: Control
var _boss_bar: ProgressBar
var _boss_name: Label
var _announce_label: Label
var _announce_sub: Label
var _multikill_label: Label
var _hint_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _weapon_label: Label
var _roar_bar: ProgressBar
var _roar_hint: Label
var _potion_label: Label
var _bomb_label: Label
var _slots: Array = []
var _t := 0.0

func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_frenzy_tint()
	_build_resources()
	_build_round_info()
	_build_announce()
	_build_bottom_bar()
	_build_hints()

func bind(g: PitGame) -> void:
	game = g

# -- Building -------------------------------------------------------------------

func _build_frenzy_tint() -> void:
	_frenzy_rect = ColorRect.new()
	_frenzy_rect.color = Color(1.0, 0.63, 0.16, 0.0)
	_frenzy_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frenzy_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_frenzy_rect)

func _build_resources() -> void:
	var panel := UiKit.panel()
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(14, 14)
	_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	_gold_label = UiKit.label("GOLD 60", 19, UiKit.AMBER)
	_marrow_label = UiKit.label("MARROW 0", 19, Color(1.0, 0.5, 0.15))
	v.add_child(_gold_label)
	v.add_child(_marrow_label)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_level_label = UiKit.label("LV 1", 15)
	_xp_bar = UiKit.bar(Color(0.15, 0.13, 0.1), Color(0.5, 0.75, 0.95), 150, 10)
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_level_label)
	h.add_child(_xp_bar)
	v.add_child(h)

func _build_round_info() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER_TOP)
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.offset_left = -260
	v.offset_right = 260
	v.offset_top = 12
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(v)
	_round_label = UiKit.outline_label("THE MARROW PIT", 26, UiKit.BONE, 8)
	_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_sub = UiKit.outline_label("", 14, UiKit.ASH, 5)
	_round_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_round_label)
	v.add_child(_round_sub)
	_boss_panel = VBoxContainer.new()
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bp := UiKit.panel()
	var bv := VBoxContainer.new()
	bp.add_child(bv)
	_boss_name = UiKit.outline_label("GOREHIDE", 15, Color(1.0, 0.45, 0.2), 5)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar = UiKit.bar(Color(0.16, 0.05, 0.04), Color(0.85, 0.2, 0.1), 520, 16)
	bv.add_child(_boss_name)
	bv.add_child(_boss_bar)
	_boss_panel.add_child(bp)
	_boss_panel.visible = false
	v.add_child(_boss_panel)

func _build_announce() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.anchor_top = 0.5
	v.anchor_bottom = 0.5
	v.offset_left = -500
	v.offset_right = 500
	v.offset_top = -190
	v.offset_bottom = -60
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(v)
	_multikill_label = UiKit.outline_label("", 30, UiKit.RUST, 8)
	_multikill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_multikill_label.modulate.a = 0.0
	v.add_child(_multikill_label)
	_announce_label = UiKit.outline_label("", 44, UiKit.AMBER, 10)
	_announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce_label.modulate.a = 0.0
	v.add_child(_announce_label)
	_announce_sub = UiKit.outline_label("", 16, UiKit.BONE, 5)
	_announce_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce_sub.modulate.a = 0.0
	v.add_child(_announce_sub)
	Events.announce.connect(_on_announce)
	Events.multikill.connect(_on_multikill)

func _build_bottom_bar() -> void:
	var panel := UiKit.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -480
	panel.offset_right = 480
	panel.offset_top = -138
	panel.offset_bottom = -12
	_root.add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	# portrait
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.custom_minimum_size = Vector2(110, 0)
	h.add_child(pv)
	_weapon_label = UiKit.label("—", 13, UiKit.ASH)
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_weapon_label)
	_hp_bar = UiKit.bar(Color(0.15, 0.08, 0.06), Color(0.55, 0.85, 0.35), 104, 14)
	pv.add_child(_hp_bar)
	_hp_text = UiKit.label("100/100", 12, UiKit.BONE)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_hp_text)
	# ability slots
	var slots_box := HBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 6)
	h.add_child(slots_box)
	for i in 6:
		var slot := _build_slot(i)
		slots_box.add_child(slot["root"])
		_slots.append(slot)
	# roar
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(rv)
	_roar_bar = UiKit.bar(Color(0.18, 0.12, 0.05), UiKit.AMBER, 24, 86, true)
	rv.add_child(_roar_bar)
	var roar_l := UiKit.label("ROAR", 11, UiKit.ASH)
	roar_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(roar_l)
	_roar_hint = UiKit.label("SPACE!", 13, UiKit.AMBER)
	_roar_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roar_hint.visible = false
	rv.add_child(_roar_hint)
	# consumables
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.custom_minimum_size = Vector2(120, 0)
	h.add_child(cv)
	_potion_label = UiKit.label("POTION 0 [1]", 12)
	_bomb_label = UiKit.label("BOMB 0 [2]", 12)
	cv.add_child(_potion_label)
	cv.add_child(_bomb_label)

func _build_slot(i: int) -> Dictionary:
	var root := Panel.new()
	root.custom_minimum_size = Vector2(64, 64)
	root.add_theme_stylebox_override("panel", UiKit.flat(Color(0.13, 0.11, 0.09), UiKit.PANEL_BORDER, 1, 5))
	var key := UiKit.label(Data.KEYS[i], 13, UiKit.ASH)
	key.position = Vector2(4, 1)
	root.add_child(key)
	var icon := UiKit.outline_label("·", 24, UiKit.BONE, 5)
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.anchor_left = 0.5
	icon.anchor_right = 0.5
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = -12
	icon.offset_right = 12
	icon.offset_top = -22
	icon.offset_bottom = 8
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(icon)
	var pips := []
	for p in 5:
		var pip := ColorRect.new()
		pip.color = Color(0.25, 0.2, 0.14)
		pip.position = Vector2(6 + p * 11, 46)
		pip.size = Vector2(8, 4)
		root.add_child(pip)
		pips.append(pip)
	var cd := ColorRect.new()
	cd.color = Color(0, 0, 0, 0.68)
	cd.position = Vector2(1, 1)
	cd.size = Vector2(62, 0)
	root.add_child(cd)
	var lock := ColorRect.new()
	lock.color = Color(0, 0, 0, 0.62)
	lock.set_anchors_preset(Control.PRESET_FULL_RECT)
	lock.offset_left = 1
	lock.offset_top = 1
	lock.offset_right = -1
	lock.offset_bottom = -1
	root.add_child(lock)
	var lock_l := UiKit.label("LV ?", 11, UiKit.ASH)
	lock_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	lock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lock.add_child(lock_l)
	return {"root": root, "icon": icon, "cd": cd, "lock": lock, "lock_l": lock_l, "pips": pips}

func _build_hints() -> void:
	_hint_label = UiKit.outline_label("", 14, UiKit.AMBER, 5)
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = 14
	_hint_label.offset_top = -46
	_hint_label.offset_right = 620
	_hint_label.offset_bottom = -18
	_root.add_child(_hint_label)
	var chip := UiKit.label("RMB/LMB move · attack  |  Q W E R F G abilities  |  SPACE roar  |  H help", 12, Color(0.5, 0.47, 0.42))
	chip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	chip.anchor_left = 1.0
	chip.anchor_right = 1.0
	chip.anchor_top = 1.0
	chip.anchor_bottom = 1.0
	chip.offset_left = -560
	chip.offset_top = -30
	chip.offset_right = -14
	chip.offset_bottom = -10
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(chip)

# -- Events ----------------------------------------------------------------------

func _on_announce(text: String, sub: String) -> void:
	_announce_label.text = text
	_announce_sub.text = sub
	_announce_label.modulate.a = 0.0
	_announce_sub.modulate.a = 0.0
	_announce_label.scale = Vector2.ONE
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_announce_label, "modulate:a", 1.0, 0.25)
	tw.tween_property(_announce_sub, "modulate:a", 1.0, 0.25).set_delay(0.12)
	tw.tween_property(_announce_label, "modulate:a", 0.0, 0.6).set_delay(2.1)
	tw.tween_property(_announce_sub, "modulate:a", 0.0, 0.6).set_delay(2.1)

func _on_multikill(text: String) -> void:
	_multikill_label.text = text
	_multikill_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_multikill_label, "modulate:a", 0.0, 0.5)

# -- Polling -----------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if game == null:
		return
	var p := game.player
	# resources
	if p != null and is_instance_valid(p):
		_gold_label.text = "GOLD %d" % p.gold
		_marrow_label.text = "MARROW %d" % p.marrow
		_level_label.text = "LV %d" % p.level
		_xp_bar.value = p.xp_bank
		_xp_bar.max_value = maxf(1.0, Data.xp_to_next(p.level))
		_hp_bar.max_value = p.max_hp
		_hp_bar.value = p.hp
		_hp_text.text = "%d/%d" % [int(p.hp), int(p.max_hp)]
		_weapon_label.text = String(p.wdef["name"]).to_upper()
		_roar_bar.value = p.roar / PitPlayer.ROAR_MAX
		var full: bool = p.roar >= PitPlayer.ROAR_MAX
		_roar_hint.visible = full
		if full:
			_roar_hint.modulate.a = 0.6 + 0.4 * sin(_t * 8.0)
		_potion_label.text = "POTION %d [1]" % p.potion_count
		_bomb_label.text = "BOMB %d [2]" % p.bomb_count
		_update_slots(p)
		# frenzy tint
		if p.buffs.has("frenzy"):
			_frenzy_rect.color.a = 0.08 + 0.05 * sin(_t * 10.0)
		else:
			_frenzy_rect.color.a = maxf(0.0, _frenzy_rect.color.a - delta)
		# hints
		_hint_label.text = _current_hint(p)
	# round info
	match game.state:
		"idle":
			_round_label.text = "THE MARROW PIT"
			_round_sub.text = "Ossuar waits."
		"countdown":
			_round_label.text = "ROUND %d" % (game.round_num + 1)
			_round_sub.text = "Get ready..."
		"fight":
			_round_label.text = "ROUND %d" % game.round_num
			_round_sub.text = "%d foes remain" % _alive_count()
		"cleared":
			_round_label.text = "ROUND CLEARED"
			_round_sub.text = "Count your gold."
		"shop":
			_round_label.text = "THE CAPTORS' MARKET"
			_round_sub.text = "Spend. Then bleed again."
		"over":
			_round_sub.text = ""
	# boss bar
	if game.boss_ref != null and is_instance_valid(game.boss_ref):
		_boss_panel.visible = true
		_boss_bar.max_value = game.boss_ref.max_hp
		_boss_bar.value = game.boss_ref.hp
	else:
		_boss_panel.visible = false

func _alive_count() -> int:
	var n := 0
	for e in game.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n + game._pending_spawns

func _update_slots(p: PitPlayer) -> void:
	for i in 6:
		var s: Dictionary = p.slots[i]
		var ui: Dictionary = _slots[i]
		var def: Dictionary = s["def"]
		var unlocked: bool = p.level >= int(def["unlock_level"])
		ui["lock"].visible = not unlocked
		if not unlocked:
			ui["lock_l"].text = "LV %d" % int(def["unlock_level"])
		ui["icon"].text = String(def["name"]).left(1)
		ui["icon"].modulate = def["color"] if unlocked else Color(0.4, 0.38, 0.35)
		var cd_frac: float = clampf(float(s["cd_left"]) / maxf(0.01, float(def["cooldown"])), 0.0, 1.0)
		var cd_h := 62.0 * cd_frac
		ui["cd"].position.y = 63.0 - cd_h
		ui["cd"].size = Vector2(62, cd_h)
		var rank := int(s["rank"])
		for pi in 5:
			ui["pips"][pi].color = UiKit.AMBER if pi < rank else Color(0.25, 0.2, 0.14)

func _current_hint(p: PitPlayer) -> String:
	if p.channel_t >= 0.0:
		return "HARVESTING — hold still! Damage interrupts."
	if p.harvest_target != null and is_instance_valid(p.harvest_target):
		return "Moving to the marrow crystal..."
	if p.roar >= PitPlayer.ROAR_MAX:
		return "SPACE — unleash the Roar!"
	if p.hp < p.max_hp * 0.3:
		return "You are bleeding out. Drink a potion [1]!"
	return ""
