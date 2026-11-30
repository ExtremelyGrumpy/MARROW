class_name PitScreens
extends CanvasLayer
## Out-of-run screens: title/weapon select, pause, help, death and victory
## with the local leaderboard.

signal start_requested(weapon, tint, pname)

var game: PitGame = null
var shop_ui: PitShop = null
var pause_visible := false
var help_visible := false

var _root: Control
var _start_panel: Control
var _pause_panel: Control
var _help_panel: Control
var _end_panel: Control
var _selected_weapon := "colossus"
var _selected_tint := 0
var _weapon_buttons := {}
var _tint_buttons := []
var _name_edit: LineEdit
var _end_rank := 0

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_build_start()
	_build_pause()
	_build_help()
	_build_end()
	Events.run_ended.connect(_on_run_ended)
	_show_only(_start_panel)

func bind(g: PitGame) -> void:
	game = g

func _show_only(panel: Control) -> void:
	for p in [_start_panel, _pause_panel, _help_panel, _end_panel]:
		p.visible = p == panel
	_root.visible = panel != null
	pause_visible = panel == _pause_panel
	help_visible = panel == _help_panel

# -- Start screen -----------------------------------------------------------------

func _build_start() -> void:
	_start_panel = Control.new()
	_start_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_start_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.01, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_panel.add_child(dim)
	var panel := UiKit.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -640
	panel.offset_right = 640
	panel.offset_top = -420
	panel.offset_bottom = 420
	_start_panel.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := UiKit.outline_label("M A R R O W", 64, UiKit.AMBER, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var tag := UiKit.outline_label("They killed the beast and built a pit inside its ribs. Now you fight for their pleasure.", 16, UiKit.ASH, 5)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)
	var lore := UiKit.label("Ossathar the dragon is dead. Its marrow — glowing, energy-rich, priceless — still leaks through the bones, and the ruling houses grow rich farming it. They subdued you, armed you, and dropped you into the pit for their amusement. Survive. Entertain. Maybe, one round, win.", 13, Color(0.55, 0.5, 0.45))
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.custom_minimum_size = Vector2(1200, 0)
	v.add_child(lore)
	v.add_child(UiKit.vspace(4))
	var choose := UiKit.label("CHOOSE YOUR WEAPON — each has six abilities that unlock as you level", 14, UiKit.AMBER)
	v.add_child(choose)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	v.add_child(cards)
	for wid in Data.WEAPON_ORDER:
		var card := _build_weapon_card(wid)
		cards.add_child(card)
		_weapon_buttons[wid] = card
	v.add_child(UiKit.vspace(2))
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	v.add_child(bottom)
	var name_v := VBoxContainer.new()
	name_v.add_child(UiKit.label("Name for the leaderboard", 12, UiKit.ASH))
	_name_edit = LineEdit.new()
	_name_edit.text = String(Save.settings.get("player_name", "Gladiator"))
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(220, 34)
	_name_edit.add_theme_font_size_override("font_size", 15)
	_name_edit.add_theme_stylebox_override("normal", UiKit.flat(Color(0.16, 0.13, 0.1), UiKit.PANEL_BORDER, 1, 4))
	_name_edit.add_theme_stylebox_override("focus", UiKit.flat(Color(0.2, 0.16, 0.12), UiKit.AMBER_DEEP, 1, 4))
	_name_edit.add_theme_color_override("font_color", UiKit.BONE)
	name_v.add_child(_name_edit)
	bottom.add_child(name_v)
	var tint_v := VBoxContainer.new()
	tint_v.add_child(UiKit.label("Armor", 12, UiKit.ASH))
	var tints := HBoxContainer.new()
	tints.add_theme_constant_override("separation", 6)
	tint_v.add_child(tints)
	for i in Data.ARMOR_TINTS.size():
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(30, 30)
		var sb := UiKit.flat(Data.ARMOR_TINTS[i], Color(0, 0, 0), 1, 4)
		tb.add_theme_stylebox_override("normal", sb)
		tb.add_theme_stylebox_override("hover", UiKit.flat(Data.ARMOR_TINTS[i].lightened(0.15), UiKit.AMBER, 2, 4))
		tb.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		tb.pressed.connect(_pick_tint.bind(i))
		tints.add_child(tb)
		_tint_buttons.append(tb)
	bottom.add_child(tint_v)
	var start_spacer := Control.new()
	start_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(start_spacer)
	var start_btn := UiKit.button("ENTER THE PIT", 22, _on_start)
	start_btn.custom_minimum_size = Vector2(280, 56)
	bottom.add_child(start_btn)
	var controls := UiKit.label("Click to move / attack  ·  Q W E R F G abilities  ·  SPACE unleash Roar  ·  1 potion  ·  2 bomb  ·  ESC pause  ·  H help", 12, Color(0.5, 0.47, 0.42))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(controls)
	_apply_selection()

