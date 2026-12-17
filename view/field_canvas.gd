class_name FieldCanvas
extends Control
## Enemy rows on top, your rows below them, then the bench. Drag a unit to move or swap it,
## or tap it and then tap a place. Plays the battle with lunges, hit flashes and falls.

signal move_requested(from: int, to: int)
signal sell_requested(slot: int)
signal selection_changed(slot: int)
signal enemy_tapped(index: int)
signal drag_changed(slot: int)

const GUTTER: float = 120.0
const HEADER: float = 0.5
const MIDDLE: float = 0.35
const BENCH_LABEL: float = 0.55
const DRAG_START: float = 24.0
const LIFT: float = 150.0
const MAX_NUMBERS: int = 24

var run: WarRun
var battle: Battle
var selected: int = -1
## Rect in global coordinates where a dragged unit is sold, or an empty rect.
var sell_rect: Rect2 = Rect2()
## Pulses the empty front-row places while a tip asks to place a unit.
var hint_front: bool = false
var enabled: bool = true
## Round whose enemy the header names; it stays on the fought round while a battle plays.
var shown_round: int = 1

var _cell: float = 100.0
var _top: float = 0.0
var _press_slot: int = -1
var _press_pos: Vector2 = Vector2.ZERO
var _drag_slot: int = -1
var _drag_pos: Vector2 = Vector2.ZERO
var _hover: int = -1
var _over_sell: bool = false
var _return: Dictionary = {}
var _pops: Dictionary = {}
var _bursts: Array[Dictionary] = []
var _fx: Dictionary = {}
var _numbers: Array[Dictionary] = []
var _hop: float = 0.0
var _time: float = 0.0
var _access_own: Array[Button] = []
var _access_enemy: Array[Button] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	for i: int in run.slots.size():
		_access_own.append(_make_access(i, false))
	for i: int in run.field_size():
		_access_enemy.append(_make_access(i, true))
	resized.connect(_place_access)
	refresh_access()


func _make_access(index: int, enemy: bool) -> Button:
	var b: Button = Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_ALL
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, empty)
	var ring: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0), Ui.RADIUS_SMALL)
	ring.border_color = Ui.TEXT
	ring.set_border_width_all(6)
	b.add_theme_stylebox_override("focus", ring)
	b.pressed.connect(func() -> void:
		if enemy:
			enemy_tapped.emit(index)
		else:
			_activate(index))
	add_child(b)
	return b


func _place_access() -> void:
	for i: int in _access_own.size():
		var r: Rect2 = slot_rect(i).grow(-4)
		_access_own[i].position = r.position
		_access_own[i].size = r.size
	for i: int in _access_enemy.size():
		var r: Rect2 = enemy_rect(i).grow(-4)
		_access_enemy[i].position = r.position
		_access_enemy[i].size = r.size


## Updates the spoken names of every place after the field changes.
func refresh_access() -> void:
	if _access_own.is_empty():
		return
	var enemy: Array = run.enemy_for_round(run.round)
	for i: int in _access_own.size():
		var b: Button = _access_own[i]
		var spoken: String = UnitInfo.slot_name(run.war, 0, i, run.slots[i])
		if i == selected:
			spoken += ", " + Strings.SLOT_SELECTED
		b.accessibility_description = Strings.SLOT_HINT_MOVE if selected >= 0 and i != selected else ""
		b.accessibility_name = spoken
		b.disabled = not _can_edit()
	for i: int in _access_enemy.size():
		_access_enemy[i].accessibility_name = UnitInfo.slot_name(run.war, 1, i, enemy[i])
	_place_access()


func first_access() -> Control:
	return _access_own[0] if not _access_own.is_empty() else null


func _can_edit() -> bool:
	return enabled and battle == null and run.phase == WarRun.Phase.SHOP


