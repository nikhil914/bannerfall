class_name LookSwatch
extends Control
## Small picture of one look for the Looks sheet: a patch of grass, a base, a banner or a
## painted figure. Locked looks draw as a dark silhouette.

var kind: String = "field"
var look: String = "spring"
var locked: bool = false


func _init(look_kind: String = "field", look_id: String = "spring", is_locked: bool = false) -> void:
	kind = look_kind
	look = look_id
	locked = is_locked
	custom_minimum_size = Vector2(120, 120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.4
	var shade: Color = Ui.OUTLINE
	var st: Dictionary = Looks.style({kind: look})
	match kind:
		"field":
			var f: Dictionary = Looks.FIELDS[look]
			draw_style_box(Ui.box(shade if locked else f["side"], 18), Rect2(c - Vector2(r, r * 0.8), Vector2(r * 2, r * 1.8)))
			draw_style_box(Ui.box(shade.lightened(0.1) if locked else f["grass"], 14), Rect2(c - Vector2(r * 0.85, r * 0.7), Vector2(r * 1.7, r * 1.2)))
			if not locked:
				for k: int in 5:
					draw_circle(c + Vector2(cos(k * 1.9) * r * 0.6, sin(k * 2.7) * r * 0.4 - r * 0.1), r * 0.08, f["speck"])
		"base":
			draw_circle(c + Vector2(0, r * 0.1), r * 0.85, UnitFigure.INK)
			draw_circle(c, r * 0.72, shade if locked else Ui.ALLY)
			if not locked and str(st["base_pattern"]) == "ring":
				draw_arc(c, r * 0.48, 0, TAU, 32, UnitFigure.INK.lerp(Ui.ALLY, 0.35), r * 0.1, true)
			elif not locked and str(st["base_pattern"]) == "gold":
				draw_arc(c, r * 0.6, 0, TAU, 32, UnitFigure.STUD, r * 0.12, true)
		"banner":
			draw_line(c + Vector2(-r * 0.6, -r), c + Vector2(-r * 0.6, r), UnitFigure.WOOD, r * 0.1)
			var flag: PackedVector2Array = PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.9), c + Vector2(r * 0.8, -r * 0.9), c + Vector2(r * 0.6, -r * 0.35), c + Vector2(r * 0.8, r * 0.2), c + Vector2(-r * 0.55, r * 0.2)])
			draw_colored_polygon(flag, shade if locked else Ui.ALLY)
			if not locked and look == "chevron":
				draw_polyline(PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.2), c + Vector2(0, -r * 0.5), c + Vector2(r * 0.6, -r * 0.2)]), UnitFigure.STUD, r * 0.14)
			elif not locked and look == "tower":
				draw_rect(Rect2(c + Vector2(-r * 0.15, -r * 0.65), Vector2(r * 0.5, r * 0.7)), Color("#f2f2f6"))
		"paint":
			var cols: Array[Color] = [Color("#7fa7d9"), Color("#8bc34a"), Color("#e0a050")]
			for k: int in 3:
				var col: Color = shade if locked else Looks.paint(cols[k], Looks.PAINTS[look])
				draw_circle(c + Vector2((k - 1) * r * 0.62, sin(k * 2.0) * r * 0.2), r * 0.34, col)
	if locked:
		var lc: Vector2 = c + Vector2(r * 0.55, r * 0.55)
		draw_circle(lc, r * 0.3, Ui.BG)
		draw_rect(Rect2(lc + Vector2(-r * 0.15, -r * 0.02), Vector2(r * 0.3, r * 0.22)), Ui.MUTED)
		draw_arc(lc + Vector2(0, -r * 0.03), r * 0.1, PI, TAU, 12, Ui.MUTED, r * 0.05)
