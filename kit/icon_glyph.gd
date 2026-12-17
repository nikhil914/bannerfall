class_name IconGlyph
extends Control
## Icons drawn in code, so no font or image is needed for them.

var icon: String = "":
	set(v):
		icon = v
		queue_redraw()
var color: Color = Ui.TEXT:
	set(v):
		color = v
		queue_redraw()
## Share of the smaller side the icon fills.
var fill: float = 0.42


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_icon(self, icon, size * 0.5, minf(size.x, size.y) * fill, color)


static func draw_icon(ci: CanvasItem, name: String, c: Vector2, r: float, col: Color) -> void:
	var w: float = maxf(4.0, r * 0.18)
	match name:
		"back":
			ci.draw_polyline(PackedVector2Array([c + Vector2(r * 0.35, -r * 0.7), c + Vector2(-r * 0.4, 0), c + Vector2(r * 0.35, r * 0.7)]), col, w * 1.2, true)
		"settings":
			for i: int in 8:
				var a: float = TAU * i / 8.0
				ci.draw_line(c + Vector2.from_angle(a) * r * 0.55, c + Vector2.from_angle(a) * r * 0.95, col, w * 1.4, true)
			ci.draw_arc(c, r * 0.58, 0, TAU, 32, col, w * 1.2, true)
			ci.draw_circle(c, r * 0.2, col)
		"help":
			ci.draw_arc(c, r * 0.9, 0, TAU, 40, col, w, true)
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.3, PI * 1.05, PI * 2.4, 16, col, w, true)
			ci.draw_line(c + Vector2(r * 0.1, r * 0.02), c + Vector2(0, r * 0.28), col, w, true)
			ci.draw_circle(c + Vector2(0, r * 0.52), w * 0.65, col)
		"coin":
			ci.draw_circle(c, r, Ui.GOLD.darkened(0.35))
			ci.draw_circle(c + Vector2(0, -r * 0.08), r * 0.9, Ui.GOLD)
			ci.draw_arc(c + Vector2(0, -r * 0.08), r * 0.58, 0, TAU, 24, Ui.GOLD.darkened(0.3), maxf(2.0, r * 0.12), true)
		"banner", "banner_torn":
			ci.draw_line(c + Vector2(-r * 0.6, -r), c + Vector2(-r * 0.6, r), col.darkened(0.2), w, true)
			var flag: PackedVector2Array
			if name == "banner":
				flag = PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.9), c + Vector2(r * 0.75, -r * 0.9), c + Vector2(r * 0.75, r * 0.45), c + Vector2(r * 0.1, r * 0.15), c + Vector2(-r * 0.55, r * 0.45)])
			else:
				flag = PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.9), c + Vector2(r * 0.3, -r * 0.9), c + Vector2(r * 0.05, -r * 0.45), c + Vector2(r * 0.25, -r * 0.1), c + Vector2(-r * 0.55, -r * 0.2)])
			ci.draw_colored_polygon(flag, col)
		"swords":
			for s: float in [-1.0, 1.0]:
				var a: Vector2 = c + Vector2(-r * 0.8 * s, r * 0.8)
				var b: Vector2 = c + Vector2(r * 0.75 * s, -r * 0.75)
				ci.draw_line(a, b, col, w, true)
				var n: Vector2 = (b - a).normalized().orthogonal()
				var g: Vector2 = a.lerp(b, 0.22)
				ci.draw_line(g - n * r * 0.25, g + n * r * 0.25, col, w, true)
		"reroll":
			ci.draw_arc(c, r * 0.7, -PI * 0.15, PI * 0.85, 20, col, w, true)
			ci.draw_arc(c, r * 0.7, PI * 0.85, PI * 1.85, 20, col, w, true)
			for a: float in [-PI * 0.15, PI * 0.85]:
				var tip: Vector2 = c + Vector2.from_angle(a) * r * 0.7
				var t: Vector2 = Vector2.from_angle(a + PI * 0.5)
				ci.draw_colored_polygon(PackedVector2Array([tip + t * r * 0.3, tip + t.orthogonal() * r * 0.28, tip - t.orthogonal() * r * 0.28]), col)
		"speed":
			for dx: float in [-0.45, 0.25]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * (dx - 0.3), -r * 0.65), c + Vector2(r * (dx + 0.45), 0), c + Vector2(r * (dx - 0.3), r * 0.65)]), col)
		"skip":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.65), c + Vector2(r * 0.25, 0), c + Vector2(-r * 0.7, r * 0.65)]), col)
			ci.draw_rect(Rect2(c + Vector2(r * 0.35, -r * 0.65), Vector2(r * 0.25, r * 1.3)), col)
		"copy":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.45), Vector2(r * 1.05, r * 1.2)), col, false, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.3, -r * 0.85), Vector2(r * 1.05, r * 1.2)), col, false, w)
		"close":
			ci.draw_line(c + Vector2(-r, -r) * 0.6, c + Vector2(r, r) * 0.6, col, w * 1.2, true)
			ci.draw_line(c + Vector2(r, -r) * 0.6, c + Vector2(-r, r) * 0.6, col, w * 1.2, true)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.6, 0), c + Vector2(-r * 0.15, r * 0.45), c + Vector2(r * 0.7, -r * 0.5)]), col, w * 1.2, true)