func _layout() -> void:
	var w: WarDef = run.war
	var units: float = HEADER + w.rows + MIDDLE + w.rows + BENCH_LABEL + 1.0
	var cols: int = maxi(w.cols, w.bench)
	_cell = maxf(1.0, minf((size.x - GUTTER * 2.0) / cols, size.y / units))
	_top = maxf(0.0, (size.y - units * _cell) * 0.5)


func cell() -> float:
	_layout()
	return _cell


## Rect of one of your places: field slots first, then the bench.
func slot_rect(slot: int) -> Rect2:
	_layout()
	var w: WarDef = run.war
	if slot < run.field_size():
		var row: int = slot / w.cols
		var y: float = _top + (HEADER + w.rows + MIDDLE + row) * _cell
		return Rect2((size.x - _cell * w.cols) * 0.5 + (slot % w.cols) * _cell, y, _cell, _cell)
	var b: int = slot - run.field_size()
	var by: float = _top + (HEADER + w.rows * 2 + MIDDLE + BENCH_LABEL) * _cell
	return Rect2((size.x - _cell * w.bench) * 0.5 + b * _cell, by, _cell, _cell)


## Rect of an enemy place. Row 0 is their front, nearest the middle.
func enemy_rect(index: int) -> Rect2:
	_layout()
	var w: WarDef = run.war
	var row: int = index / w.cols
	var y: float = _top + (HEADER + (w.rows - 1 - row)) * _cell
	return Rect2((size.x - _cell * w.cols) * 0.5 + (index % w.cols) * _cell, y, _cell, _cell)


func _slot_at(p: Vector2) -> int:
	for i: int in run.slots.size():
		if slot_rect(i).has_point(p):
			return i
	return -1


func _enemy_at(p: Vector2) -> int:
	for i: int in run.field_size():
		if enemy_rect(i).has_point(p):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if not _can_edit():
		var tap: InputEventMouseButton = event as InputEventMouseButton
		if tap != null and tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT and battle == null:
			var e: int = _enemy_at(tap.position)
			if e >= 0:
				enemy_tapped.emit(e)
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_press_pos = mb.position
			_press_slot = _slot_at(mb.position)
			if _press_slot < 0 or run.slots[_press_slot] == null:
				_press_slot = -1
		else:
			if _drag_slot >= 0:
				_drop(mb.position)
			elif _press_pos.distance_to(mb.position) < DRAG_START * 2.0:
				_tap(mb.position)
			_press_slot = -1
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm == null:
		return
	if _drag_slot < 0 and _press_slot >= 0 and _press_pos.distance_to(mm.position) > DRAG_START:
		_drag_slot = _press_slot
		_set_selected(-1)
		Sfx.play("tap", 1.2)
		drag_changed.emit(_drag_slot)
	if _drag_slot >= 0:
		_drag_pos = mm.position
		var lifted: Vector2 = _drag_pos - Vector2(0, LIFT)
		var hover: int = _slot_at(lifted)
		if hover < 0:
			hover = _slot_at(_drag_pos)
		_hover = hover
		_over_sell = sell_rect.has_area() and sell_rect.has_point(get_global_transform() * _drag_pos)
		queue_redraw()


func _drop(p: Vector2) -> void:
	var from: int = _drag_slot
	var target: int = _hover
	_drag_slot = -1
	_hover = -1
	drag_changed.emit(-1)
	if _over_sell:
		_over_sell = false
		sell_requested.emit(from)
	elif target >= 0 and target != from:
		move_requested.emit(from, target)
	else:
		_return = {"slot": from, "from": p - Vector2(0, LIFT), "t": 1.0}
		Sfx.play("bonk")
	queue_redraw()


func _tap(p: Vector2) -> void:
	var s: int = _slot_at(p)
	if s < 0:
		var e: int = _enemy_at(p)
		if e >= 0:
			_set_selected(-1)
			enemy_tapped.emit(e)
			return
		_set_selected(-1)
		return
	_activate(s)


## A tap or Enter on one of your places.
func _activate(s: int) -> void:
	if not _can_edit():
		return
	if selected < 0:
		if run.slots[s] != null:
			Sfx.play("tap")
			_set_selected(s)
	elif s == selected:
		_set_selected(-1)
	else:
		var from: int = selected
		_set_selected(-1)
		move_requested.emit(from, s)


