class_name RunRecord
extends RefCounted
## Wraps a WarRun and logs every action that changed it. The seed plus the log rebuild
## the run exactly, because the shop and the battles are deterministic.

var run: WarRun
var seed: int = 0
## Date string of a daily war, or "" for a normal campaign.
var daily: String = ""
## Date of a past daily played again for practice, or "". Practice never changes daily results.
var practice: String = ""
var actions: Array = []
## Unit id -> highest star owned during this war.
var stars_seen: Dictionary = {}


func _init(war: WarDef, run_seed: int, daily_date: String = "") -> void:
	seed = run_seed
	daily = daily_date
	run = WarRun.new(war, run_seed)


## Buys shop card i. Returns the slot the unit ended in, or -1.
func buy(i: int) -> int:
	var slot: int = run.buy(i)
	if slot >= 0:
		actions.append(["buy", i])
		for p: Variant in run.slots:
			if p != null:
				var pc: Piece = p
				stars_seen[pc.def.id] = maxi(int(stars_seen.get(pc.def.id, 0)), pc.star)
	return slot


func reroll() -> bool:
	var ok: bool = run.reroll()
	if ok:
		actions.append(["reroll"])
	return ok


func sell(i: int) -> bool:
	var ok: bool = run.sell(i)
	if ok:
		actions.append(["sell", i])
	return ok


func move(a: int, b: int) -> bool:
	var ok: bool = run.move(a, b)
	if ok:
		actions.append(["move", a, b])
	return ok


## Settles the current round with the battle's result.
func finish_battle(result: Battle.Result) -> void:
	run.finish_battle(result)
	actions.append(["fight", int(result)])


func choose_banner(i: int) -> bool:
	var ok: bool = run.choose_banner(i)
	if ok:
		actions.append(["banner", i])
	return ok


## One entry per fought round: true for a win.
func history() -> Array[bool]:
	var out: Array[bool] = []
	for a: Variant in actions:
		if str((a as Array)[0]) == "fight":
			out.append(int((a as Array)[1]) == int(Battle.Result.WIN))
	return out


func is_over() -> bool:
	return run.phase == WarRun.Phase.WON or run.phase == WarRun.Phase.LOST


func to_dict() -> Dictionary:
	var d: Dictionary = {"seed": seed, "daily": daily, "actions": actions.duplicate(true)}
	if practice != "":
		d["practice"] = practice
	return d


## Rebuilds a run from to_dict() output. Returns null when the log does not replay cleanly.
static func from_dict(war: WarDef, d: Dictionary) -> RunRecord:
	if not d.has("seed") or not (d.get("actions") is Array):
		return null
	var rec: RunRecord = RunRecord.new(war, int(d["seed"]), str(d.get("daily", "")))
	rec.practice = str(d.get("practice", ""))
	for a: Variant in d["actions"]:
		if not (a is Array) or (a as Array).is_empty():
			return null
		if not rec._replay(a as Array):
			return null
	return rec


func _replay(a: Array) -> bool:
	match str(a[0]):
		"buy":
			return a.size() == 2 and buy(int(a[1])) >= 0
		"reroll":
			return reroll()
		"sell":
			return a.size() == 2 and sell(int(a[1]))
		"move":
			return a.size() == 3 and move(int(a[1]), int(a[2]))
		"fight":
			if run.phase != WarRun.Phase.SHOP or run.field_count() == 0:
				return false
			var res: Battle.Result = run.start_battle().run_to_end()
			if a.size() == 2 and int(a[1]) != int(res):
				return false
			finish_battle(res)
			return true
		"banner":
			return a.size() == 2 and choose_banner(int(a[1]))
	return false
