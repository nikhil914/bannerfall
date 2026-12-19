class_name Collection
extends RefCounted
## Looks earned by play: each one has a stated condition, nothing is random or bought.
## Defaults are owned from the start.

## id: [kind, look, stat, need]
const ITEMS: Dictionary = {
	"field_autumn": ["field", "autumn", "rounds_won", 15],
	"field_snow": ["field", "snow", "wars", 8],
	"base_ring": ["base", "ring", "goal_days", 2],
	"base_gold": ["base", "gold", "wars_won", 1],
	"banner_chevron": ["banner", "chevron", "dailies", 3],
	"banner_tower": ["banner", "tower", "rounds_won", 40],
	"paint_bright": ["paint", "bright", "goal_days", 5],
	"paint_bronze": ["paint", "bronze", "star3", 1],
}


static func have(stats: Dictionary, id: String) -> int:
	return int(stats.get(str((ITEMS[id] as Array)[2]), 0))


static func need(id: String) -> int:
	return int((ITEMS[id] as Array)[3])


static func is_unlocked(stats: Dictionary, id: String) -> bool:
	return have(stats, id) >= need(id)


static func unlocked(stats: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if is_unlocked(stats, id):
			out.append(id)
	return out


## True when look id of kind can be equipped: a default, or an unlocked item.
static func owns(stats: Dictionary, kind: String, look: String) -> bool:
	if str(Looks.DEFAULTS.get(kind, "")) == look:
		return true
	for id: String in ITEMS:
		var it: Array = ITEMS[id]
		if str(it[0]) == kind and str(it[1]) == look:
			return is_unlocked(stats, id)
	return false


## The locked item closest to unlocking: {"id", "have", "need"}, or {} when all are owned.
static func next_goal(stats: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_k: float = -1.0
	for id: String in ITEMS:
		if is_unlocked(stats, id):
			continue
		var k: float = float(have(stats, id)) / float(need(id))
		if k > best_k:
			best_k = k
			best = {"id": id, "have": have(stats, id), "need": need(id)}
	return best


## Equipped looks after a request, falling back to defaults for anything not owned.
static func equipped(stats: Dictionary, wanted: Dictionary) -> Dictionary:
	var out: Dictionary = Looks.DEFAULTS.duplicate()
	for kind: String in Looks.KINDS:
		var look: String = str(wanted.get(kind, out[kind]))
		if owns(stats, kind, look):
			out[kind] = look
	return out
