class_name DailyGoals
extends RefCounted
## Three small goals a day, the same for everyone on that date. One free swap a day.
## Finishing all three counts a goal day, which unlocks looks; nothing changes difficulty.
## Unfinished goals simply go at midnight.

const COUNT: int = 3
## id: [event, target]. Events come from Progress.
const POOL: Dictionary = {
	"star2": ["merge", 1],
	"merges": ["merge", 3],
	"win_small": ["win_small", 1],
	"round5": ["round5", 1],
	"wins": ["win", 4],
	"hire": ["hire", 10],
	"banner": ["banner", 1],
	"war": ["war", 1],
	"flawless": ["flawless", 1],
	"full_front": ["full_front", 1],
}


static func order_for(date: String) -> Array[String]:
	var ids: Array[String] = []
	for k: String in POOL:
		ids.append(k)
	ids.sort()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = absi(hash("bannerfall-goals-" + date)) % 1000000007
	for i: int in range(ids.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: String = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	return ids


## Today's goal state: kept when it is for date, otherwise a fresh set.
static func for_date(state: Variant, date: String) -> Dictionary:
	if state is Dictionary and str((state as Dictionary).get("date", "")) == date:
		var s: Dictionary = (state as Dictionary).duplicate(true)
		if (s.get("ids", []) as Array).size() == COUNT:
			return s
	var order: Array[String] = order_for(date)
	return {"date": date, "ids": order.slice(0, COUNT), "progress": {}, "swapped": false, "all_done": false}


static func target(id: String) -> int:
	return int((POOL.get(id, ["", 1]) as Array)[1])


static func progress(state: Dictionary, id: String) -> int:
	return mini(int((state.get("progress", {}) as Dictionary).get(id, 0)), target(id))


static func is_done(state: Dictionary, id: String) -> bool:
	return progress(state, id) >= target(id)


static func can_swap(state: Dictionary, index: int) -> bool:
	var ids: Array = state.get("ids", [])
	return not bool(state.get("swapped", false)) and index >= 0 and index < ids.size() and not is_done(state, str(ids[index]))


## Replaces goal index with the next one from the day's order. One swap a day.
static func swap(state: Dictionary, index: int) -> Dictionary:
	if not can_swap(state, index):
		return state
	var s: Dictionary = state.duplicate(true)
	var ids: Array = s["ids"]
	for id: String in order_for(str(s["date"])):
		if not ids.has(id):
			ids[index] = id
			break
	s["swapped"] = true
	return s


## Counts an event. Returns {"state", "done": [ids finished now], "all_done": bool finished now}.
## The win_small and similar events also pass "merge" with star info by the caller.
static func note(state: Dictionary, event: String, amount: int = 1, star: int = 0) -> Dictionary:
	var s: Dictionary = state.duplicate(true)
	var prog: Dictionary = s.get("progress", {})
	var done: Array[String] = []
	for id: Variant in s.get("ids", []):
		var key: String = str(id)
		var def: Array = POOL.get(key, ["", 1])
		if str(def[0]) != event or is_done(s, key):
			continue
		if key == "star2" and star < 2:
			continue
		prog[key] = int(prog.get(key, 0)) + amount
		s["progress"] = prog
		if is_done(s, key):
			done.append(key)
	var all_now: bool = false
	if not bool(s.get("all_done", false)):
		var all: bool = true
		for id: Variant in s.get("ids", []):
			all = all and is_done(s, str(id))
		if all:
			s["all_done"] = true
			all_now = true
	return {"state": s, "done": done, "all_done": all_now}
