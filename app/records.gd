class_name Records
extends RefCounted
## Campaign records kept in the save: plays, wins, best battles and stars, and daily results.


static func empty() -> Dictionary:
	return {"played": 0, "won": 0, "best_wins": 0, "best_stars": 0}


## Returns the records after one finished war. A daily result is kept only once per date.
static func after_war(records: Dictionary, daily: Dictionary, wins: int, stars: int, won: bool, date: String) -> Dictionary:
	var r: Dictionary = empty()
	r.merge(records, true)
	r["played"] = int(r["played"]) + 1
	if won:
		r["won"] = int(r["won"]) + 1
	var new_best: bool = wins > int(r["best_wins"])
	r["best_wins"] = maxi(int(r["best_wins"]), wins)
	r["best_stars"] = maxi(int(r["best_stars"]), stars)
	var d: Dictionary = daily.duplicate()
	if date != "" and not d.has(date):
		d[date] = {"wins": wins, "stars": stars, "won": won}
	return {"records": r, "daily": d, "new_best": new_best}


## Reads records from save data, taking the old best_wins key into account.
static func from_save(data: Dictionary) -> Dictionary:
	var r: Dictionary = empty()
	var saved: Variant = data.get("records", {})
	if saved is Dictionary:
		r.merge(saved, true)
	r["best_wins"] = maxi(int(r["best_wins"]), int(data.get("best_wins", 0)))
	return r
