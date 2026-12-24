class_name BannerArt
extends RefCounted
## Role banners drawn flat: cloth in the banner's colour, an optional weave pattern of its own
## and the emblems of the roles it helps, so no two banners differ by colour alone.

const PATTERN_KEY: String = "banner_patterns"
## Banner id -> weave.
const WEAVES: Dictionary = {
	"iron_wall": "bars", "eagle_eye": "slant", "quick_step": "chevron",
	"kind_hearts": "dots", "war_drums": "checks", "long_pikes": "pales",
}


static func patterns_on() -> bool:
	return bool(Save.get_value(PATTERN_KEY, true))


## Swallow-tailed flag filling rect.
static func draw(ci: CanvasItem, rect: Rect2, banner: BannerDef, with_emblems: bool = true) -> void:
	var a: Vector2 = rect.position
	var e: Vector2 = rect.end
	var flag: PackedVector2Array = PackedVector2Array([a, Vector2(e.x, a.y), e, Vector2(rect.get_center().x, a.y + rect.size.y * 0.76), Vector2(a.x, e.y)])
	ci.draw_colored_polygon(flag, banner.colour)
	if patterns_on():
		var tone: Color = banner.colour.darkened(0.16)
		for s: PackedVector2Array in _weave(str(WEAVES.get(banner.id, "")), rect):
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(s, flag):
				ci.draw_colored_polygon(piece, tone)
	ci.draw_polyline(flag + PackedVector2Array([flag[0]]), banner.colour.darkened(0.35), maxf(2.0, rect.size.y * 0.035), true)
	if not with_emblems:
		return
	var roles: PackedInt32Array = banner.roles
	var n: int = mini(roles.size(), 3)
	var er: float = minf(rect.size.y * 0.2, rect.size.x / (n * 2.5 + 0.4))
	var ink: Color = UnitArt.ink_on(banner.colour)
	for i: int in n:
		var c: Vector2 = Vector2(rect.get_center().x + (i - (n - 1) * 0.5) * er * 2.5, a.y + rect.size.y * 0.38)
		UnitArt.emblem(ci, roles[i] as UnitDef.Role, c, er, ink)


static func _weave(kind: String, r: Rect2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var w: float = r.size.x
	var h: float = r.size.y
	var o: Vector2 = r.position
	match kind:
		"bars":
			for k: int in 3:
				out.append(_quad(o + Vector2(0, h * (0.08 + 0.34 * k)), Vector2(w, 0), Vector2(0, h * 0.15)))
		"pales":
			for k: int in 4:
				out.append(_quad(o + Vector2(w * (0.06 + 0.25 * k), 0), Vector2(w * 0.12, 0), Vector2(0, h)))
		"slant":
			for k: int in range(-3, 5):
				out.append(_quad(o + Vector2(w * 0.28 * k, 0), Vector2(w * 0.12, 0), Vector2(h * 0.6, h)))
		"chevron":
			for k: int in range(-1, 4):
				var y: float = o.y + h * 0.32 * k
				out.append(PackedVector2Array([Vector2(o.x, y), Vector2(o.x + w * 0.5, y + h * 0.24), Vector2(o.x + w, y), Vector2(o.x + w, y + h * 0.13), Vector2(o.x + w * 0.5, y + h * 0.37), Vector2(o.x, y + h * 0.13)]))
		"dots":
			for k: int in 11:
				var c: Vector2 = o + Vector2(w * (0.1 + 0.2 * (k % 5) + (0.1 if k / 5 == 1 else 0.0)), h * (0.13 + 0.31 * (k / 5)))
				var dot: PackedVector2Array = PackedVector2Array()
				for s: int in 12:
					dot.append(c + Vector2.from_angle(TAU * s / 12.0) * h * 0.065)
				out.append(dot)
		"checks":
			for y: int in 4:
				for x: int in 6:
					if (x + y) % 2 == 0:
						out.append(_quad(o + Vector2(w * x / 6.0, h * y / 4.0), Vector2(w / 6.0, 0), Vector2(0, h / 4.0)))
	return out


static func _quad(o: Vector2, u: Vector2, v: Vector2) -> PackedVector2Array:
	return PackedVector2Array([o, o + u, o + u + v, o + v])
