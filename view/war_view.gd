class_name WarView
extends VBoxContainer
## Shop, placement, battle playback and banner choice around a WarRun.

signal finished(won: bool, stars: int, text: String)

const BATTLE_SPEED: float = 1.5

var run: WarRun
var _hud: Label
var _banners: Label
var _field: FieldCanvas
var _info: Label
var _bottom: VBoxContainer
var _battle: Battle
var _acc: float = 0.0


func setup(war: WarDef, seed: int) -> void:
	run = WarRun.new(war, seed)


func _ready() -> void:
	add_theme_constant_override("separation", Ui.GAP)
	_hud = Ui.label("", Ui.FONT, Ui.TEXT)
	add_child(_hud)
	_banners = Ui.label("", Ui.FONT_SMALL - 6, Ui.GOLD)
	add_child(_banners)
	_field = FieldCanvas.new()
	_field.run = run
	_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_field.selection_changed.connect(func(_s: int) -> void: _show_shop())
	add_child(_field)
	_info = Ui.label("", Ui.FONT_SMALL, Ui.MUTED)
	add_child(_info)
	_bottom = Ui.vbox()
	add_child(_bottom)
	_show_shop()


func _refresh_hud() -> void:
	_hud.text = "Round %d/%d    Lives %d    Gold %d" % [run.round, run.war.rounds, run.lives, run.gold]
	var names: PackedStringArray = PackedStringArray()
	for b: BannerDef in run.banners:
		names.append(b.title)
	_banners.text = "Banners: " + ", ".join(names) if not names.is_empty() else ""
	_field.queue_redraw()


func _show_shop() -> void:
	_refresh_hud()
	Ui.clear(_bottom)
	var sel: int = _field.selected
	if sel >= 0 and run.slots[sel] != null:
		var p: Piece = run.slots[sel]
		var scale: float = pow(run.war.star_mult, p.star - 1)
		_info.text = "%s, star %d: %d health, %d attack, reach %d" % [p.def.title, p.star, int(p.def.hp * scale), int(p.def.attack * scale), p.def.reach]
	else:
		_info.text = "Buy units, place them, then fight. Three of a kind merge."
	var shop: HBoxContainer = Ui.hbox(12)
	for i: int in run.shop.size():
		var u: UnitDef = run.shop[i]
		var idx: int = i
		var b: Button = Ui.button("%s\n%d gold" % [u.title, u.cost], func() -> void:
			if run.buy(idx) >= 0:
				Sfx.play("coin")
			else:
				Sfx.play("bad")
			_show_shop())
		b.custom_minimum_size = Vector2(0, Ui.BUTTON_H * 1.3)
		b.add_theme_font_size_override("font_size", Ui.FONT_SMALL - 4)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = run.gold < u.cost
		var stripe: ColorRect = ColorRect.new()
		stripe.color = u.colour
		stripe.custom_minimum_size = Vector2(0, 10)
		stripe.set_anchors_preset(Control.PRESET_TOP_WIDE)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(stripe)
		shop.add_child(b)
	_bottom.add_child(shop)
	var row: HBoxContainer = Ui.hbox()
	var reroll: Button = Ui.button("Reroll (%d)" % run.war.reroll_cost, func() -> void:
		run.reroll()
		_show_shop())
	reroll.disabled = run.gold < run.war.reroll_cost
	reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(reroll)
	if sel >= 0 and run.slots[sel] != null:
		var sell: Button = Ui.button("Sell +%d" % (run.slots[sel] as Piece).value(), func() -> void:
			run.sell(_field.selected)
			_field.selected = -1
			Sfx.play("coin")
			_show_shop())
		sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sell)
	var fight: Button = Ui.button("Fight", _start_battle)
	fight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fight.disabled = run.field_count() == 0
	row.add_child(fight)
	_bottom.add_child(row)


func _start_battle() -> void:
	_field.selected = -1
	_battle = run.start_battle()
	_field.battle = _battle
	_acc = 0.0
	Ui.clear(_bottom)
	_info.text = "Fighting..."
	var skip: Button = Ui.button("Skip", func() -> void:
		_battle.run_to_end()
		_end_battle())
	_bottom.add_child(skip)
	Sfx.play("tap")


func _process(delta: float) -> void:
	if _battle == null or _battle.result != Battle.Result.RUNNING:
		return
	_acc += delta * BATTLE_SPEED
	while _acc >= run.war.step and _battle.result == Battle.Result.RUNNING:
		_acc -= run.war.step
		_battle.step()
		_field.add_events(_battle.events)
		if not _battle.events.is_empty():
			Sfx.play("tap")
	_field.queue_redraw()
	if _battle.result != Battle.Result.RUNNING:
		_end_battle()


func _end_battle() -> void:
	var res: Battle.Result = _battle.result
	Ui.clear(_bottom)
	var won: bool = res == Battle.Result.WIN
	_info.text = "Victory!" if won else ("Draw. You lose a life." if res == Battle.Result.DRAW else "Defeat. You lose a life.")
	Sfx.play("win" if won else "bad")
	Sfx.buzz(40)
	_bottom.add_child(Ui.button("Continue", func() -> void:
		run.finish_battle(res)
		_battle = null
		_field.battle = null
		_after_battle()))


func _after_battle() -> void:
	match run.phase:
		WarRun.Phase.WON, WarRun.Phase.LOST:
			var won: bool = run.phase == WarRun.Phase.WON
			if run.wins > int(Save.get_value("best_wins", 0)):
				Save.set_value("best_wins", run.wins)
			finished.emit(won, run.stars(), "Battles won: %d of %d\nLives left: %d" % [run.wins, run.war.rounds, maxi(run.lives, 0)])
		WarRun.Phase.BANNER:
			_show_banner_choice()
		_:
			_show_shop()


func _show_banner_choice() -> void:
	_refresh_hud()
	Ui.clear(_bottom)
	_info.text = "Raise a banner. It lasts the whole run."
	for i: int in run.banner_offers.size():
		var b: BannerDef = run.banner_offers[i]
		var idx: int = i
		var btn: Button = Ui.button("%s: %s" % [b.title, b.text], func() -> void:
			run.choose_banner(idx)
			Sfx.play("good")
			_show_shop())
		btn.add_theme_font_size_override("font_size", Ui.FONT_SMALL)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bottom.add_child(btn)