func _set_selected(s: int) -> void:
	if selected == s:
		return
	selected = s
	selection_changed.emit(s)
	refresh_access()
	queue_redraw()


func clear_selection() -> void:
	_set_selected(-1)


## Merge pop and spark burst on a place.
func pop(slot: int) -> void:
	_pops[slot] = 1.0
	if not Ui.reduce_motion():
		_bursts.append({"c": slot_rect(slot).get_center(), "t": 1.0})
	queue_redraw()


func land(slot: int) -> void:
	_pops[slot] = 0.5
	queue_redraw()


func start_battle(b: Battle) -> void:
	battle = b
	_fx.clear()
	_numbers.clear()
	_hop = 0.0
	refresh_access()
	queue_redraw()


func end_battle() -> void:
	battle = null
	_fx.clear()
	_numbers.clear()
	refresh_access()
	queue_redraw()


## Survivors hop after a won battle.
func celebrate() -> void:
	if not Ui.reduce_motion():
		_hop = 1.0


func add_events(events: Array[Dictionary]) -> void:
	var calm: bool = Ui.reduce_motion()
	for e: Dictionary in events:
		var a: Battle.Fighter = e["from"]
		var b: Battle.Fighter = e["to"]
		var heal: bool = bool(e["heal"])
		var fa: Dictionary = _fx_for(a)
		var fb: Dictionary = _fx_for(b)
		if not heal and not calm:
			fa["lunge"] = 1.0
			fa["dir"] = (_center(b) - _center(a)).normalized()
		fb["flash"] = 1.0
		fb["heal"] = heal
		Sfx.play("heal" if heal else "hit", randf_range(0.92, 1.08))
		if not b.alive and float(fb.get("fall", 0.0)) <= 0.0 and not bool(fb.get("dead", false)):
			fb["dead"] = true
			fb["fall"] = 1.0
			Sfx.play("fall")
		var amount: int = int(round(float(e["amount"])))
		if amount > 0 and _numbers.size() < MAX_NUMBERS:
			_numbers.append({
				"pos": _center(b) + Vector2(randf_range(-0.15, 0.15) * _cell, -_cell * 0.3),
				"text": ("+%d" % amount) if heal else str(amount),
				"heal": heal,
				"t": 1.0,
			})


func _fx_for(f: Battle.Fighter) -> Dictionary:
	if not _fx.has(f):
		_fx[f] = {"flash": 0.0, "lunge": 0.0, "dir": Vector2.ZERO, "fall": 0.0}
	return _fx[f]


func _center(f: Battle.Fighter) -> Vector2:
	var index: int = f.row * run.war.cols + f.col
	return (enemy_rect(index) if f.side == 1 else slot_rect(index)).get_center()


func _process(delta: float) -> void:
	_time += delta
	var busy: bool = hint_front or _drag_slot >= 0 or _hop > 0.0 or not _return.is_empty() or not _pops.is_empty() or not _bursts.is_empty() or not _numbers.is_empty()
	for k: Variant in _pops.keys():
		_pops[k] = float(_pops[k]) - delta / Ui.SLOW
		if float(_pops[k]) <= 0.0:
			_pops.erase(k)
	for b: Dictionary in _bursts:
		b["t"] = float(b["t"]) - delta / Ui.SLOW
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return float(b["t"]) > 0.0)
	for n: Dictionary in _numbers:
		n["t"] = float(n["t"]) - delta / 0.7
		if not Ui.reduce_motion():
			n["pos"] = (n["pos"] as Vector2) + Vector2(0, -90.0 * delta)
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return float(n["t"]) > 0.0)
	for f: Variant in _fx.keys():
		var d: Dictionary = _fx[f]
		for key: String in ["flash", "lunge"]:
			d[key] = maxf(0.0, float(d[key]) - delta / Ui.FAST / 1.5)
		if float(d["fall"]) > 0.0:
			d["fall"] = maxf(0.0, float(d["fall"]) - delta / Ui.SLOW)
		busy = true
	if not _return.is_empty():
		_return["t"] = float(_return["t"]) - delta / Ui.BASE
		if float(_return["t"]) <= 0.0:
			_return.clear()
	_hop = maxf(0.0, _hop - delta / 0.8)
	if busy or battle != null:
		queue_redraw()