func _build_weapon_card(wid: String) -> Button:
	var w: Dictionary = Data.weapons[wid]
	var b := Button.new()
	b.custom_minimum_size = Vector2(238, 330)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", UiKit.BONE)
	b.add_theme_color_override("font_hover_color", UiKit.BONE)
	b.add_theme_color_override("font_pressed_color", UiKit.BONE)
	b.pressed.connect(_pick_weapon.bind(wid))
	var txt := "%s\n%s\n\nDMG %d · SPD %.2fs\nRNG %.1f · MOV %.1f\n%s\n\n" % [
		w["name"], w["tag"], int(w["damage"]), w["interval"], w["range"], w["speed"], w["desc"]]
	var ids: Array = Data.abilities_for(wid)
	for i in ids.size():
		var def: Dictionary = Data.abilities[ids[i]]
		txt += "%s  %s\n" % [Data.KEYS[i], def["name"]]
	b.text = txt
	return b

func _pick_weapon(wid: String) -> void:
	_selected_weapon = wid
	Audio.play("click", -6.0)
	_apply_selection()

func _pick_tint(i: int) -> void:
	_selected_tint = i
	Audio.play("click", -6.0)
	_apply_selection()

func _apply_selection() -> void:
	for wid in _weapon_buttons:
		var b: Button = _weapon_buttons[wid]
		if wid == _selected_weapon:
			b.add_theme_stylebox_override("normal", UiKit.flat(Color(0.2, 0.15, 0.1), UiKit.AMBER, 2, 6))
			b.add_theme_stylebox_override("hover", UiKit.flat(Color(0.26, 0.19, 0.12), UiKit.AMBER, 2, 6))
		else:
			b.add_theme_stylebox_override("normal", UiKit.flat(Color(0.12, 0.1, 0.08), UiKit.PANEL_BORDER, 1, 6))
			b.add_theme_stylebox_override("hover", UiKit.flat(Color(0.18, 0.14, 0.1), UiKit.AMBER_DEEP, 1, 6))
	for i in _tint_buttons.size():
		var tb: Button = _tint_buttons[i]
		if i == _selected_tint:
			tb.add_theme_stylebox_override("normal", UiKit.flat(Data.ARMOR_TINTS[i], UiKit.AMBER, 3, 4))
		else:
			tb.add_theme_stylebox_override("normal", UiKit.flat(Data.ARMOR_TINTS[i], Color(0, 0, 0), 1, 4))

func _on_start() -> void:
	Save.settings["player_name"] = _name_edit.text.strip_edges()
	if Save.settings["player_name"] == "":
		Save.settings["player_name"] = "Gladiator"
	Save.save_settings()
	Audio.play("round", -6.0)
	_show_only(null)
	start_requested.emit(_selected_weapon, _selected_tint, Save.settings["player_name"])

func quick_start_for_autotest(weapon: String) -> void:
	_selected_weapon = weapon
	_name_edit.text = "AUTOTEST"
	_on_start()

# -- Pause -------------------------------------------------------------------------

