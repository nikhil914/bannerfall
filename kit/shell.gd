class_name Shell
extends Control
## Base main scene: home, settings, game host, bottom sheets, toasts and back handling.
## The app extends this and overrides the hooks in the first block.

## Least space above the top bar, also on phones without a cutout.
const TOP_SAFE: int = 60

var _root: MarginContainer
var _sheet: Control
var _sheet_meta: String = ""
var _toast: Control
var _screen: String = ""
var _level: int = 0
var _game: Control
var _title_label: Label
var _perf: Label
var _perf_t: float = 0.0
var _version_taps: int = 0


func app_title() -> String:
	return ""


func accent() -> Color:
	return Ui.GOLD


## Returns a Control with signal finished(won: bool, stars: int, text: String).
## It may also have signal title_changed(text: String) and methods help() and save_now().
func make_game(_level_index: int) -> Control:
	return Control.new()


## Builds the home screen into box.
func build_title(_box: VBoxContainer) -> void:
	pass


## Builds the How to play sheet into box.
func build_help(_box: VBoxContainer) -> void:
	pass


## Adds app rows to Settings after the shared ones.
func extra_settings(_list: VBoxContainer) -> void:
	pass


## Called when Reset records is confirmed in Settings.
func reset_records() -> void:
	pass


func _ready() -> void:
	theme = Ui.theme(accent())
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Ui.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_root = MarginContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_apply_margins()
	resized.connect(_apply_margins)
	show_title()


## Keeps content clear of cutouts and system bars. The game runs edge to edge and pads its
## own bottom bar.
func _apply_margins() -> void:
	if _root == null:
		return
	var safe: Vector4 = Ui.safe_insets(size)
	var side_pad: int = 0 if _screen == "game" else int(Ui.PAD * 0.75)
	_root.add_theme_constant_override("margin_left", side_pad + int(safe.x))
	_root.add_theme_constant_override("margin_right", side_pad + int(safe.z))
	_root.add_theme_constant_override("margin_top", maxi(TOP_SAFE, int(safe.y) + 12))
	_root.add_theme_constant_override("margin_bottom", 0 if _screen == "game" else Ui.PAD + int(safe.w))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _game != null and _game.has_method("save_now"):
			_game.call("save_now")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()


func go_back() -> void:
	if _sheet != null:
		var meta: String = _sheet_meta
		close_sheet()
		if meta == "results":
			show_title()
		return
	match _screen:
		"game":
			leave_game()
		"settings":
			show_title()
		_:
			_ask_quit()


func show_title() -> void:
	set_screen("title")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	build_title(box)
	# Scrolls when the screen is short or the text is large.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	_root.add_child(scroll)


func show_help() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	build_help(box)
	var close: Button = Ui.button(Strings.CLOSE, close_sheet, 0.0, "Secondary")
	box.add_child(close)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, minf(size.y * 0.78, 1500.0))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	show_sheet(scroll, "help")
	close.grab_focus.call_deferred()


func show_settings() -> void:
	set_screen("settings")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(top_bar(Strings.SETTINGS, show_title))
	var list: VBoxContainer = Ui.vbox(Ui.GAP)
	list.add_child(_toggle(Strings.SOUND, "sound", true))
	list.add_child(_toggle(Strings.VIBRATION, "haptics", true))
	list.add_child(_setting_row(Strings.REDUCE_MOTION, func() -> String: return Strings.ON if Ui.reduce_motion() else Strings.OFF, func() -> void:
		Save.set_value("reduce_motion", not Ui.reduce_motion())))
	list.add_child(_setting_row(Strings.BATTLE_SPEED, func() -> String: return Strings.SPEED_NAMES[clampi(int(Save.get_value("battle_speed", 0)), 0, 1)], func() -> void:
		Save.set_value("battle_speed", (int(Save.get_value("battle_speed", 0)) + 1) % Strings.SPEED_NAMES.size())))
	extra_settings(list)
	list.add_child(_setting_row(Strings.TEXT_SIZE, func() -> String: return Strings.TEXT_SIZE_NAMES[clampi(int(Save.get_value("text_scale", 0)), 0, 2)], func() -> void:
		Save.set_value("text_scale", (int(Save.get_value("text_scale", 0)) + 1) % Ui.TEXT_SCALES.size())
		theme = Ui.theme(accent())
		show_settings.call_deferred()))
	list.add_child(_setting_row(Strings.TIPS, func() -> String: return Strings.TIPS_AGAIN, func() -> void:
		Save.set_value("tips", [])
		toast(Strings.TIPS_RESET)))
	list.add_child(_setting_row(Strings.PRIVACY, func() -> String: return Strings.PRIVACY_OPEN, func() -> void:
		OS.shell_open(Strings.PRIVACY_URL)))
	list.add_child(_setting_row(Strings.RESET_RECORDS, func() -> String: return "", _ask_reset))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	box.add_child(scroll)
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var vl: Label = Ui.label("%s %s" % [app_title(), version], Ui.FONT_CAPTION, Ui.MUTED)
	if OS.is_debug_build():
		# Debug builds: five taps on the version line show the frame overlay.
		vl.mouse_filter = Control.MOUSE_FILTER_STOP
		_version_taps = 0
		vl.gui_input.connect(func(e: InputEvent) -> void:
			var mb: InputEventMouseButton = e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_version_taps += 1
				if _version_taps >= 5:
					_version_taps = 0
					set_perf_overlay(_perf == null))
	box.add_child(vl)
	_root.add_child(box)
	(list.get_child(0) as Control).grab_focus.call_deferred()


