class_name Crest
extends Control
## Home screen crest: a war banner on a pole with crossed swords.

var accent: Color = Ui.ENEMY


func _init() -> void:
	custom_minimum_size = Vector2(320, 340)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var h: float = minf(size.y, size.x * 1.06) * 0.46
	IconGlyph.draw_icon(self, "swords", c + Vector2(0, h * 0.35), h * 0.85, Ui.MUTED)
	draw_line(c + Vector2(-h * 0.45, -h), c + Vector2(-h * 0.45, h), Ui.GOLD.darkened(0.3), h * 0.07, true)
	draw_circle(c + Vector2(-h * 0.45, -h), h * 0.07, Ui.GOLD)
	var flag: PackedVector2Array = PackedVector2Array([
		c + Vector2(-h * 0.4, -h * 0.9), c + Vector2(h * 0.55, -h * 0.9), c + Vector2(h * 0.55, h * 0.25),
		c + Vector2(h * 0.07, -h * 0.05), c + Vector2(-h * 0.4, h * 0.25),
	])
	draw_colored_polygon(flag, accent)
	draw_polyline(flag + PackedVector2Array([flag[0]]), accent.darkened(0.35), h * 0.035, true)
	UnitArt.emblem(self, UnitDef.Role.TANK, c + Vector2(h * 0.07, -h * 0.42), h * 0.26, UnitArt.INK)
