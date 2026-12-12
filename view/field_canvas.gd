class_name FieldCanvas
extends Control
## Enemy field on top, your field below, then the bench. Tap a unit, then tap a slot to move it.

signal selection_changed(slot: int)

const FLASH_TIME: float = 0.18

var run: WarRun
var battle: Battle
var selected: int = -1
var _flashes: Array[Dictionary] = []
var _cell: float = 100.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _layout_cell() -> float:
	var w: WarDef = run.war
	var rows_total: float = w.rows * 2 + 1 + 1.6
	return minf(size.x / maxf(w.cols, w.bench), size.y / rows_total)


func slot_rect(side: int, index: int) -> Rect2:
	var w: WarDef = run.war
	_cell = _layout_cell()
	var left: float = (size.x - _cell * w.cols) * 0.5
	var col: int = index % w.cols
	var row: int = index / w.cols
	var y: float
	if side == 1:
		y = (w.rows - 1 - row) * _cell
	elif side == 0:
		y = (w.rows + 0.6 + row) * _cell
	else:
		left = (size.x - _cell * w.bench) * 0.5
		col = index
		y = (w.rows * 2 + 1.0) * _cell
	return Rect2(left + col * _cell, y, _cell, _cell)


func _slot_at(p: Vector2) -> int:
	var w: WarDef = run.war
	for i: int in run.field_size():
		if slot_rect(0, i).has_point(p):
			return i
	for i: int in w.bench:
		if slot_rect(2, i).has_point(p):
			return run.field_size() + i
	return -1


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or battle != null or run.phase != WarRun.Phase.SHOP:
		return
	var s: int = _slot_at(mb.position)
	if s < 0:
		selected = -1
	elif selected < 0:
		if run.slots[s] != null:
			selected = s
			Sfx.play("tap")
	elif s == selected:
		selected = -1
	else:
		run.move(selected, s)
		Sfx.play("tap")
		Sfx.buzz()
		selected = -1
	selection_changed.emit(selected)
	queue_redraw()


func add_events(events: Array[Dictionary]) -> void:
	for e: Dictionary in events:
		_flashes.append({"from": e["from"], "to": e["to"], "heal": e["heal"], "t": FLASH_TIME})


func _process(delta: float) -> void:
	if _flashes.is_empty():
		return
	for f: Dictionary in _flashes:
		f["t"] = float(f["t"]) - delta
	_flashes = _flashes.filter(func(f: Dictionary) -> bool: return float(f["t"]) > 0.0)
	queue_redraw()


func _fighter_center(f: Battle.Fighter) -> Vector2:
	return slot_rect(f.side, f.row * run.war.cols + f.col).get_center()


func _draw() -> void:
	var w: WarDef = run.war
	var font: Font = get_theme_default_font()
	for i: int in run.field_size():
		draw_style_box(Ui.box(Color("#3a2630"), 18), slot_rect(1, i).grow(-6))
		draw_style_box(Ui.box(Ui.PANEL_HI if i != selected else Ui.PANEL_HI.lightened(0.25), 18), slot_rect(0, i).grow(-6))
	for i: int in w.bench:
		var sel: bool = run.field_size() + i == selected
		draw_style_box(Ui.box(Ui.PANEL if not sel else Ui.PANEL_HI.lightened(0.25), 18), slot_rect(2, i).grow(-6))
	var mid: float = (slot_rect(1, 0).end.y + slot_rect(0, 0).position.y) * 0.5
	draw_string(font, Vector2(0, slot_rect(2, 0).position.y - 14), "Bench", HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.FONT_SMALL - 6, Ui.MUTED)
	if battle == null:
		var enemy: Array = run.enemy_for_round(run.round)
		for i: int in enemy.size():
			if enemy[i] != null:
				var p: Piece = enemy[i]
				UnitArt.draw(self, slot_rect(1, i).get_center(), _cell * 0.3, p.def, p.star, true)
		for i: int in run.slots.size():
			if run.slots[i] == null:
				continue
			var p: Piece = run.slots[i]
			var r: Rect2 = slot_rect(0, i) if run.is_field(i) else slot_rect(2, i - run.field_size())
			UnitArt.draw(self, r.get_center(), _cell * 0.3, p.def, p.star, false)
		draw_string(font, Vector2(0, mid + 12), "Next enemy above. Tap a unit, then a slot.", HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.FONT_SMALL - 8, Ui.MUTED)
		return
	for f: Battle.Fighter in battle.fighters:
		if not f.alive:
			continue
		var c: Vector2 = _fighter_center(f)
		UnitArt.draw(self, c, _cell * 0.3, f.def, f.star, f.side == 1)
		var bar: Rect2 = Rect2(c + Vector2(-_cell * 0.38, -_cell * 0.46), Vector2(_cell * 0.76, 12))
		draw_rect(bar, Color(0, 0, 0, 0.6))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * f.hp / f.max_hp, bar.size.y)), Ui.GOOD if f.side == 0 else Ui.BAD)
	for fl: Dictionary in _flashes:
		var a: Battle.Fighter = fl["from"]
		var b: Battle.Fighter = fl["to"]
		var k: float = float(fl["t"]) / FLASH_TIME
		var col: Color = Ui.GOOD if bool(fl["heal"]) else Color(1, 0.9, 0.6)
		draw_line(_fighter_center(a), _fighter_center(b), Color(col, k * 0.8), 6.0)
		draw_circle(_fighter_center(b), _cell * 0.35 * (1.0 - k * 0.5), Color(col, k * 0.4))
