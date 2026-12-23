class_name Looks
extends RefCounted
## Cosmetic styles of the 3D field. Four kinds (field season, base, banner, paint), each with
## a free default and unlockable looks. Rules and readability are the same in every style:
## every base keeps its team colour inside a dark ink rim, which stands out on any grass.

const KINDS: Array[String] = ["field", "base", "banner", "paint"]
const DEFAULTS: Dictionary = {"field": "spring", "base": "plain", "banner": "plain", "paint": "clay"}

const FIELDS: Dictionary = {
	"spring": {"grass": Color("#86b84a"), "grass_enemy": Color("#c9ae66"), "side": Color("#8a6238"), "dirt": Color("#a97b4a"), "table": Color("#3f5678"), "speck": Color("#b9de74"), "sky": Color("#161925")},
	"autumn": {"grass": Color("#d09a48"), "grass_enemy": Color("#c98a5c"), "side": Color("#7a4d30"), "dirt": Color("#945f38"), "table": Color("#4d4663"), "speck": Color("#ef8a35"), "sky": Color("#161925")},
	"snow": {"grass": Color("#c6d6e8"), "grass_enemy": Color("#cfc3d8"), "side": Color("#a9bdd6"), "dirt": Color("#93a3bd"), "table": Color("#3a527c"), "speck": Color("#ffffff"), "sky": Color("#161925")},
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
			# Pale units take more bronze, or they end up skin-coloured.
			return c.lerp(BRONZE, 0.7 if c.s < 0.2 else 0.35)
	return c
