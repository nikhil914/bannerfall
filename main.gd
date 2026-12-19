extends Shell

var war: WarDef = load("res://data/war.tres")
var _next: RunRecord
var _view: WarView


func app_title() -> String:
	return "Bannerfall"


func accent() -> Color:
	return Ui.ENEMY


func make_game(_level: int) -> Control:
	if _next == null:
		_next = saved_run()
	if _next == null:
		_next = RunRecord.new(war, int(Time.get_unix_time_from_system() * 1000.0) % 1000000007)
	_view = WarView.new()
	_view.setup(_next)
	_next = null
	return _view


func saved_run() -> RunRecord:
	var d: Variant = Save.get_value("run", null)
	if not (d is Dictionary):
		return null
	var rec: RunRecord = RunRecord.from_dict(war, d)
	if rec == null or rec.is_over():
		return null
	return rec


func build_title(box: VBoxContainer) -> void:
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var top: HBoxContainer = Ui.hbox(0)
	top.add_child(Ui.spacer())
	top.add_child(Ui.icon_button("settings", Strings.SETTINGS, show_settings))
	box.add_child(top)
	box.add_child(Ui.spacer())
	var hero: Control = Crest.new() if Quality.simple_board() else TitleHero.new()
	hero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(hero)
	box.add_child(Ui.label(app_title(), Ui.FONT_HUGE, Ui.TEXT))
	box.add_child(Ui.label(Strings.TAGLINE, Ui.FONT, Ui.MUTED))
	var rec: Dictionary = Records.from_save(Save.data)
	var line: String = Strings.NO_RECORDS
	if int(rec["played"]) > 0:
		line = Strings.RECORDS % [int(rec["won"]), int(rec["played"]), int(rec["best_wins"])]
	box.add_child(Ui.label(line, Ui.FONT_SMALL, Ui.GOLD))
	box.add_child(Ui.spacer())
	var saved: RunRecord = saved_run()
	var buttons: VBoxContainer = Ui.vbox(Ui.GAP)
	var first: Button
	if saved != null:
		var cont: Button = _two_line(Strings.CONTINUE, Strings.CONTINUE_DETAIL % [saved.run.round, war.rounds, maxi(saved.run.lives, 0), saved.run.gold], func() -> void:
			_next = saved_run()
			if _next != null:
				start_game(0))
		buttons.add_child(cont)
		first = cont
		buttons.add_child(Ui.button(Strings.NEW_CAMPAIGN, _ask_new.bind(saved), 0.0, "Secondary"))
	else:
		first = Ui.button(Strings.NEW_CAMPAIGN, _new_campaign)
		buttons.add_child(first)
	var today: String = Daily.today()
	var daily: Dictionary = Save.get_value("daily", {}) as Dictionary
	if saved == null or saved.daily != today:
		var b: Button
		if daily.has(today):
			var res: Dictionary = daily[today]
			b = Ui.button(Strings.DAILY_DONE % [int(res.get("wins", 0)), war.rounds], func() -> void: pass, 0.0, "Secondary")
			b.disabled = true
		else:
			b = Ui.button(Strings.DAILY % Daily.short(today), _ask_new.bind(saved, today) if saved != null else _new_campaign.bind(today), 0.0, "Secondary")
		buttons.add_child(b)
	var row: HBoxContainer = Ui.hbox(Ui.GAP)
	var help: Button = Ui.button(Strings.HELP, show_help, 0.0, "Quiet")
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(help)
	buttons.add_child(row)
	box.add_child(buttons)
	first.grab_focus.call_deferred()


func _two_line(title: String, detail: String, on_press: Callable) -> Button:
	var b: Button = Ui.button("", on_press)
	b.custom_minimum_size = Vector2(0, Ui.BUTTON_H * 1.35)
	b.accessibility_name = "%s, %s" % [title, detail]
	var col: VBoxContainer = Ui.vbox(0)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(Ui.label(title, Ui.FONT_TITLE, Ui.ON_ACCENT))
	col.add_child(Ui.label(detail, Ui.FONT_CAPTION, Ui.ON_ACCENT))
	Ui.ignore_mouse(col)
	b.add_child(col)
	return b


func _ask_new(saved: RunRecord, date: String = "") -> void:
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 1.5))
	box.add_child(Ui.label(Strings.REPLACE_TITLE, Ui.FONT_TITLE))
	box.add_child(Ui.label(Strings.REPLACE_BODY % saved.run.round, Ui.FONT, Ui.MUTED))
	var keep: Button = Ui.button(Strings.KEEP, close_sheet, 0.0, "Secondary")
	box.add_child(keep)
	box.add_child(Ui.button(Strings.REPLACE_YES, func() -> void:
		close_sheet()
		_new_campaign(date)))
	show_sheet(box, "replace")
	keep.grab_focus.call_deferred()


