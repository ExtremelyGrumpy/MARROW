class_name PitShop
extends CanvasLayer
## Between-round market: items for gold, stats for XP, ability ranks,
## and everything marrow can buy. The captors never have enough.

var game: PitGame = null

var _root: Control
var _content: VBoxContainer
var _gold_label: Label
var _marrow_label: Label
var _continue_btn: Button
var _tab := "items"
var _tab_buttons := {}

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var panel := UiKit.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -580
	panel.offset_right = 580
	panel.offset_top = -340
	panel.offset_bottom = 340
	_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	# header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	v.add_child(head)
	var title := UiKit.label("THE CAPTORS' MARKET", 24, UiKit.AMBER)
	head.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_gold_label = UiKit.label("GOLD 0", 20, UiKit.AMBER)
	_marrow_label = UiKit.label("MARROW 0", 20, Color(1.0, 0.5, 0.15))
	head.add_child(_gold_label)
	head.add_child(_marrow_label)
	# body: tabs + content
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tabs.custom_minimum_size = Vector2(150, 0)
	body.add_child(tabs)
	for t in [["items", "ITEMS (gold)"], ["stats", "STATS (XP)"], ["abilities", "ABILITIES"], ["marrow", "MARROW"]]:
		var b := UiKit.button(t[1], 15, _set_tab.bind(t[0]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tabs.add_child(b)
		_tab_buttons[t[0]] = b
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 4)
	scroll.add_child(_content)
	# footer
	var foot := HBoxContainer.new()
	v.add_child(foot)
	var hint := UiKit.label("The captors watch. They are not impressed yet.", 13, UiKit.ASH)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint)
	_continue_btn = UiKit.button("TO THE PIT", 18, _on_continue)
	_continue_btn.custom_minimum_size = Vector2(220, 44)
	foot.add_child(_continue_btn)
	Events.shop_opened.connect(_open)
	Events.shop_closed.connect(func(): _root.visible = false)

func bind(g: PitGame) -> void:
	game = g

func _set_tab(t: String) -> void:
	_tab = t
	Audio.play("click", -8.0)
	_refresh()

func _open() -> void:
	_tab = "items"
	_root.visible = true
	_refresh()

func _on_continue() -> void:
	Audio.play("click", -6.0)
	_root.visible = false
	game.continue_next()

func _refresh() -> void:
	if game == null or game.player == null:
		return
	var p := game.player
	_gold_label.text = "GOLD %d" % p.gold
	_marrow_label.text = "MARROW %d" % p.marrow
	_continue_btn.text = "TO ROUND %d" % (game.round_num + 1)
	for t in _tab_buttons:
		var b: Button = _tab_buttons[t]
		var sb := UiKit.flat(Color(0.22, 0.16, 0.1), UiKit.AMBER, 1, 4) if t == _tab else UiKit.flat(Color(0.12, 0.1, 0.08), UiKit.PANEL_BORDER, 1, 4)
		b.add_theme_stylebox_override("normal", sb)
	for c in _content.get_children():
		c.queue_free()
	match _tab:
		"items": _build_items(p)
		"stats": _build_stats(p)
		"abilities": _build_abilities(p)
		"marrow": _build_marrow(p)

func _row(title: String, desc: String, action_text: String, affordable: bool, cb: Callable, extra := "") -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiKit.flat(Color(0.13, 0.11, 0.09, 0.9), Color(0.25, 0.18, 0.12), 1, 4))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UiKit.label(title, 16, UiKit.BONE)
	v.add_child(t)
	var d := UiKit.label(desc, 12, UiKit.ASH)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	if extra != "":
		var e := UiKit.label(extra, 12, UiKit.AMBER)
		v.add_child(e)
	h.add_child(v)
	var btn := UiKit.button(action_text, 14, cb)
	btn.custom_minimum_size = Vector2(150, 0)
	btn.disabled = not affordable
	h.add_child(btn)
	_content.add_child(row)

func _build_items(p: PitPlayer) -> void:
	for item in Data.items:
		var owned := 0
		match item["kind"]:
			"potion": owned = p.potion_count
			"bomb": owned = p.bomb_count
			"gloves": owned = p.gloves
			"wrath": owned = p.wrath
			"mine": owned = game.mines.size()
		var maxed: bool = item["kind"] == "heart" and false
		if item["kind"] != "heart":
			maxed = owned >= int(item["max"])
		_row(item["name"], item["desc"], "%d g  ·  own %d" % [item["cost"], owned],
			p.gold >= int(item["cost"]) and not maxed, _buy.bind(item["id"]),
			"MAXED" if maxed else "")