## Three-line frame overlay (fps, draw calls, triangles). Debug builds only.
func set_perf_overlay(on: bool) -> void:
	if not OS.is_debug_build():
		return
	if not on:
		if _perf != null:
			_perf.queue_free()
		_perf = null
		return
	if _perf != null:
		return
	_perf = Ui.label("", Ui.FONT_CAPTION, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_perf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perf.position = Vector2(Ui.PAD, 8)
	_perf.z_index = 100
	add_child(_perf)


func _process(delta: float) -> void:
	if _perf == null:
		return
	_perf_t -= delta
	if _perf_t > 0.0:
		return
	_perf_t = 0.5
	_perf.text = "%d fps\n%d draws\n%d tris" % [
		int(Performance.get_monitor(Performance.TIME_FPS)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
	]


func start_game(level: int) -> void:
	set_screen("game")
	_level = level
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 0.5))
	_game = make_game(level)
	var help: Button = null
	if _game.has_method("help"):
		help = Ui.icon_button("help", Strings.HELP, show_help)
	var bar: HBoxContainer
	if _game.has_method("header"):
		bar = _bar(_game.call("header") as Control, leave_game, help)
	else:
		bar = top_bar(app_title(), leave_game, help)
	bar.custom_minimum_size.y = Ui.MIN_TOUCH
	box.add_child(bar)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	if _game.has_signal("title_changed"):
		_game.connect("title_changed", func(t: String) -> void:
			if _title_label != null:
				_title_label.text = t)
	box.add_child(_game)
	_root.add_child(box)


func leave_game() -> void:
	if _game != null and _game.has_method("save_now"):
		_game.call("save_now")
	show_title()


func _on_finished(won: bool, stars: int, text: String) -> void:
	Sfx.play("win" if won else "lose")
	var box: VBoxContainer = Ui.vbox(Ui.GAP * 2)
	box.add_child(Ui.label(text, Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD))
	box.add_child(Ui.stars(stars, 110.0))
	var menu: Button = Ui.button(Strings.MENU, func() -> void:
		close_sheet()
		show_title())
	box.add_child(menu)
	show_sheet(box, "results")
	menu.grab_focus.call_deferred()


func _ask_quit() -> void:
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 1.5))
	box.add_child(Ui.label(Strings.QUIT_TITLE, Ui.FONT_BIG))
	box.add_child(Ui.label(Strings.QUIT_BODY, Ui.FONT, Ui.MUTED))
	var stay: Button = Ui.button(Strings.KEEP_PLAYING, close_sheet)
	box.add_child(stay)
	box.add_child(Ui.button(Strings.QUIT, func() -> void: get_tree().quit(), 0.0, "Secondary"))
	show_sheet(box, "quit")
	stay.grab_focus.call_deferred()


func _ask_reset() -> void:
	var box: VBoxContainer = Ui.vbox(int(Ui.GAP * 1.5))
	box.add_child(Ui.label(Strings.RESET_ASK, Ui.FONT_TITLE))
	box.add_child(Ui.label(Strings.RESET_BODY, Ui.FONT, Ui.MUTED))
	var cancel: Button = Ui.button(Strings.CANCEL, close_sheet, 0.0, "Secondary")
	box.add_child(cancel)
	box.add_child(Ui.button(Strings.RESET_YES, func() -> void:
		reset_records()
		close_sheet()
		toast(Strings.RESET_DONE)))
	show_sheet(box, "reset")
	cancel.grab_focus.call_deferred()


