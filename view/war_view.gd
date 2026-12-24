class_name WarView
extends VBoxContainer
## One war: the field, and a dock at the bottom of the screen with a panel (shop, unit card,
## sell zone, round result or banner choice) over the action row. The HUD sits in the top bar. Every change goes through a RunRecord and is saved at once.

signal finished(won: bool, stars: int, text: String)
## Play events for stats, goals and unlocks: hire, merge, battle, banner.
signal progress(event: String, info: Dictionary)

const SPEEDS: Array[float] = [1.5, 3.0]
const PANEL_H: float = 306.0

var record: RunRecord
var run: WarRun
var _hud: HudBar = HudBar.new()
var _field: WarStage
var _coach: Coach
var _dock: PanelContainer
var _panel: VBoxContainer
var _actions: HBoxContainer
var _cards: Array[UnitCard] = []
var _sell_zone: PanelContainer
var _battle: Battle
var _result: Battle.Result = Battle.Result.RUNNING
var _acc: float = 0.0
var _speed: int = 0
var _inspect_enemy: int = -1
var _state: String = ""
var _fought: int = 1
var _fought_units: int = 0
var _fought_front: bool = false


## The HUD, for the shell to place in its top bar.
func header() -> Control:
	return _hud


func setup(rec: RunRecord) -> void:
	record = rec
	run = rec.run


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	_speed = clampi(int(Save.get_value("battle_speed", 0)), 0, SPEEDS.size() - 1)
	if _hud.get_parent() == null:
		add_child(_hud)
	_field = _make_stage()
	add_child(_field)
	_coach = Coach.new()
	_coach.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_coach.offset_left = Ui.PAD
	_coach.offset_right = -Ui.PAD
	_field.add_child(_coach)
	_panel = Ui.vbox(int(Ui.GAP * 0.5))
	_panel.custom_minimum_size = Vector2(0, PANEL_H)
	_actions = Ui.hbox(int(Ui.GAP * 0.6))
	_actions.custom_minimum_size = Vector2(0, Ui.ACTION_H)
	_dock = PanelContainer.new()
	var col: VBoxContainer = Ui.vbox(int(Ui.GAP * 0.75))
	col.add_child(_panel)
	col.add_child(_actions)
	_dock.add_child(col)
	add_child(_dock)
	_style_dock()
	resized.connect(_style_dock)
	if run.phase == WarRun.Phase.BANNER:
		_show_banner()
	else:
		_show_shop()


## The dock reaches the bottom edge of the screen; its content stays above the system bar.
func _style_dock() -> void:
	var sb: StyleBoxFlat = Ui.box(Ui.PANEL, Ui.RADIUS_SHEET)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = Ui.GAP
	sb.content_margin_right = Ui.GAP
	sb.content_margin_top = Ui.GAP * 1.25
	sb.content_margin_bottom = Ui.GAP * 1.25 + Ui.safe_insets(get_viewport_rect().size).w
	_dock.add_theme_stylebox_override("panel", sb)


func _make_stage() -> WarStage:
	var stage: WarStage
	if Quality.simple_board():
		stage = WarStage2D.new()
	else:
		var s3: WarStage3D = WarStage3D.new()
		s3.quality = Quality.effective()
		s3.style = Looks.style(Collection.equipped(Progress.stats(Save.data), Save.get_value("looks_on", {}) as Dictionary))
		s3.simple_offered.connect(_offer_simple)
		stage = s3
	stage.run = run
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.move_requested.connect(_on_move)
	stage.sell_requested.connect(_on_sell)
	stage.selection_changed.connect(func(_s: int) -> void:
		_inspect_enemy = -1
		if _state == "shop":
			_show_shop())
	stage.enemy_tapped.connect(_on_enemy_tapped)
	stage.drag_changed.connect(_on_drag)
	return stage


