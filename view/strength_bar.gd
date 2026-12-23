class_name StrengthBar
extends Control
## Health left on both sides while a battle plays: yours from the left, theirs from the right.

var battle: Battle
var _start: Array[float] = [1.0, 1.0]
var _shown: Array[float] = [1.0, 1.0]


func setup(b: Battle) -> void:
	battle = b
	for side: int in 2:
		_start[side] = maxf(1.0, total(side))
	accessibility_name = Strings.FIGHTING
	custom_minimum_size = Vector2(0, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func total(side: int) -> float:
	var hp: float = 0.0
	for f: Battle.Fighter in battle.fighters:
		if f.side == side and f.alive:
			hp += f.hp
	return hp


func _process(delta: float) -> void:
	if battle == null:
		return
	for side: int in 2:
		_shown[side] = move_toward(_shown[side], total(side) / _start[side], delta * 1.5)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var fs: int = Ui.fs(Ui.FONT_SMALL)
	var gap: float = 110.0
	var w: float = (size.x - gap) * 0.5
	var y: float = size.y * 0.5 + 6.0
	var h: float = 48.0
	for side: int in 2:
		var x: float = 0.0 if side == 0 else w + gap
		var col: Color = Ui.ALLY if side == 0 else Ui.ENEMY
		var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		draw_string(font, Vector2(x + 8.0, y - 18.0), Strings.SIDE_YOURS if side == 0 else Strings.SIDE_ENEMY, align, w - 16.0, fs, Ui.TEXT)
		draw_style_box(Ui.box(Ui.BG, 24), Rect2(x, y, w, h))
		var fw: float = (w - 12.0) * clampf(_shown[side], 0.0, 1.0)
		if fw > 4.0:
			var fx: float = x + 6.0 if side == 0 else x + w - 6.0 - fw
			draw_style_box(Ui.box(col, int(minf(18.0, fw * 0.5))), Rect2(fx, y + 6.0, fw, h - 12.0))
	IconGlyph.draw_icon(self, "swords", Vector2(size.x * 0.5, y + h * 0.5), 38.0, Ui.GOLD)
