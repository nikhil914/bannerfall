extends Shell

var war: WarDef = load("res://data/war.tres")
var _next: RunRecord
var _view: WarView
## The first launch of a new player opens straight into round 1, once per app start.
var _booted: bool = false


func app_title() -> String:
	return "Bannerfall"


func accent() -> Color:
	return Ui.GOLD


func _is_new_player() -> bool:
	return int(Records.from_save(Save.data)["played"]) == 0


func show_title() -> void:
	if not _booted:
		_booted = true
		if _is_new_player() and saved_run() == null:
			_new_campaign()
			return
	Engine.max_fps = 30
	super.show_title()


func start_game(level: int) -> void:
	Engine.max_fps = 60
	super.start_game(level)


func show_settings() -> void:
	Engine.max_fps = 30
	super.show_settings()


func make_game(_level: int) -> Control:
	if _next == null:
		_next = saved_run()
	if _next == null:
		_next = RunRecord.new(war, int(Time.get_unix_time_from_system() * 1000.0) % 1000000007)
	_view = WarView.new()
	_view.setup(_next)
	_view.progress.connect(_on_progress)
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


func _on_progress(event: String, info: Dictionary) -> void:
	var lines: Array[Dictionary] = Progress.apply(Save.data, event, info, Daily.today())
	Save.flush()
	if not lines.is_empty():
		var texts: PackedStringArray = PackedStringArray()
		for l: Dictionary in lines:
			texts.append(str(l["text"]))
		toast("\n".join(texts))
		Sfx.play("good")


# Home ------------------------------------------------------------------------------------

func build_title(box: VBoxContainer) -> void:
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var veteran: bool = not _is_new_player()
	var top: HBoxContainer = Ui.hbox(0)
	top.add_child(Ui.spacer())
	top.add_child(Ui.icon_button("settings", Strings.SETTINGS, show_settings))
	box.add_child(top)
	box.add_child(Ui.spacer())
	var hero: Control = Crest.new() if Quality.simple_board() else TitleHero.new()
	if veteran:
		hero.custom_minimum_size = Vector2(190, 190)
	hero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(hero)
	box.add_child(Ui.label(app_title(), Ui.FONT_HUGE, Ui.TEXT))
	box.add_child(Ui.label(Strings.TAGLINE, Ui.FONT, Ui.MUTED))
	var today: String = Daily.today()
	var rec: Dictionary = Records.from_save(Save.data)
	var line: String = Strings.NO_RECORDS
	if int(rec["played"]) > 0:
		line = Strings.RECORDS % [int(rec["won"]), int(rec["played"]), int(rec["best_wins"])]
	var last: int = Streak.day_number(str(Save.get_value("last_day", "")))
	if last >= 0 and Streak.day_number(today) - last >= 2:
		line = Strings.WELCOME_BACK
	box.add_child(Ui.label(line, Ui.FONT_SMALL, Ui.GOLD))
	box.add_child(Ui.spacer())
	var saved: RunRecord = saved_run()
	var buttons: VBoxContainer = Ui.vbox(int(Ui.GAP * 0.75))
	var first: Button
	if saved != null:
		var cont: Button = _two_line(Strings.CONTINUE, Strings.CONTINUE_DETAIL % [saved.run.round, war.rounds, maxi(saved.run.lives, 0), saved.run.gold], func() -> void:
			_next = saved_run()
			if _next != null:
				start_game(0))
		buttons.add_child(cont)
		first = cont
	if veteran:
		var daily: Dictionary = Save.get_value("daily", {}) as Dictionary
		var streak: int = Streak.current_on(Save.get_value("streak", {}) as Dictionary, today)
		if daily.has(today):
			var res: Dictionary = daily[today]
			var done: Button = Ui.button(Strings.DAILY_DONE % [int(res.get("wins", 0)), war.rounds], func() -> void: pass, 0.0, "Secondary")
			done.disabled = true
			buttons.add_child(done)
		elif saved == null or saved.daily != today:
			var label: String = Strings.DAILY_STREAK % [Daily.short(today), streak] if streak > 0 else Strings.DAILY % Daily.short(today)
			var d: Button = Ui.button(label, _ask_new.bind(saved, today) if saved != null else _new_campaign.bind(today), 0.0, "" if saved == null else "Secondary")
			buttons.add_child(d)
			if first == null:
				first = d
	if saved != null:
		buttons.add_child(Ui.button(Strings.NEW_CAMPAIGN, _ask_new.bind(saved), 0.0, "Secondary"))
	else:
		var fresh: Button = Ui.button(Strings.NEW_CAMPAIGN, _new_campaign, 0.0, "Secondary" if first != null else "")
		buttons.add_child(fresh)
		if first == null:
			first = fresh
	if veteran:
		buttons.add_child(_goals_panel(today))
	var row: HBoxContainer = Ui.hbox(int(Ui.GAP * 0.25))
	var quiet: Array = [[Strings.HELP, show_help]]
	if veteran:
		quiet = [[Strings.LOOKS, show_looks], [Strings.RECORDS_TITLE, show_records], [Strings.DAILY_PRACTICE, show_past_dailies], [Strings.HELP, show_help]]
	for q: Array in quiet:
		var b: Button = Ui.button(str(q[0]), q[1] as Callable, 0.0, "Quiet")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.4 if str(q[0]).length() > 10 else 1.0
		b.add_theme_font_size_override("font_size", Ui.fs(Ui.FONT_CAPTION if veteran else Ui.FONT))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
	buttons.add_child(row)
	box.add_child(buttons)
	first.grab_focus.call_deferred()


