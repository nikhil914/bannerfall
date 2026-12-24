class_name WarStage2D
extends WarStage
## The flat field: enemy rows on top, your rows below them, then the bench. Plays the battle
## with lunges, hit flashes and falls. Also the Simple board choice in Settings.

const MAX_NUMBERS: int = 24

var _return: Dictionary = {}
var _pops: Dictionary = {}
var _bursts: Array[Dictionary] = []
var _fx: Dictionary = {}
var _numbers: Array[Dictionary] = []
var _hop: float = 0.0
var _time: float = 0.0


func _drop_back(slot: int, from: Vector2) -> void:
	_return = {"slot": slot, "from": from, "t": 1.0}


## Merge pop and spark burst on a place.
func merge_into(slot: int, _sources: Array[int]) -> void:
	_pops[slot] = 1.0
	if not Ui.reduce_motion():
		_bursts.append({"c": slot_rect(slot).get_center(), "t": 1.0})
	queue_redraw()


func land(slot: int) -> void:
	_pops[slot] = 0.5
	queue_redraw()


func rally(roles: PackedInt32Array, _colour: Color) -> void:
	for i: int in run.slots.size():
		var p: Piece = run.slots[i]
		if p != null and roles.has(p.def.role):
			_pops[i] = 1.0
	queue_redraw()


func start_battle(b: Battle) -> void:
	_fx.clear()
	_numbers.clear()
	_hop = 0.0
	super.start_battle(b)


func end_battle() -> void:
	_fx.clear()
	_numbers.clear()
	super.end_battle()


## Survivors hop after a won battle.
func celebrate() -> void:
	if not Ui.reduce_motion():
		_hop = 1.0


func is_busy() -> bool:
	return _hop > 0.0 or not _return.is_empty() or not _pops.is_empty() or not _bursts.is_empty()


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
		elif editing and merge_slots.has(i):
			sb.border_color = Color(Ui.GOLD, 0.8)
			sb.set_border_width_all(6)
		elif editing and hint_front and i < w.cols and run.slots[i] == null:
			sb.border_color = Color(Ui.GOLD, 0.45 + 0.4 * sin(_time * 5.0))
			sb.set_border_width_all(6)
		draw_style_box(sb, rect)
	_draw_raised(self)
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
