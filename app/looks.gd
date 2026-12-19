class_name Looks
extends RefCounted
## Cosmetic styles of the 3D field. Four kinds (field season, base, banner, paint), each with
## a free default and unlockable looks. Rules and readability are the same in every style:
## every base keeps its team colour inside a dark ink rim, which stands out on any grass.

const KINDS: Array[String] = ["field", "base", "banner", "paint"]
const DEFAULTS: Dictionary = {"field": "spring", "base": "plain", "banner": "plain", "paint": "clay"}

const FIELDS: Dictionary = {
	"spring": {"grass": Color("#4f8044"), "grass_enemy": Color("#6f7a44"), "side": Color("#6b5237"), "dirt": Color("#8a6640"), "table": Color("#2c2633"), "speck": Color("#9fd27f"), "sky": Color("#161925")},
	"autumn": {"grass": Color("#8a6a36"), "grass_enemy": Color("#946038"), "side": Color("#5e3f2a"), "dirt": Color("#7a4f2c"), "table": Color("#2d2329"), "speck": Color("#e8913a"), "sky": Color("#1b1820")},
	"snow": {"grass": Color("#c9d6e6"), "grass_enemy": Color("#d6d2e0"), "side": Color("#eef3f9"), "dirt": Color("#8e9bb2"), "table": Color("#222838"), "speck": Color("#ffffff"), "sky": Color("#151a26")},
}
const BASES: Dictionary = {"plain": "", "ring": "ring", "gold": "gold"}
const BANNERS: Dictionary = {"plain": "plain", "chevron": "chevron", "tower": "tower"}
const PAINTS: Dictionary = {"clay": 0, "bright": 1, "bronze": 2}
const BRONZE: Color = Color("#b07a45")


## Style dictionary for meshes from the equipped looks (missing kinds use the defaults).
static func style(equipped: Dictionary) -> Dictionary:
	var e: Dictionary = DEFAULTS.duplicate()
	for k: String in KINDS:
		var v: String = str(equipped.get(k, e[k]))
		if _valid(k, v):
			e[k] = v
	var f: Dictionary = FIELDS[e["field"]]
	var out: Dictionary = f.duplicate()
	out["ally"] = Ui.ALLY
	out["enemy"] = Ui.ENEMY
	out["rim"] = UnitFigure.INK
	out["base_pattern"] = BASES[e["base"]]
	out["banner"] = BANNERS[e["banner"]]
	out["paint"] = PAINTS[e["paint"]]
	out["key"] = "%s-%s-%s" % [e["base"], e["paint"], e["banner"]]
	out["equipped"] = e
	return out


static func _valid(kind: String, id: String) -> bool:
	match kind:
		"field":
			return FIELDS.has(id)
		"base":
			return BASES.has(id)
		"banner":
			return BANNERS.has(id)
		"paint":
			return PAINTS.has(id)
	return false


## Figure colour after a paint style: 0 clay (as designed), 1 bright, 2 bronze.
static func paint(c: Color, mode: Variant) -> Color:
	match int(mode):
		1:
			return Color.from_hsv(c.h, minf(1.0, c.s * 1.25 + 0.05), minf(1.0, c.v * 1.08))
		2:
			return c.lerp(BRONZE, 0.35)
	return c