## Slides a sheet up from the bottom over a dimmed screen. A tap on the dim closes it unless meta is "results".
func show_sheet(content: Control, meta: String = "") -> Control:
	close_sheet()
	var shade: Control = Control.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Ui.SCRIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(dim)
	if meta != "results":
		shade.gui_input.connect(func(e: InputEvent) -> void:
			var mb: InputEventMouseButton = e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_sheet())
	var panel: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = Ui.box(Ui.PANEL, Ui.RADIUS_SHEET)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = Ui.PAD
	sb.content_margin_right = Ui.PAD
	sb.content_margin_top = Ui.PAD
	sb.content_margin_bottom = Ui.PAD * 1.5 + Ui.safe_insets(size).w
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_child(content)
	shade.add_child(panel)
	add_child(shade)
	_sheet = shade
	_sheet_meta = meta
	Sfx.play("sheet")
	if Ui.reduce_motion():
		shade.modulate.a = 0.0
		create_tween().tween_property(shade, "modulate:a", 1.0, Ui.BASE)
	else:
		dim.modulate.a = 0.0
		create_tween().tween_property(dim, "modulate:a", 1.0, Ui.BASE)
		panel.modulate.a = 0.0
		var slide: Callable = func() -> void:
			if not is_instance_valid(panel):
				return
			var end_y: float = panel.position.y
			panel.position.y = end_y + panel.size.y * 0.4
			panel.modulate.a = 1.0
			var tw: Tween = panel.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(panel, "position:y", end_y, Ui.BASE)
		slide.call_deferred()
	return shade


func close_sheet() -> void:
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
		_sheet_meta = ""


func has_sheet() -> bool:
	return _sheet != null


## Short line that fades out by itself: near the bottom, or under the top bar during a war so
## it never covers the action buttons.
func toast(text: String) -> void:
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
	var chip: PanelContainer = Ui.panel(Ui.PANEL_HI, Ui.RADIUS)
	var l: Label = Ui.label(text, Ui.FONT, Ui.TEXT)
	l.accessibility_live = DisplayServer.LIVE_POLITE
	chip.add_child(l)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var in_game: bool = _screen == "game"
	chip.set_anchors_preset(Control.PRESET_CENTER_TOP if in_game else Control.PRESET_CENTER_BOTTOM)
	chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var safe: Vector4 = Ui.safe_insets(size)
	if in_game:
		chip.offset_top = maxf(TOP_SAFE, safe.y + 12.0) + Ui.MIN_TOUCH + Ui.GAP * 0.5
	else:
		chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
		chip.offset_bottom = -Ui.PAD * 4 - safe.w
	chip.custom_minimum_size = Vector2(minf(size.x - Ui.PAD * 2, 900.0), 0)
	add_child(chip)
	_toast = chip
	var tw: Tween = chip.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(chip, "modulate:a", 0.0, Ui.SLOW)
	tw.tween_callback(chip.queue_free)


func set_screen(name: String) -> void:
	close_sheet()
	_screen = name
	_game = null
	_title_label = null
	_apply_margins()
	Ui.clear(_root)


func top_bar(title: String, on_back: Callable, extra: Control = null) -> HBoxContainer:
	var l: Label = Ui.label(title, Ui.FONT_TITLE, Ui.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	_title_label = l
	return _bar(l, on_back, extra)


## Back button, middle and an optional button on the right.
func _bar(middle: Control, on_back: Callable, extra: Control) -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(int(Ui.GAP * 0.5))
	bar.add_child(Ui.icon_button("back", Strings.BACK, on_back))
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(middle)
	if extra != null:
		bar.add_child(extra)
	else:
		bar.add_child(Ui.gap_box(Ui.MIN_TOUCH))
	return bar


func _toggle(text: String, key: String, fallback: bool) -> Button:
	return _setting_row(text, func() -> String: return Strings.ON if bool(Save.get_value(key, fallback)) else Strings.OFF, func() -> void:
		Save.set_value(key, not bool(Save.get_value(key, fallback))))


## One full-width settings row: name on the left, value on the right; pressing runs change.
func setting_row(text: String, value: Callable, change: Callable) -> Button:
	return _setting_row(text, value, change)


func _setting_row(text: String, value: Callable, change: Callable) -> Button:
	var b: Button = Button.new()
	b.theme_type_variation = &"Secondary"
	b.custom_minimum_size = Vector2(0, Ui.BUTTON_H)
	var row: HBoxContainer = Ui.hbox()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = Ui.PAD * 0.75
	row.offset_right = -Ui.PAD * 0.75
	var name_l: Label = Ui.label(text, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(name_l)
	var value_l: Label = Ui.label("", Ui.FONT, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	value_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(value_l)
	Ui.ignore_mouse(row)
	b.add_child(row)
	var refresh: Callable = func() -> void:
		var v: String = String(value.call())
		value_l.text = v
		b.accessibility_name = "%s: %s" % [text, v] if v != "" else text
	refresh.call()
	b.pressed.connect(func() -> void:
		change.call()
		Sfx.play("tap")
		if is_instance_valid(b) and b.is_inside_tree():
			refresh.call())
	return b
