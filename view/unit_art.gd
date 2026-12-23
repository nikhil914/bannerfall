class_name UnitArt
extends RefCounted
## Heraldic unit tokens. Your units sit on a round-bottomed shield, enemies on a
## swallow-tailed pennant, so the two sides differ by shape as well as rim colour.
## Each role has its own ink emblem.

const INK: Color = Color("#1b1d27")


## r is the token half-width. alpha fades the whole token. flash mixes it towards white.
static func draw(ci: CanvasItem, c: Vector2, r: float, def: UnitDef, star: int, enemy: bool, alpha: float = 1.0, flash: float = 0.0) -> void:
	var rim: Color = Color(Ui.ENEMY if enemy else Ui.ALLY, alpha)
	var fill: Color = def.colour.lerp(Color.WHITE, flash * 0.7)
	fill.a = alpha
	var ink: Color = Color(INK, alpha)
	ci.draw_colored_polygon(plate(c + Vector2(0, r * 0.1), r * 1.06, enemy), Color(0, 0, 0, 0.35 * alpha))
	ci.draw_colored_polygon(plate(c, r * 1.06, enemy), rim)
	ci.draw_colored_polygon(plate(c, r * 0.9, enemy), ink)
	ci.draw_colored_polygon(plate(c, r * 0.82, enemy), fill)
	emblem(ci, def.role, c + Vector2(0, -r * 0.1), r * 0.54, Color(ink_on(def.colour), alpha))
	stars(ci, c + Vector2(0, r * 1.25), r * 0.22, star, alpha)


## Small round role sign for a corner of a unit picture.
static func badge(ci: CanvasItem, c: Vector2, r: float, def: UnitDef, alpha: float = 1.0) -> void:
	ci.draw_circle(c, r + 3.0, Color(INK, alpha), true, -1.0, true)
	ci.draw_circle(c, r, Color(def.colour, alpha), true, -1.0, true)
	emblem(ci, def.role, c, r * 0.62, Color(ink_on(def.colour), alpha))


## Dark or light ink, whichever stands out more on the colour.
static func ink_on(c: Color) -> Color:
	return INK if Ui.contrast(INK, c) >= Ui.contrast(Color.WHITE, c) else Color.WHITE


static func plate(c: Vector2, r: float, enemy: bool) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if enemy:
		pts.append(c + Vector2(-r, -r))
		pts.append(c + Vector2(r, -r))
		pts.append(c + Vector2(r, r))
		pts.append(c + Vector2(0, r * 0.5))
		pts.append(c + Vector2(-r, r))
		return pts
	pts.append(c + Vector2(-r, -r))
	pts.append(c + Vector2(r, -r))
	pts.append(c + Vector2(r, r * 0.05))
	for i: int in range(1, 10):
		var a: float = PI * i / 10.0
		pts.append(c + Vector2(cos(a) * r, r * 0.05 + sin(a) * r * 0.95))
	pts.append(c + Vector2(-r, r * 0.05))
	return pts


static func emblem(ci: CanvasItem, role: UnitDef.Role, c: Vector2, r: float, ink: Color) -> void:
	var w: float = maxf(3.0, r * 0.2)
	match role:
		UnitDef.Role.TANK:
			var s: PackedVector2Array = PackedVector2Array([c + Vector2(-r * 0.75, -r * 0.85), c + Vector2(r * 0.75, -r * 0.85), c + Vector2(r * 0.75, r * 0.3), c + Vector2(0, r * 0.95), c + Vector2(-r * 0.75, r * 0.3)])
			ci.draw_colored_polygon(s, ink)
			ci.draw_circle(c + Vector2(0, -r * 0.05), r * 0.26, Color(INK if ink.get_luminance() > 0.5 else Color.WHITE, ink.a * 0.85))
		UnitDef.Role.RANGED:
			var bow_c: Vector2 = c + Vector2(-r * 0.35, 0)
			ci.draw_arc(bow_c, r * 0.9, -PI * 0.42, PI * 0.42, 16, ink, w, true)
			var top: Vector2 = bow_c + Vector2.from_angle(-PI * 0.42) * r * 0.9
			var bottom: Vector2 = bow_c + Vector2.from_angle(PI * 0.42) * r * 0.9
			ci.draw_line(top, bottom, ink, w * 0.45, true)
			ci.draw_line(c + Vector2(-r * 0.2, 0), c + Vector2(r * 0.85, 0), ink, w * 0.7, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 1.05, 0), c + Vector2(r * 0.7, -r * 0.24), c + Vector2(r * 0.7, r * 0.24)]), ink)
		UnitDef.Role.PIERCE:
			for s: float in [-1.0, 1.0]:
				var a: Vector2 = c + Vector2(-r * 0.8 * s, r * 0.9)
				var b: Vector2 = c + Vector2(r * 0.65 * s, -r * 0.7)
				ci.draw_line(a, b, ink, w * 0.7, true)
				var d: Vector2 = (b - a).normalized()
				var n: Vector2 = d.orthogonal()
				ci.draw_colored_polygon(PackedVector2Array([b + d * r * 0.42, b + n * r * 0.17, b - d * r * 0.05, b - n * r * 0.17]), ink)
		UnitDef.Role.HEALER:
			ci.draw_rect(Rect2(c + Vector2(-r * 0.22, -r * 0.8), Vector2(r * 0.44, r * 1.6)), ink)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.22), Vector2(r * 1.6, r * 0.44)), ink)
		UnitDef.Role.SPLASH:
			var f: PackedVector2Array = PackedVector2Array([
				c + Vector2(0, r * 0.9), c + Vector2(-r * 0.7, r * 0.3), c + Vector2(-r * 0.55, -r * 0.35),
				c + Vector2(-r * 0.3, 0), c + Vector2(-r * 0.15, -r * 0.95), c + Vector2(r * 0.15, -r * 0.2),
				c + Vector2(r * 0.45, -r * 0.6), c + Vector2(r * 0.72, r * 0.3),
			])
			ci.draw_colored_polygon(f, ink)
		UnitDef.Role.ASSASSIN:
			var moon: PackedVector2Array = PackedVector2Array()
			for i: int in 13:
				var a: float = PI * 0.35 + PI * 1.3 * i / 12.0
				moon.append(c + Vector2(-r * 0.15, 0) + Vector2.from_angle(a) * r * 0.8)
			for i: int in 13:
				var a: float = PI * 1.65 - PI * 1.3 * i / 12.0
				moon.append(c + Vector2(r * 0.12, 0) + Vector2.from_angle(a) * r * 0.62)
			ci.draw_colored_polygon(moon, ink)
			ci.draw_line(c + Vector2(r * 0.25, r * 0.75), c + Vector2(r * 0.95, -r * 0.6), ink, w * 0.55, true)
			ci.draw_line(c + Vector2(r * 0.2, r * 0.35), c + Vector2(r * 0.6, r * 0.55), ink, w * 0.55, true)


static func stars(ci: CanvasItem, c: Vector2, r: float, n: int, alpha: float = 1.0) -> void:
	for i: int in n:
		var p: Vector2 = c + Vector2((i - (n - 1) * 0.5) * r * 2.3, 0)
		ci.draw_colored_polygon(StarRow.star_points(p, r * 1.25), Color(INK, alpha))
		ci.draw_colored_polygon(StarRow.star_points(p, r), Color(Ui.GOLD, alpha))
