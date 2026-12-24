class_name WarStage
extends Control
## What the war view needs from any field drawer: layout of every place, taps, drag, keys,
## screen reader buttons and the events it plays. WarStage2D draws it flat, WarStage3D as a
## diorama. Both use the same rects, so input and accessibility behave the same.

signal move_requested(from: int, to: int)
signal sell_requested(slot: int)
signal selection_changed(slot: int)
signal enemy_tapped(index: int)
signal drag_changed(slot: int)

const GUTTER: float = 120.0
const HEADER: float = 0.45
const MIDDLE: float = 0.35
const BENCH_LABEL: float = 0.5
## Space under the bench, so its front edge shows.
const FOOT: float = 0.14
const DRAG_START: float = 24.0
const LIFT: float = 150.0

var run: WarRun
var battle: Battle
var selected: int = -1
## Rect in global coordinates where a dragged unit is sold, or an empty rect.
var sell_rect: Rect2 = Rect2()
## Pulses the empty front-row places while a tip asks to place a unit.
var hint_front: bool = false
## Places whose units a shop card would merge right now.
var merge_slots: Array[int] = []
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
## Place a tapped move started from, while it is being carried out. -1 for a dragged one.
var _moved_from: int = -1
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
	b.focus_entered.connect(func() -> void: _on_focus(index, enemy))
	b.focus_exited.connect(func() -> void: _on_focus(-1, enemy))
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
	_changed()


func first_access() -> Control:
	return _access_own[0] if not _access_own.is_empty() else null


func _can_edit() -> bool:
	return enabled and battle == null and run.phase == WarRun.Phase.SHOP


func _layout() -> void:
	var w: WarDef = run.war
	var units: float = HEADER + w.rows + MIDDLE + w.rows + BENCH_LABEL + 1.0 + FOOT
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


## Screen rect of a place by side: 0 yours (field then bench), 1 enemy.
func cell_rect(side: int, index: int) -> Rect2:
	return enemy_rect(index) if side == 1 else slot_rect(index)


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
				_on_press(_press_slot)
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
		Sfx.haptic("select")
		drag_changed.emit(_drag_slot)
	if _drag_slot >= 0:
		_drag_pos = mm.position
		var lifted: Vector2 = _drag_pos - Vector2(0, LIFT)
		var hover: int = _slot_at(lifted)
		if hover < 0:
			hover = _slot_at(_drag_pos)
		if hover != _hover and hover >= 0:
			Sfx.haptic("tick")
		_hover = hover
		_over_sell = sell_rect.has_area() and sell_rect.has_point(get_global_transform() * _drag_pos)
		_changed()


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
		_drop_back(from, p - Vector2(0, LIFT))
		Sfx.play("bonk")
	_changed()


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
			Sfx.haptic("tick")
			_set_selected(s)
	elif s == selected:
		_set_selected(-1)
	else:
		var from: int = selected
		_set_selected(-1)
		_moved_from = from
		move_requested.emit(from, s)
		_moved_from = -1


func _set_selected(s: int) -> void:
	if selected == s:
		return
	selected = s
	selection_changed.emit(s)
	refresh_access()


func clear_selection() -> void:
	_set_selected(-1)


func is_dragging() -> bool:
	return _drag_slot >= 0


## Small flags of the raised banners at the left end of the bench label.
func _draw_raised(ci: CanvasItem) -> void:
	var first: Rect2 = slot_rect(run.field_size())
	var h: float = minf(_cell * 0.36, 70.0)
	for i: int in run.banners.size():
		var at: Vector2 = Vector2(first.position.x + 14.0 + i * h * 1.45, first.position.y - h - _cell * 0.1)
		ci.draw_line(at + Vector2(-3, -4), at + Vector2(-3, h + 6), Ui.GOLD.darkened(0.3), 6.0, true)
		BannerArt.draw(ci, Rect2(at, Vector2(h * 1.2, h)), run.banners[i])


# Events the view plays. Each drawer overrides the ones it animates. ---------------------

## Something about the field changed and needs a redraw.
func _changed() -> void:
	queue_redraw()


## A finger went down on one of your units.
func _on_press(_slot: int) -> void:
	pass


## A place gained or lost keyboard focus (-1 when focus left).
func _on_focus(_index: int, _enemy: bool) -> void:
	pass


## A dragged unit went back to its place.
func _drop_back(_slot: int, _from: Vector2) -> void:
	pass


## A unit was bought or moved into a place.
func land(_slot: int) -> void:
	_changed()


## Three units merged into the one now at slot. sources are the places they left.
func merge_into(_slot: int, _sources: Array[int]) -> void:
	_changed()


func start_battle(b: Battle) -> void:
	battle = b
	refresh_access()


func end_battle() -> void:
	battle = null
	refresh_access()


## Survivors cheer after a won battle.
func celebrate() -> void:
	pass


## A banner was raised or joins the battle: shows which of your units it helps.
func rally(_roles: PackedInt32Array, _colour: Color) -> void:
	pass


## A banner fell after a lost battle; standing is how many are left.
func banner_lost(_standing: int) -> void:
	pass


## Plays the hits and heals of one battle step.
## Seconds of battle in one real second, set by the view.
var pace: float = 1.5


func add_events(_events: Array[Dictionary]) -> void:
	pass


## True while an animation still plays out.
func is_busy() -> bool:
	return false