func _goals_panel(today: String) -> Control:
	var goals: Dictionary = DailyGoals.for_date(Save.get_value("goals", {}), today)
	var panel: PanelContainer = Ui.panel(Ui.PANEL, Ui.RADIUS)
	var col: VBoxContainer = Ui.vbox(2)
	col.add_child(Ui.label(Strings.GOALS_TITLE, Ui.FONT_SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var streak: Dictionary = Streak.from_save(Save.get_value("streak", {}))
	col.add_child(Ui.label(Strings.STREAK_LINE % [Streak.current_on(streak, today), int(streak["best"]), int(streak["days"])], Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var ids: Array = goals["ids"]
	for i: int in ids.size():
		var id: String = str(ids[i])
		var row: HBoxContainer = Ui.hbox(int(Ui.GAP * 0.5))
		var done: bool = DailyGoals.is_done(goals, id)
		var text: String = str(Strings.GOALS.get(id, id))
		var l: Label = Ui.label(text, Ui.FONT_CAPTION, Ui.MUTED if done else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var prog: String = "✓" if done else "%d/%d" % [DailyGoals.progress(goals, id), DailyGoals.target(id)]
		var pl: Label = Ui.label(prog, Ui.FONT_CAPTION, Ui.GOOD if done else Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		pl.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(pl)
		row.accessibility_name = Strings.GOAL_DONE_SPOKEN % text if done else Strings.GOAL_SPOKEN % [text, DailyGoals.progress(goals, id), DailyGoals.target(id)]
		if DailyGoals.can_swap(goals, i):
			var idx: int = i
			var swap: Button = Ui.icon_button("reroll", Strings.GOAL_SWAP_SPOKEN % text, func() -> void:
				Save.set_value("goals", DailyGoals.swap(DailyGoals.for_date(Save.get_value("goals", {}), Daily.today()), idx))
				show_title())
			swap.custom_minimum_size = Vector2(Ui.MIN_TOUCH * 0.8, Ui.MIN_TOUCH * 0.8)
			row.add_child(swap)
		col.add_child(row)
	col.add_child(Ui.label(Strings.GOALS_NOTE, Ui.FONT_CAPTION - 6, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	panel.add_child(col)
	return panel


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


func _ask_new(saved: RunRecord, date: String = "", practice: String = "", seed_override: int = -1) -> void:
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 1.5))
	box.add_child(Ui.label(Strings.REPLACE_TITLE, Ui.FONT_TITLE))
	box.add_child(Ui.label(Strings.REPLACE_BODY % saved.run.round, Ui.FONT, Ui.MUTED))
	var keep: Button = Ui.button(Strings.KEEP, close_sheet, 0.0, "Secondary")
	box.add_child(keep)
	box.add_child(Ui.button(Strings.REPLACE_YES, func() -> void:
		close_sheet()
		_new_campaign(date, practice, seed_override)))
	show_sheet(box, "replace")
	keep.grab_focus.call_deferred()


## Starts a war. date: today's daily. practice: a past daily played again. seed_override:
## replays a seed from the war history.
func _new_campaign(date: String = "", practice: String = "", seed_override: int = -1) -> void:
	var s: int = int(Time.get_unix_time_from_system() * 1000.0) % 1000000007
	if date != "":
		s = Daily.seed_for(date)
	elif practice != "":
		s = Daily.seed_for(practice)
	elif seed_override >= 0:
		s = seed_override
	_next = RunRecord.new(war, s, date)
	_next.practice = practice
	Save.set_value("run", _next.to_dict())
	start_game(0)


func _start_or_ask(date: String = "", practice: String = "", seed_override: int = -1) -> void:
	close_sheet()
	var saved: RunRecord = saved_run()
	if saved != null:
		_ask_new(saved, date, practice, seed_override)
	else:
		_new_campaign(date, practice, seed_override)


# Results ---------------------------------------------------------------------------------

func _on_finished(won: bool, stars: int, _text: String) -> void:
	var rec: RunRecord = _view.record if _view != null else null
	if rec == null:
		return
	var run: WarRun = rec.run
	var first_war: bool = _is_new_player()
	var out: Dictionary = Records.after_war(Records.from_save(Save.data), Save.get_value("daily", {}) as Dictionary, run.wins, stars, won, rec.daily)
	Save.data["records"] = out["records"]
	Save.data["daily"] = out["daily"]
	Save.data["best_wins"] = (out["records"] as Dictionary)["best_wins"]
	Save.data.erase("run")
	var lines: Array[Dictionary] = Progress.apply(Save.data, "war", {
		"won": won, "wins": run.wins, "stars": stars, "daily": rec.daily, "practice": rec.practice,
		"seed": rec.seed, "stars_seen": rec.stars_seen,
	}, Daily.today())
	Save.flush()
	Sfx.play("win" if won else "lose")
	Sfx.haptic("success" if won else "thud")
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 0.75))
	var head: Label = Ui.label(Strings.END_WON if won else Strings.END_LOST, Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD)
	head.accessibility_live = DisplayServer.LIVE_ASSERTIVE
	box.add_child(head)
	if won:
		var st: StarRow = Ui.stars(stars, 100.0)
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
		var streak: Dictionary = Streak.from_save(Save.get_value("streak", {}))
		box.add_child(Ui.label(Strings.STREAK_LINE % [int(streak["current"]), int(streak["best"]), int(streak["days"])], Ui.FONT_SMALL, Ui.TEXT))
	for l: Dictionary in lines:
		if str(l["kind"]) in ["look", "achievement", "goals", "streak"]:
			box.add_child(Ui.label(str(l["text"]), Ui.FONT_SMALL, Ui.GOLD))
	if first_war:
		box.add_child(Ui.label(Strings.FIRST_WAR_DONE, Ui.FONT_SMALL, Ui.GOOD))
	var next: Dictionary = Collection.next_goal(Progress.stats(Save.data))
	if not next.is_empty():
		box.add_child(_progress_bar(Strings.NEXT_LOOK % [Strings.LOOK_NAMES.get(next["id"], next["id"]), int(next["have"]), int(next["need"])], float(next["have"]) / float(next["need"])))
	if rec.daily != "":
		var copy: Button = Ui.button(Strings.COPY_RESULT, func() -> void: pass, 0.0, "Secondary")
		var line: String = Daily.share_line(rec.daily, run.wins, war.rounds, maxi(run.lives, 0), war.lives)
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(line)
			toast(Strings.COPIED))
		box.add_child(copy)
	var again: Button = Ui.button(Strings.NEW_WAR, func() -> void:
		close_sheet()
		_new_campaign())
	box.add_child(again)
	var row: HBoxContainer = Ui.hbox(int(Ui.GAP * 0.5))
	var seed: int = rec.seed
	var replay: Button = Ui.button(Strings.REPLAY_WAR, func() -> void:
		close_sheet()
		_new_campaign("", "", seed), 0.0, "Secondary")
	replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(replay)
	var menu: Button = Ui.button(Strings.MENU, func() -> void:
		close_sheet()
		show_title(), 0.0, "Secondary")
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(menu)
	box.add_child(row)
	box.add_child(Ui.label(Strings.STEP_HERE, Ui.FONT_CAPTION, Ui.MUTED))
	show_sheet(_scroll(box, 0.82), "results")
	again.grab_focus.call_deferred()


func _progress_bar(text: String, k: float) -> Control:
	var col: VBoxContainer = Ui.vbox(6)
	col.add_child(Ui.label(text, Ui.FONT_CAPTION, Ui.MUTED))
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = clampf(k, 0.0, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 22)
	bar.add_theme_stylebox_override("background", Ui.box(Ui.PANEL_HI, 11))
	bar.add_theme_stylebox_override("fill", Ui.box(Ui.GOLD, 11))
	bar.accessibility_name = text
	col.add_child(bar)
	return col


func _scroll(box: VBoxContainer, share: float) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m: MarginContainer = MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", int(Ui.GAP * 1.2))
	m.add_child(box)
	scroll.add_child(m)
	scroll.custom_minimum_size = Vector2(0, minf(size.y * share, 1600.0))
	return scroll


# Sheets ----------------------------------------------------------------------------------

func show_looks() -> void:
	var st: Dictionary = Progress.stats(Save.data)
	var on: Dictionary = Collection.equipped(st, Save.get_value("looks_on", {}) as Dictionary)
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 0.6))
	box.add_child(Ui.label(Strings.LOOKS, Ui.FONT_BIG, Ui.TEXT))
	box.add_child(Ui.label(Strings.LOOKS_LINE, Ui.FONT_CAPTION, Ui.MUTED))
	var first: Button = null
	for kind: String in Looks.KINDS:
		box.add_child(Ui.label(str(Strings.LOOK_KINDS[kind]), Ui.FONT_TITLE, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		var entries: Array = [["", str(Looks.DEFAULTS[kind])]]
		for id: String in Collection.ITEMS:
			if str((Collection.ITEMS[id] as Array)[0]) == kind:
				entries.append([id, str((Collection.ITEMS[id] as Array)[1])])
		for e: Array in entries:
			var id: String = str(e[0])
			var look: String = str(e[1])
			var owned: bool = id == "" or Collection.is_unlocked(st, id)
			var name: String = str(Strings.LOOK_DEFAULTS[kind]) if id == "" else str(Strings.LOOK_NAMES.get(id, id))
			var status: String
			if not owned:
				status = Strings.LOOK_PROGRESS % [str(Strings.LOOK_HOW[id]), Collection.have(st, id), Collection.need(id)]
			elif str(on[kind]) == look:
				status = Strings.LOOK_IN_USE
			else:
				status = Strings.LOOK_USE
			var b: Button = _look_row(kind, look, name, status, not owned)
			if owned:
				var k: String = kind
				var lk: String = look
				b.pressed.connect(func() -> void:
					var want: Dictionary = (Save.get_value("looks_on", {}) as Dictionary).duplicate()
					want[k] = lk
					Save.set_value("looks_on", want)
					Sfx.play("good")
					show_looks())
			else:
				b.disabled = true
			if first == null:
				first = b
			box.add_child(b)
	box.add_child(Ui.label(Strings.CODEX, Ui.FONT_TITLE, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var codex: Dictionary = Save.get_value("codex", {}) as Dictionary
	for u: UnitDef in war.units:
		var row: HBoxContainer = Ui.hbox(Ui.GAP)
		var seen: bool = codex.has(u.id)
		var tok: UnitToken = UnitToken.new(u, maxi(1, int((codex.get(u.id, {}) as Dictionary).get("star", 1))), false, 110.0)
		tok.dim = not seen
		row.add_child(tok)
		var col: VBoxContainer = Ui.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(Ui.label(u.title, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		var e: Dictionary = codex.get(u.id, {})
		var line: String = Strings.CODEX_LINE % [int(e.get("star", 0)), int(e.get("best_war", 0))] if seen else Strings.CODEX_NONE
		col.add_child(Ui.label(line, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(col)
		row.accessibility_name = "%s, %s" % [u.title, line]
		box.add_child(row)
	var close: Button = Ui.button(Strings.CLOSE, close_sheet, 0.0, "Secondary")
	box.add_child(close)
	show_sheet(_scroll(box, 0.8), "looks")
	(first if first != null else close).grab_focus.call_deferred()


func _look_row(kind: String, look: String, name: String, status: String, locked: bool) -> Button:
	var b: Button = Button.new()
	b.theme_type_variation = &"Secondary"
	b.custom_minimum_size = Vector2(0, 132)
	b.accessibility_name = Strings.LOOK_SPOKEN % [name, status]
	var row: HBoxContainer = Ui.hbox(Ui.GAP)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = Ui.PAD * 0.4
	row.offset_right = -Ui.PAD * 0.6
	row.add_child(LookSwatch.new(kind, look, locked))
	var col: VBoxContainer = Ui.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(Ui.label(name, Ui.FONT, Ui.MUTED if locked else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(Ui.label(status, Ui.FONT_CAPTION, Ui.MUTED if locked else Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(col)
	Ui.ignore_mouse(row)
	b.add_child(row)
	return b


func show_records() -> void:
	var st: Dictionary = Progress.stats(Save.data)
	var rec: Dictionary = Records.from_save(Save.data)
	var streak: Dictionary = Streak.from_save(Save.get_value("streak", {}))
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 0.5))
	box.add_child(Ui.label(Strings.RECORDS_TITLE, Ui.FONT_BIG, Ui.TEXT))
	box.add_child(Ui.label(Strings.STATS, Ui.FONT_TITLE, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var rows: Array = []
	for r: Array in Strings.STAT_ROWS:
		rows.append([str(r[0]), str(int(st.get(str(r[1]), 0)))])
	rows.append([Strings.STAT_STREAK, str(Streak.current_on(streak, Daily.today()))])
	rows.append([Strings.STAT_BEST_STREAK, str(int(streak["best"]))])
	rows.append([Strings.STAT_BEST_WAR, Strings.STAT_BEST_WAR_VALUE % [int(rec["best_wins"]), war.rounds]])
	rows.append([Strings.STAT_FEWEST, str(war.lives - int(rec["best_stars"])) if int(rec["won"]) > 0 else Strings.STAT_NONE])
	var fav: String = Progress.favourite(st)
	var fav_name: String = Strings.STAT_NONE
	for u: UnitDef in war.units:
		if u.id == fav:
			fav_name = u.title
	rows.append([Strings.STAT_FAVOURITE, fav_name])
	for r: Array in rows:
		box.add_child(_pair(str(r[0]), str(r[1])))
	box.add_child(Ui.label(Strings.ACHIEVEMENTS_TITLE, Ui.FONT_TITLE, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	for id: String in Achievements.DEFS:
		var a: Array = Strings.ACHIEVEMENTS.get(id, [id, ""])
		var done: bool = Achievements.have(st, id) >= Achievements.need(id)
		var value: String = "✓" if done else Strings.ACHIEVEMENT_PROGRESS % [Achievements.have(st, id), Achievements.need(id)]
		box.add_child(_pair("%s · %s" % [a[0], a[1]], value, done))
	box.add_child(Ui.label(Strings.HISTORY, Ui.FONT_TITLE, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var hist: Array = Save.get_value("history", []) as Array
	if hist.is_empty():
		box.add_child(Ui.label(Strings.HISTORY_EMPTY, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	for e: Variant in hist:
		if not (e is Dictionary):
			continue
		var h: Dictionary = e
		var row: HBoxContainer = Ui.hbox(Ui.GAP)
		var text: String = Strings.HISTORY_ROW % [Daily.short(str(h.get("date", ""))), int(h.get("wins", 0)), war.rounds, int(h.get("seed", 0))]
		if str(h.get("daily", "")) != "":
			text += " · " + Strings.HISTORY_DAILY
		var l: Label = Ui.label(text, Ui.FONT_CAPTION, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var seed: int = int(h.get("seed", 0))
		var rb: Button = Ui.button(Strings.REPLAY, func() -> void: _start_or_ask("", "", seed), 0.0, "Secondary")
		rb.accessibility_name = Strings.REPLAY_SPOKEN % seed
		rb.add_theme_font_size_override("font_size", Ui.fs(Ui.FONT_CAPTION))
		row.add_child(rb)
		box.add_child(row)
	var close: Button = Ui.button(Strings.CLOSE, close_sheet, 0.0, "Secondary")
	box.add_child(close)
	show_sheet(_scroll(box, 0.8), "records")
	close.grab_focus.call_deferred()


func _pair(name: String, value: String, good: bool = false) -> Control:
	var row: HBoxContainer = Ui.hbox(Ui.GAP)
	var l: Label = Ui.label(name, Ui.FONT_CAPTION, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var v: Label = Ui.label(value, Ui.FONT_CAPTION, Ui.GOOD if good else Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	v.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(v)
	row.accessibility_name = "%s: %s" % [name, value]
	return row


## The last 7 daily wars, playable again as practice.
func show_past_dailies() -> void:
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 0.6))
	box.add_child(Ui.label(Strings.DAILY_PRACTICE, Ui.FONT_BIG, Ui.TEXT))
	box.add_child(Ui.label(Strings.DAILY_PRACTICE_LINE, Ui.FONT_CAPTION, Ui.MUTED))
	var daily: Dictionary = Save.get_value("daily", {}) as Dictionary
	var first: Button = null
	for date: String in past_dates(Daily.today(), 7):
		var label: String = "%s · %s" % [Daily.short(date), Strings.PRACTICE]
		if daily.has(date):
			label += " · " + Strings.DAILY_DONE % [int((daily[date] as Dictionary).get("wins", 0)), war.rounds]
		var d: String = date
		var b: Button = Ui.button(label, func() -> void: _start_or_ask("", d), 0.0, "Secondary")
		b.add_theme_font_size_override("font_size", Ui.fs(Ui.FONT_SMALL))
		box.add_child(b)
		if first == null:
			first = b
	var close: Button = Ui.button(Strings.CLOSE, close_sheet, 0.0, "Quiet")
	box.add_child(close)
	show_sheet(_scroll(box, 0.75), "past")
	first.grab_focus.call_deferred()


## The count dates before today, newest first.
static func past_dates(today: String, count: int) -> Array[String]:
	var out: Array[String] = []
	var p: PackedStringArray = today.split("-")
	if p.size() != 3:
		return out
	var unix: int = Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12, "minute": 0, "second": 0})
	for k: int in range(1, count + 1):
		out.append(Daily.date_string(Time.get_date_dict_from_unix_time(unix - k * 86400)))
	return out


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
	list.add_child(setting_row(Strings.BANNER_PATTERNS, func() -> String: return Strings.ON if BannerArt.patterns_on() else Strings.OFF, func() -> void:
		Save.set_value(BannerArt.PATTERN_KEY, not BannerArt.patterns_on())))
	list.add_child(setting_row(Strings.SHAKE, func() -> String: return Strings.SHAKE_NAMES[clampi(int(Save.get_value("shake", 2)), 0, 2)], func() -> void:
		Save.set_value("shake", (clampi(int(Save.get_value("shake", 2)), 0, 2) + 1) % Strings.SHAKE_NAMES.size())))


func reset_records() -> void:
	for key: String in ["records", "daily", "best_wins", "history"]:
		Save.data.erase(key)
	Save.flush()
