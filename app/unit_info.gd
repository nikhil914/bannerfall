class_name UnitInfo
extends RefCounted
## Text about units and slots for cards, the inspect panel and screen readers.

const ROLE_LINES: Array[String] = [Strings.ROLE_TANK, Strings.ROLE_RANGED, Strings.ROLE_SPLASH, Strings.ROLE_HEALER, Strings.ROLE_ASSASSIN, Strings.ROLE_PIERCE]


static func role_name(role: UnitDef.Role) -> String:
	return Strings.ROLE_NAMES[int(role)]


static func role_line(role: UnitDef.Role) -> String:
	return ROLE_LINES[int(role)]


## Stats of a unit at a star, before banners.
static func stats(war: WarDef, def: UnitDef, star: int) -> Dictionary:
	var scale: float = pow(war.star_mult, star - 1)
	return {
		"hp": int(round(def.hp * scale)),
		"attack": int(round(def.attack * scale)),
		"reach": def.reach,
		"rate": 1.0 / def.cooldown,
	}


static func stats_line(war: WarDef, def: UnitDef, star: int) -> String:
	var s: Dictionary = stats(war, def, star)
	return Strings.INSPECT_STATS % [s["hp"], s["attack"], s["reach"], s["rate"]]


static func star_word(star: int) -> String:
	return Strings.STAR if star == 1 else Strings.STARS


## Spoken name of a slot. side 0 is yours, 1 the enemy's; index counts field slots then bench.
static func slot_name(war: WarDef, side: int, index: int, piece: Piece) -> String:
	var field: int = war.cols * war.rows
	var place: String
	if side == 0 and index >= field:
		place = Strings.SLOT_BENCH % (index - field + 1)
	else:
		var row: String = Strings.FRONT if index / war.cols == 0 else Strings.BACK_ROW
		place = Strings.SLOT_FIELD % [Strings.ZONE_ENEMY if side == 1 else Strings.ZONE_YOURS, row.to_lower(), index % war.cols + 1]
	if piece == null:
		return "%s: %s" % [place, Strings.SLOT_EMPTY]
	return "%s: %s" % [place, Strings.SLOT_UNIT % [piece.def.title, piece.star, star_word(piece.star), role_name(piece.def.role)]]