func _build_pause() -> void:
	_pause_panel = Control.new()
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_pause_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.add_child(dim)
	var panel := UiKit.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -180
	panel.offset_right = 180
	panel.offset_top = -150
	panel.offset_bottom = 150
	_pause_panel.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var t := UiKit.outline_label("PAUSED", 34, UiKit.BONE, 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(UiKit.button("RESUME", 18, hide_pause))
	v.add_child(UiKit.button("HELP", 18, _open_help))
	v.add_child(UiKit.button("QUIT TO MENU", 18, _quit_to_menu))

func show_pause() -> void:
	if _root.visible and not pause_visible:
		return
	_show_only(_pause_panel)
	get_tree().paused = true

func hide_pause() -> void:
	get_tree().paused = false
	_show_only(null)

func _open_help() -> void:
	_show_only(_help_panel)

func toggle_help() -> void:
	if help_visible:
		if game != null and game.run_over:
			_show_only(_end_panel)
		elif game != null and game.state != "idle":
			get_tree().paused = false
			_show_only(null)
		else:
			_show_only(_start_panel)
	else:
		_show_only(_help_panel)

func _quit_to_menu() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

# -- Help ---------------------------------------------------------------------------

func _build_help() -> void:
	_help_panel = Control.new()
	_help_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_help_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help_panel.add_child(dim)
	var panel := UiKit.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -430
	panel.offset_right = 430
	panel.offset_top = -380
	panel.offset_bottom = 380
	_help_panel.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var t := UiKit.outline_label("HOW THE PIT WORKS", 26, UiKit.AMBER, 8)
	v.add_child(t)
	var body := UiKit.label("""Click — move / attack a foe · Q W E R F G — your weapon's six abilities (unlock as you level)
SPACE — when the ROAR meter is full: frenzy, and the crowd throws coins
1 — drink a Health Potion · 2 — throw a Pit Bomb at the cursor

ROAR rises with kills, multi-kills and style. Risky kills pay more.
GOLD buys items and ability ranks in the market between rounds.
XP buys stat upgrades (Might, Alacrity, Swiftness, Vigor).
MARROW is rare: harvest glowing crystals (click them, hold still 3s),
take it from brutes, or win it from the captors. Spend it on a weapon
upgrade (+35% damage), trade it for gold, or swear it to a House for a
permanent perk.

Mines dig gold during rounds. Brutes hit hard. Round 8 wakes GOREHIDE.
H / ESC — close this. Good luck, meat.""", 14, UiKit.BONE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(800, 0)
	v.add_child(body)
	v.add_child(UiKit.button("CLOSE", 16, toggle_help))

# -- End screen -----------------------------------------------------------------------

func _build_end() -> void:
	_end_panel = Control.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_end_panel)

func _on_run_ended(victory: bool) -> void:
	for c in _end_panel.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.005, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.add_child(dim)
	var panel := UiKit.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -430
	panel.offset_right = 430
	panel.offset_top = -400
	panel.offset_bottom = 400
	_end_panel.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var title := UiKit.outline_label("THE PIT IS YOURS" if victory else "YOU HAVE FALLEN", 42,
		UiKit.AMBER if victory else UiKit.RUST, 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var flavor := UiKit.label(
		"The captors rise from their seats. For the first time, they are quiet." if victory
		else "The pit drinks deep. Another will take your place tomorrow.", 14, UiKit.ASH)
	flavor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(flavor)
	var stats := game.run_stats()
	stats["uid"] = randi()
	_end_rank = Save.add_score(stats.duplicate())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 2)
	var rows := [
		["Fighter", String(stats["name"])],
		["Rounds survived", str(stats["round"]) + ("  (pit cleared!)" if victory else "")],
		["Kills", str(stats["kills"])],
		["Gold earned", str(stats["gold"])],
		["Run time", UiKit.fmt_time(stats["time"])],
		["Score", str(stats["score"])],
		["Leaderboard rank", "#" + str(_end_rank)],
	]
	for r in rows:
		var l1 := UiKit.label(r[0], 15, UiKit.ASH)
		var l2 := UiKit.label(r[1], 15, UiKit.BONE)
		grid.add_child(l1)
		grid.add_child(l2)
	v.add_child(grid)
	v.add_child(UiKit.vspace(6))
	var lb_title := UiKit.label("— THE PIT REMEMBERS —", 15, UiKit.AMBER)
	lb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lb_title)
	for entry in Save.top(8):
		v.add_child(_leaderboard_row(entry, stats))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var again := UiKit.button("FIGHT AGAIN", 20, _quit_to_menu)
	again.custom_minimum_size = Vector2(280, 52)
	v.add_child(again)

func _leaderboard_row(entry: Dictionary, current: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var is_me: bool = int(entry.get("uid", -1)) == int(current.get("uid", -2))
	var col := UiKit.AMBER if is_me else UiKit.BONE
	var sw := ColorRect.new()
	sw.custom_minimum_size = Vector2(14, 14)
	var tidx := int(entry.get("tint", 0))
	sw.color = Data.ARMOR_TINTS[clampi(tidx, 0, Data.ARMOR_TINTS.size() - 1)]
	h.add_child(sw)
	var n := UiKit.label(String(entry.get("name", "?")), 14, col)
	n.custom_minimum_size = Vector2(130, 0)
	h.add_child(n)
	var r := UiKit.label("R%s" % str(entry.get("round", 0)), 14, col)
	r.custom_minimum_size = Vector2(46, 0)
	h.add_child(r)
	var t := UiKit.label(UiKit.fmt_time(float(entry.get("time", 0.0))), 14, col)
	t.custom_minimum_size = Vector2(60, 0)
	h.add_child(t)
	var o := UiKit.label("WIN" if entry.get("victory", false) else "fell", 14, UiKit.AMBER if entry.get("victory", false) else UiKit.ASH)
	o.custom_minimum_size = Vector2(46, 0)
	h.add_child(o)
	var s := UiKit.label(str(entry.get("score", 0)), 14, col)
	s.custom_minimum_size = Vector2(64, 0)
	h.add_child(s)
	var d := UiKit.label(String(entry.get("date", "")), 12, UiKit.ASH)
	h.add_child(d)
	return h
