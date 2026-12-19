class_name Codex
extends RefCounted
## Per unit: the highest star reached and the best war (most battles won) it fought in.


## stars_seen: unit id -> highest star owned during the war.
static func after_war(codex: Variant, stars_seen: Dictionary, wins: int) -> Dictionary:
	var out: Dictionary = (codex as Dictionary).duplicate(true) if codex is Dictionary else {}
	for id: Variant in stars_seen:
		var e: Dictionary = out.get(str(id), {"star": 0, "best_war": 0})
		e["star"] = maxi(int(e.get("star", 0)), int(stars_seen[id]))
		e["best_war"] = maxi(int(e.get("best_war", 0)), wins)
		out[str(id)] = e
	return out