func _draw() -> void:
	_layout()
	var w: WarDef = run.war
	var font: Font = get_theme_default_font()
	var small: int = Ui.fs(Ui.FONT_CAPTION)
	var r: float = _cell * 0.33
	var enemy_top: Rect2 = enemy_rect(w.cols * (w.rows - 1))
	draw_string(font, Vector2(0, enemy_top.position.y - _cell * 0.12), Strings.ENEMY_ZONE % (shown_round if battle != null else run.round), HORIZONTAL_ALIGNMENT_CENTER, size.x, small, Ui.ENEMY.lightened(0.2))
	var bench0: Rect2 = slot_rect(run.field_size())
	draw_string(font, Vector2(0, bench0.position.y - _cell * 0.14), Strings.BENCH, HORIZONTAL_ALIGNMENT_CENTER, size.x, small, Ui.MUTED)
	var mid_y: float = (enemy_rect(0).end.y + slot_rect(0).position.y) * 0.5
	var line_l: float = slot_rect(0).position.x
	var line_r: float = slot_rect(w.cols - 1).end.x
	draw_dashed_line(Vector2(line_l, mid_y), Vector2(line_r, mid_y), Ui.OUTLINE, 4.0, 18.0, true)
	for row: int in w.rows:
		var name: String = Strings.FRONT if row == 0 else Strings.BACK_ROW
		var own: Rect2 = slot_rect(row * w.cols)
		var their: Rect2 = enemy_rect(row * w.cols)
		var gx: float = own.position.x - GUTTER
		draw_string(font, Vector2(gx, own.get_center().y + small * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, GUTTER - 8, small - 4, Ui.MUTED)
		draw_string(font, Vector2(gx, their.get_center().y + small * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, GUTTER - 8, small - 4, Ui.MUTED)
	var editing: bool = _can_edit()
	var mover: int = _drag_slot if _drag_slot >= 0 else selected
	for i: int in run.field_size():
		draw_style_box(Ui.box(Ui.ENEMY_PLATE, Ui.RADIUS_SMALL), enemy_rect(i).grow(-6))
	for i: int in run.slots.size():
		var rect: Rect2 = slot_rect(i).grow(-6)
		var fill: Color = Ui.PANEL_HI if run.is_field(i) else Ui.BENCH_PLATE
		if editing and i == _hover and _drag_slot >= 0:
			fill = fill.lightened(0.2)
		var sb: StyleBoxFlat = Ui.box(fill, Ui.RADIUS_SMALL)
		if not run.is_field(i):
			sb.border_color = Ui.OUTLINE
			sb.set_border_width_all(3)
		if editing and i == selected:
			sb.border_color = Ui.GOLD
			sb.set_border_width_all(7)
		elif editing and mover >= 0 and i != mover:
			sb.border_color = Color(Ui.ALLY, 0.55)
			sb.set_border_width_all(4)
		elif editing and hint_front and i < w.cols and run.slots[i] == null:
			sb.border_color = Color(Ui.GOLD, 0.45 + 0.4 * sin(_time * 5.0))
			sb.set_border_width_all(6)
		draw_style_box(sb, rect)
	if battle == null:
		_draw_lineup(r)
	else:
		_draw_battle(r)
	for b: Dictionary in _bursts:
		var t: float = float(b["t"])
		var c: Vector2 = b["c"]
		for k: int in 10:
			var dir: Vector2 = Vector2.RIGHT.rotated(TAU * k / 10.0)
			var d0: float = _cell * (0.3 + (1.0 - t) * 0.45)
			draw_line(c + dir * d0, c + dir * (d0 + _cell * 0.12 * t), Color(Ui.GOLD, t), 6.0, true)
	for n: Dictionary in _numbers:
		var t: float = float(n["t"])
		var col: Color = Ui.GOOD if bool(n["heal"]) else Ui.TEXT
		var p: Vector2 = n["pos"]
		var sz: int = Ui.fs(Ui.FONT_SMALL)
		draw_string_outline(font, p - Vector2(100, 0), str(n["text"]), HORIZONTAL_ALIGNMENT_CENTER, 200, sz, 10, Color(Ui.BG, minf(1.0, t * 2.0)))
		draw_string(font, p - Vector2(100, 0), str(n["text"]), HORIZONTAL_ALIGNMENT_CENTER, 200, sz, Color(col, minf(1.0, t * 2.0)))
	if _drag_slot >= 0 and run.slots[_drag_slot] != null:
		var p: Piece = run.slots[_drag_slot]
		var at: Vector2 = _drag_pos - Vector2(0, LIFT)
		UnitArt.draw(self, at, r * 1.15, p.def, p.star, false, 0.5 if _over_sell else 1.0)


func _draw_lineup(r: float) -> void:
	var enemy: Array = run.enemy_for_round(run.round)
	for i: int in enemy.size():
		if enemy[i] != null:
			var e: Piece = enemy[i]
			UnitArt.draw(self, enemy_rect(i).get_center() - Vector2(0, r * 0.15), r, e.def, e.star, true)
	for i: int in run.slots.size():
		if run.slots[i] == null or i == _drag_slot:
			continue
		var p: Piece = run.slots[i]
		var c: Vector2 = slot_rect(i).get_center() - Vector2(0, r * 0.15)
		if not _return.is_empty() and int(_return["slot"]) == i:
			var t: float = float(_return["t"])
			var ease_t: float = t * t
			c = c.lerp(_return["from"] as Vector2, ease_t)
		var scale: float = 1.0
		if _pops.has(i) and not Ui.reduce_motion():
			scale += 0.25 * sin(float(_pops[i]) * PI)
		var flash: float = float(_pops.get(i, 0.0)) * 0.6
		UnitArt.draw(self, c, r * scale, p.def, p.star, false, 1.0, flash)


func _draw_battle(r: float) -> void:
	var calm: bool = Ui.reduce_motion()
	for f: Battle.Fighter in battle.fighters:
		var d: Dictionary = _fx.get(f, {})
		var fall: float = float(d.get("fall", 0.0))
		if not f.alive and fall <= 0.0:
			continue
		var c: Vector2 = _center(f) - Vector2(0, r * 0.15)
		var lunge: float = float(d.get("lunge", 0.0))
		if lunge > 0.0:
			c += (d["dir"] as Vector2) * _cell * 0.18 * sin(lunge * PI)
		if _hop > 0.0 and f.side == 0 and f.alive:
			c.y -= absf(sin(_hop * PI * 2.0)) * _cell * 0.15
		var alpha: float = 1.0
		var scale: float = 1.0
		if not f.alive:
			alpha = fall
			if not calm:
				scale = 0.6 + 0.4 * fall
				c.y += (1.0 - fall) * _cell * 0.15
		var flash: float = float(d.get("flash", 0.0))
		UnitArt.draw(self, c, r * scale, f.def, f.star, f.side == 1, alpha, flash)
		if bool(d.get("heal", false)) and flash > 0.0:
			draw_arc(c, r * 1.3, 0, TAU, 32, Color(Ui.GOOD, flash), 6.0, true)
		if f.alive:
			var bar: Rect2 = Rect2(c + Vector2(-_cell * 0.38, -_cell * 0.47), Vector2(_cell * 0.76, 16))
			draw_rect(bar.grow(3), Color(Ui.BG, 0.85))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * f.hp / f.max_hp, bar.size.y)), Ui.GOOD if f.side == 0 else Ui.BAD)