## Swaps the field drawer after the Graphics setting changed. The run itself is untouched.
func rebuild_stage() -> void:
	var at: int = _field.get_index()
	var coach_parent: Node = _coach.get_parent()
	coach_parent.remove_child(_coach)
	var old: WarStage = _field
	var battle_now: Battle = old.battle
	var round_now: int = old.shown_round
	remove_child(old)
	old.queue_free()
	_field = _make_stage()
	_field.shown_round = round_now
	add_child(_field)
	move_child(_field, at)
	_field.add_child(_coach)
	if battle_now != null:
		_field.start_battle(battle_now)
	_refresh()


## Saver is still slow on this phone: offer the flat field once.
func _offer_simple() -> void:
	var n: Node = get_parent()
	while n != null and not n.has_method("show_sheet"):
		n = n.get_parent()
	if n == null:
		return
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 1.2))
	box.add_child(Ui.label(Strings.SIMPLE_ASK, Ui.FONT_TITLE))
	box.add_child(Ui.label(Strings.SIMPLE_BODY, Ui.FONT_SMALL, Ui.MUTED))
	var keep: Button = Ui.button(Strings.SIMPLE_KEEP, func() -> void:
		Save.set_value("simple_offer", "kept")
		n.call("close_sheet"), 0.0, "Secondary")
	box.add_child(keep)
	box.add_child(Ui.button(Strings.SIMPLE_YES, func() -> void:
		Save.set_value("simple_offer", "switched")
		Save.set_value(Quality.NAMES_KEY, Quality.Level.SIMPLE)
		n.call("close_sheet")
		rebuild_stage()))
	n.call("show_sheet", box, "simple")
	keep.grab_focus.call_deferred()


func stage() -> WarStage:
	return _field


func help() -> void:
	pass


func save_now() -> void:
	if record != null and not record.is_over():
		Save.set_value("run", record.to_dict())


func _refresh() -> void:
	_hud.refresh(run, record.history())
	_field.merge_slots = MergeHint.ready_slots(run) if run.phase == WarRun.Phase.SHOP else ([] as Array[int])
	_field.refresh_access()
	_field.queue_redraw()


func _clear() -> void:
	Ui.clear(_panel)
	Ui.clear(_actions)
	_actions.show()
	_cards.clear()
	_sell_zone = null


# Shop ------------------------------------------------------------------------------------

func _show_shop() -> void:
	_state = "shop"
	_refresh()
	_clear()
	var sel: int = _field.selected
	if sel >= 0 and run.slots[sel] != null:
		_panel.add_child(_unit_card(run.slots[sel], false))
	elif _inspect_enemy >= 0:
		_panel.add_child(_unit_card(run.enemy_for_round(run.round)[_inspect_enemy], true))
	else:
		var row: HBoxContainer = Ui.hbox(int(Ui.GAP * 0.5))
		for i: int in run.war.shop_size:
			if i >= run.shop.size():
				var gap: Control = Control.new()
				gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				gap.custom_minimum_size = Vector2(0, UnitCard.HEIGHT)
				row.add_child(gap)
				continue
			var card: UnitCard = UnitCard.new()
			card.setup(run.shop[i], run.gold, MergeHint.copies(run, run.shop[i]).size())
			var idx: int = i
			card.pressed.connect(func() -> void: _buy(idx))
			_cards.append(card)
			row.add_child(card)
		_panel.add_child(row)
	if sel >= 0 and run.slots[sel] != null:
		var sell: Button = Ui.action_button("coin", Strings.SELL % (run.slots[sel] as Piece).value(), func() -> void: _on_sell(sel), "Team")
		sell.custom_minimum_size.x = 380.0
		_actions.add_child(sell)
	else:
		var reroll: Button = Ui.action_button("reroll", Strings.REROLL, _reroll, "Team", str(run.war.reroll_cost), run.gold >= run.war.reroll_cost)
		reroll.custom_minimum_size.x = 380.0
		reroll.accessibility_name = Strings.REROLL_SPOKEN % run.war.reroll_cost
		_actions.add_child(reroll)
	var fight: Button = Ui.action_button("swords", Strings.FIGHT, _fight, "", "", run.field_count() > 0)
	fight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_child(fight)
	_update_tips()


