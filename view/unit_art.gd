class_name UnitArt
extends RefCounted
## Flat role shapes: tank square, ranged triangle, splash diamond, healer cross, assassin dart, pierce tall bar.


static func draw(ci: CanvasItem, c: Vector2, r: float, def: UnitDef, star: int, enemy: bool) -> void:
	var fill: Color = def.colour
	var edge: Color = Color("#e05555") if enemy else Color("#1b1d27")
	var pts: PackedVector2Array = shape(def.role, c, r)
	var outer: PackedVector2Array = shape(def.role, c, r * 1.14)
	ci.draw_colored_polygon(outer, edge)
	ci.draw_colored_polygon(pts, fill)
	if def.role == UnitDef.Role.HEALER:
		ci.draw_rect(Rect2(c - Vector2(r * 0.14, r * 0.5), Vector2(r * 0.28, r)), Color("#e05555"))
		ci.draw_rect(Rect2(c - Vector2(r * 0.5, r * 0.14), Vector2(r, r * 0.28)), Color("#e05555"))
	for i: int in star:
		ci.draw_circle(c + Vector2((i - (star - 1) * 0.5) * r * 0.45, r * 1.05), r * 0.14, Ui.GOLD)


static func shape(role: UnitDef.Role, c: Vector2, r: float) -> PackedVector2Array:
	match role:
		UnitDef.Role.TANK:
			return PackedVector2Array([c + Vector2(-r, -r) * 0.8, c + Vector2(r, -r) * 0.8, c + Vector2(r, r) * 0.8, c + Vector2(-r, r) * 0.8])
		UnitDef.Role.RANGED:
			return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.9, r * 0.7), c + Vector2(-r * 0.9, r * 0.7)])
		UnitDef.Role.SPLASH:
			return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		UnitDef.Role.ASSASSIN:
			return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, r * 0.8), c + Vector2(0, r * 0.35), c + Vector2(-r * 0.7, r * 0.8)])
		UnitDef.Role.PIERCE:
			return PackedVector2Array([c + Vector2(-r * 0.4, -r), c + Vector2(r * 0.4, -r), c + Vector2(r * 0.4, r), c + Vector2(-r * 0.4, r)])
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		pts.append(c + Vector2.from_angle(TAU * i / 16.0) * r * 0.85)
	return pts