func _new_campaign(date: String = "") -> void:
	var s: int = Daily.seed_for(date) if date != "" else int(Time.get_unix_time_from_system() * 1000.0) % 1000000007
	_next = RunRecord.new(war, s, date)
	Save.set_value("run", _next.to_dict())
	start_game(0)


func _on_finished(won: bool, stars: int, _text: String) -> void:
	var rec: RunRecord = _view.record if _view != null else null
	if rec == null:
		return
	var run: WarRun = rec.run
	var out: Dictionary = Records.after_war(Records.from_save(Save.data), Save.get_value("daily", {}) as Dictionary, run.wins, stars, won, rec.daily)
	Save.data["records"] = out["records"]
	Save.data["daily"] = out["daily"]
	Save.data["best_wins"] = (out["records"] as Dictionary)["best_wins"]
	Save.data.erase("run")
	Save.flush()
	Sfx.play("win" if won else "lose")
	Sfx.haptic("success" if won else "thud")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	var head: Label = Ui.label(Strings.END_WON if won else Strings.END_LOST, Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD)
	head.accessibility_live = DisplayServer.LIVE_ASSERTIVE
	box.add_child(head)
	if won:
		var st: StarRow = Ui.stars(stars, 110.0)
		st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(st)
		box.add_child(Ui.label(Strings.END_STARS_NOTE, Ui.FONT_CAPTION, Ui.MUTED))
	box.add_child(Ui.label(Strings.END_BATTLES % [run.wins, war.rounds], Ui.FONT, Ui.TEXT))
	var names: PackedStringArray = PackedStringArray()
	for b: BannerDef in run.banners:
		names.append(b.title)
	box.add_child(Ui.label(Strings.END_BANNERS % (", ".join(names) if not names.is_empty() else Strings.END_NONE), Ui.FONT_SMALL, Ui.MUTED))
	if bool(out["new_best"]):
		box.add_child(Ui.label(Strings.END_RECORD, Ui.FONT, Ui.GOLD))
	else:
		box.add_child(Ui.label(Strings.END_BEST % int((out["records"] as Dictionary)["best_wins"]), Ui.FONT_SMALL, Ui.GOLD))
	if rec.daily != "":
		var copy: Button = Ui.button(Strings.COPY_RESULT, func() -> void: pass, 0.0, "Secondary")
		var line: String = Daily.share_line(rec.daily, run.wins, war.rounds, maxi(run.lives, 0), war.lives)
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(line)
			toast(Strings.COPIED))
		box.add_child(copy)
	var again: Button = Ui.button(Strings.NEW_CAMPAIGN, func() -> void:
		close_sheet()
		_new_campaign())
	box.add_child(again)
	box.add_child(Ui.button(Strings.MENU, func() -> void:
		close_sheet()
		show_title(), 0.0, "Secondary"))
	show_sheet(box, "results")
	again.grab_focus.call_deferred()


func build_help(box: VBoxContainer) -> void:
	box.add_child(Ui.label(Strings.HELP, Ui.FONT_BIG, Ui.TEXT))
	for card: Array in Strings.HELP_CARDS:
		var p: PanelContainer = Ui.panel(Ui.PANEL_HI, Ui.RADIUS)
		var col: VBoxContainer = Ui.vbox(8)
		col.add_child(Ui.label(str(card[0]), Ui.FONT_TITLE, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		col.add_child(Ui.label(str(card[1]), Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		p.add_child(col)
		box.add_child(p)
	box.add_child(Ui.label(Strings.HELP_UNITS, Ui.FONT_TITLE, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	for u: UnitDef in war.units:
		var row: HBoxContainer = Ui.hbox(Ui.GAP)
		row.add_child(UnitToken.new(u, 1, false, 140.0))
		var col: VBoxContainer = Ui.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(Ui.label("%s · %s" % [u.title, Strings.GOLD % u.cost], Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		col.add_child(Ui.label(UnitInfo.role_line(u.role), Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(col)
		box.add_child(row)
	box.add_child(Ui.label(Strings.HELP_KEYS, Ui.FONT_TITLE, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(Ui.label(Strings.HELP_KEYS_TEXT, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))


func extra_settings(list: VBoxContainer) -> void:
	list.add_child(setting_row(Strings.GRAPHICS, func() -> String: return Strings.GRAPHICS_NAMES[Quality.setting()], func() -> void:
		Save.set_value(Quality.NAMES_KEY, (Quality.setting() + 1) % Strings.GRAPHICS_NAMES.size())))
	list.add_child(setting_row(Strings.SHAKE, func() -> String: return Strings.SHAKE_NAMES[clampi(int(Save.get_value("shake", 2)), 0, 2)], func() -> void:
		Save.set_value("shake", (clampi(int(Save.get_value("shake", 2)), 0, 2) + 1) % Strings.SHAKE_NAMES.size())))


func reset_records() -> void:
	for key: String in ["records", "daily", "best_wins"]:
		Save.data.erase(key)
	Save.flush()