func _unit_card(p: Piece, enemy: bool) -> Control:
	var card: PanelContainer = Ui.panel(Ui.PANEL_HI, Ui.RADIUS)
	card.custom_minimum_size = Vector2(0, PANEL_H)
	var row: HBoxContainer = Ui.hbox(Ui.GAP)
	row.add_child(UnitToken.new(p.def, p.star, enemy, 170.0))
	var col: VBoxContainer = Ui.vbox(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var name: String = "%s · %d %s" % [p.def.title, p.star, UnitInfo.star_word(p.star)]
	col.add_child(Ui.label(name, Ui.FONT_TITLE, Ui.ENEMY.lightened(0.2) if enemy else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(Ui.label(UnitInfo.role_line(p.def.role), Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(Ui.label(UnitInfo.stats_line(run.war, p.def, p.star), Ui.FONT_CAPTION, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(col)
	card.add_child(row)
	return card


func _piece_count() -> int:
	var n: int = 0
	for p: Variant in run.slots:
		if p != null:
			n += 1
	return n


func _buy(i: int) -> void:
	if _state != "shop" or i < 0 or i >= run.shop.size():
		return
	var def: UnitDef = run.shop[i]
	if run.gold < def.cost:
		if i < _cards.size():
			_cards[i].bonk()
		Sfx.play("bonk")
		Sfx.haptic("error")
		return
	var before: int = _piece_count()
	var had: Array = run.slots.duplicate()
	var slot: int = record.buy(i)
	if slot < 0:
		Sfx.play("bonk")
		_toast(Strings.FULL)
		return
	Sfx.play("coin")
	Sfx.haptic("tick")
	_coach.done("buy")
	_field.clear_selection()
	progress.emit("hire", {"id": def.id})
	if _piece_count() <= before:
		_merged(slot, had)
		progress.emit("merge", {"star": (run.slots[slot] as Piece).star})
	else:
		_field.land(slot)
	save_now()
	_show_shop()


func _merged(slot: int, had: Array) -> void:
	var p: Piece = run.slots[slot]
	var sources: Array[int] = []
	for k: int in had.size():
		if had[k] != null and run.slots[k] != had[k] and k != slot:
			sources.append(k)
	_field.merge_into(slot, sources)
	Sfx.play("merge")
	Sfx.haptic("success")
	_coach.done("merge")
	_toast(Strings.MERGED % [p.def.title, p.star])


func _reroll() -> void:
	if _state != "shop":
		return
	if record.reroll():
		Sfx.play("coin", 0.8)
		save_now()
		_show_shop()
	else:
		Sfx.play("bonk")


func _on_move(a: int, b: int) -> void:
	if record.move(a, b):
		Sfx.play("place")
		Sfx.haptic("select")
		_field.land(b)
		if run.field_count() > 0:
			_coach.done("place")
		save_now()
	_show_shop()


func _on_sell(slot: int) -> void:
	if record.sell(slot):
		Sfx.play("coin", 1.2)
		Sfx.haptic("tick")
		_field.clear_selection()
		save_now()
	_show_shop()


func _on_enemy_tapped(i: int) -> void:
	if _state != "shop":
		return
	_inspect_enemy = i if run.enemy_for_round(run.round)[i] != null else -1
	_field.clear_selection()
	_show_shop()


func _on_drag(slot: int) -> void:
	if _state != "shop":
		return
	if slot < 0:
		_field.sell_rect = Rect2()
		_show_shop()
		return
	_clear()
	var p: Piece = run.slots[slot]
	_sell_zone = Ui.panel(Color(Ui.BAD, 0.16), Ui.RADIUS)
	var sb: StyleBoxFlat = Ui.box(Color(Ui.BAD, 0.16), Ui.RADIUS)
	sb.border_color = Ui.BAD
	sb.set_border_width_all(5)
	_sell_zone.add_theme_stylebox_override("panel", sb)
	_sell_zone.custom_minimum_size = Vector2(0, PANEL_H)
	_sell_zone.add_child(Ui.label(Strings.SELL_ZONE % p.value(), Ui.FONT, Ui.BAD.lightened(0.3)))
	_panel.add_child(_sell_zone)
	_actions.add_child(Ui.gap_box(Ui.ACTION_H))
	(func() -> void:
		if _sell_zone != null and is_instance_valid(_sell_zone):
			_field.sell_rect = _sell_zone.get_global_rect()).call_deferred()


func _update_tips() -> void:
	var owned: int = _piece_count()
	_field.hint_front = false
	if owned == 0 and run.round == 1:
		_coach.say("buy", Strings.TIP_BUY)
	elif run.field_count() == 0 and owned > 0 and _coach.say("place", Strings.TIP_PLACE):
		_field.hint_front = true
	elif run.field_count() > 0 and run.round == 1 and _coach.say("fight", Strings.TIP_FIGHT):
		pass
	elif _has_pair() and _coach.say("merge", Strings.TIP_MERGE):
		pass
	else:
		_coach.hide_tip()


func _has_pair() -> bool:
	var seen: Dictionary = {}
	for p: Variant in run.slots:
		if p == null or (p as Piece).star != 1:
			continue
		var id: String = (p as Piece).def.id
		seen[id] = int(seen.get(id, 0)) + 1
		if int(seen[id]) >= 2:
			return true
	return false


# Battle ----------------------------------------------------------------------------------

func _fight() -> void:
	if _state != "shop" or run.phase != WarRun.Phase.SHOP or run.field_count() == 0:
		return
	_coach.done("fight")
	_coach.hide_tip()
	_field.hint_front = false
	_field.clear_selection()
	_inspect_enemy = -1
	_fought = run.round
	_fought_units = run.field_count()
	_fought_front = true
	for c: int in run.war.cols:
		_fought_front = _fought_front and run.slots[c] != null
	_field.shown_round = run.round
	_battle = run.start_battle()
	_result = run.start_battle().run_to_end()
	record.finish_battle(_result)
	save_now()
	_field.start_battle(_battle)
	_acc = 0.0
	_state = "battle"
	for b: BannerDef in run.banners:
		_field.rally(b.roles, b.colour)
	_hud.combat = true
	Sfx.play("horn")
	_clear()
	var box: VBoxContainer = Ui.vbox(8)
	box.custom_minimum_size = Vector2(0, PANEL_H)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var strength: StrengthBar = StrengthBar.new()
	strength.setup(_battle)
	box.add_child(strength)
	_panel.add_child(box)
	var speed: Button = Ui.button("", _toggle_speed, 260.0, "Team")
	speed.name = "Speed"
	_actions.add_child(speed)
	var skip: Button = Ui.action_button("skip", Strings.SKIP, _skip, "Secondary")
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_child(skip)
	_label_speed()


func _toggle_speed() -> void:
	_speed = (_speed + 1) % SPEEDS.size()
	Save.set_value("battle_speed", _speed)
	_label_speed()


func _label_speed() -> void:
	var b: Button = _actions.get_node_or_null("Speed") as Button
	if b == null:
		return
	b.text = Strings.SPEED_1 if _speed == 0 else Strings.SPEED_2
	b.accessibility_name = Strings.SPEED_SPOKEN % Strings.SPEED_NAMES[_speed]


func _skip() -> void:
	if _state != "battle":
		return
	_battle.run_to_end()
	_end_battle()


func _process(delta: float) -> void:
	if _state != "battle":
		return
	_acc += delta * SPEEDS[_speed]
	_field.pace = SPEEDS[_speed]
	while _acc >= run.war.step and _battle.result == Battle.Result.RUNNING:
		_acc -= run.war.step
		_battle.step()
		_field.add_events(_battle.events)
	if _battle.result != Battle.Result.RUNNING:
		_end_battle()


func _end_battle() -> void:
	_state = "result"
	_hud.combat = false
	var won: bool = _result == Battle.Result.WIN
	var lost_units: int = 0
	for f: Battle.Fighter in _battle.fighters:
		if f.side == 0 and not f.alive:
			lost_units += 1
	progress.emit("battle", {"won": won, "round": _fought, "units": _fought_units, "lost_units": lost_units, "full_front": _fought_front})
	_refresh()
	_hud.shown_round = _fought
	_clear()
	if won:
		_field.celebrate()
		Sfx.play("win")
		Sfx.haptic("success")
	else:
		_hud.tear(maxi(run.lives, 0))
		_field.banner_lost(maxi(run.lives, 0))
		Sfx.play("tear")
		Sfx.haptic("thud")
	var box: VBoxContainer = Ui.vbox(8)
	box.custom_minimum_size = Vector2(0, PANEL_H)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: String = Strings.VICTORY if won else (Strings.DRAW if _result == Battle.Result.DRAW else Strings.DEFEAT)
	var head: Label = Ui.label(title, Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD)
	head.accessibility_live = DisplayServer.LIVE_ASSERTIVE
	box.add_child(head)
	var line: String
	if won:
		line = Strings.ROUND_WON_LINE % [run.lives, run.war.lives]
	elif run.lives > 0:
		line = Strings.BANNER_FALLS % run.lives
	else:
		line = Strings.LAST_BANNER
	if _result == Battle.Result.DRAW:
		line += " " + Strings.DRAW_NOTE
	box.add_child(Ui.label(line, Ui.FONT_SMALL, Ui.MUTED))
	_panel.add_child(box)
	var next: Button = Ui.button(Strings.CONTINUE_BATTLE, _continue)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_child(next)
	if not won and run.lives > 0:
		_coach.say("lives", Strings.TIP_LIVES)


func _continue() -> void:
	if _state != "result":
		return
	_coach.done("lives")
	_field.end_battle()
	_battle = null
	if record.is_over():
		_state = "over"
		finished.emit(run.phase == WarRun.Phase.WON, run.stars(), "")
	elif run.phase == WarRun.Phase.BANNER:
		_show_banner()
	else:
		_show_shop()


# Banners ---------------------------------------------------------------------------------

func _show_banner() -> void:
	_state = "banner"
	_refresh()
	_clear()
	_coach.hide_tip()
	_panel.add_child(Ui.label(Strings.RAISE_TITLE, Ui.FONT_TITLE, Ui.GOLD))
	_panel.add_child(Ui.label(Strings.RAISE_LINE, Ui.FONT_SMALL, Ui.MUTED))
	var row: HBoxContainer = Ui.hbox(int(Ui.GAP * 0.5))
	for i: int in run.banner_offers.size():
		var card: BannerCard = BannerCard.new()
		card.setup(run.banner_offers[i])
		var idx: int = i
		card.pressed.connect(func() -> void: _choose(idx))
		row.add_child(card)
	_panel.add_child(row)
	_actions.hide()
	Sfx.play("banner")


func _choose(i: int) -> void:
	if _state != "banner":
		return
	var b: BannerDef = run.banner_offers[i] if i < run.banner_offers.size() else null
	if b == null or not record.choose_banner(i):
		return
	Sfx.play("horn", 1.2)
	Sfx.haptic("select")
	_coach.done("banner")
	progress.emit("banner", {})
	_toast(Strings.RAISED % b.title)
	save_now()
	_field.rally(b.roles, b.colour)
	_show_shop()


# Keys ------------------------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var handled: bool = true
	match k.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			var n: int = int(k.keycode - KEY_1)
			if _state == "shop":
				_buy(n)
			elif _state == "banner":
				_choose(n)
		KEY_R:
			_reroll()
		KEY_F:
			_fight()
		KEY_S:
			if _state == "shop" and _field.selected >= 0:
				_on_sell(_field.selected)
		KEY_X:
			if _state == "battle":
				_toggle_speed()
		KEY_SPACE:
			if _state == "battle":
				_skip()
			elif _state == "result":
				_continue()
			else:
				handled = false
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _toast(text: String) -> void:
	var n: Node = get_parent()
	while n != null and not n.has_method("toast"):
		n = n.get_parent()
	if n != null:
		n.call("toast", text)