func _buy(id: String) -> void:
	if game.player.buy_item(id):
		Audio.play("click", -6.0, 1.2)
	_refresh()

func _build_stats(p: PitPlayer) -> void:
	_row("Spend XP", "Kills teach. XP buys permanent stats this run.", "XP held: %d" % p.xp_bank, false, func(): pass)
	for st in Data.stats_def:
		var count := p._stat_count(st["id"])
		var cost := int(st["cost"]) + int(st["step"]) * count
		var pips := ""
		for i in int(st["max"]):
			pips += "|" if i < count else "·"
		_row(st["name"], st["desc"], "%d XP  ·  rank %s" % [cost, pips],
			p.xp_bank >= cost and count < int(st["max"]), _stat.bind(st["id"]))

func _stat(id: String) -> void:
	if game.player.buy_stat(id):
		Audio.play("click", -6.0, 1.2)
	_refresh()

func _build_abilities(p: PitPlayer) -> void:
	_row("Ability ranks", "Gold deepens each ability: +25% damage-scaling per rank (max 5).", "", false, func(): pass)
	var ids: Array = Data.abilities_for(p.weapon_id)
	for i in ids.size():
		var def: Dictionary = Data.abilities[ids[i]]
		var s: Dictionary = p.slots[i]
		var rank := int(s["rank"])
		var unlocked: bool = p.level >= int(def["unlock_level"])
		var pips := ""
		for r in 5:
			pips += "◆" if r < rank else "◇"
		if not unlocked:
			_row("%s [%s]  %s" % [def["name"], Data.KEYS[i], def["desc"]], "Unlocks at level %d." % int(def["unlock_level"]), "", false, func(): pass)
		elif rank >= 5:
			_row("%s [%s]" % [def["name"], Data.KEYS[i]], def["desc"], "rank %s" % pips, false, func(): pass, "MASTERED")
		else:
			var cost := 70 + 70 * (rank - 1)
			_row("%s [%s]  —  %s" % [def["name"], Data.KEYS[i], def["desc"]], def["desc"], "rank %s  ·  %d g" % [pips, cost],
				p.gold >= cost, _rank.bind(i))

func _rank(i: int) -> void:
	if game.player.rank_up(i):
		Audio.play("click", -6.0, 1.2)
	_refresh()

func _build_marrow(p: PitPlayer) -> void:
	# weapon upgrade
	var tier: int = p.weapon_tier
	if tier >= 3:
		_row(Data.WEAPON_TIER_NAMES[3], "Your weapon has drunk all the marrow it can.", "", false, func(): pass, "COMPLETE")
	else:
		var cost: int = Data.MARROW_WEAPON_COSTS[tier]
		_row("Upgrade weapon — %s" % Data.WEAPON_TIER_NAMES[tier + 1],
			"Feed marrow to your %s: +35%% damage, forever this run. Costs %d marrow." % [p.wdef["name"], cost],
			"%d marrow" % cost, p.marrow >= cost, _weapon)
	# trade
	_row("Trade marrow", "The houses pay well for raw power: 1 marrow → %d gold." % Data.TRADE_GOLD,
		"1 marrow", p.marrow >= 1, _trade)
	# houses
	if p.house != "":
		var hd := Data.house_def(p.house)
		_row("Sworn to the %s" % hd["name"], hd["desc"], "", false, func(): pass, "SWORN")
	else:
		_row("Swear to a House", "Permanent perk for this run. Costs %d marrow. Choose once." % Data.PERK_COST, "", false, func(): pass)
		for h in Data.houses:
			_row(h["name"], h["desc"], "%d marrow" % Data.PERK_COST,
				p.marrow >= Data.PERK_COST and p.house == "", _house.bind(h["id"]))

func _weapon() -> void:
	if game.player.upgrade_weapon():
		Audio.play("marrow", -6.0)
	_refresh()

func _trade() -> void:
	if game.player.trade_marrow():
		_refresh()

func _house(id: String) -> void:
	if game.player.take_house(id):
		_refresh()
