class_name Progress
extends RefCounted
## Turns play events into stats, daily goals, the streak, codex, history and unlocks.
## Works on a save dictionary so it can be tested without the app. Returns the lines to show:
## {"kind": "goal" | "goals" | "look" | "achievement" | "streak", "id": ..., "text": ...}.

const STAT_KEYS: Array[String] = ["rounds_won", "wars", "wars_won", "hires", "merges", "star3", "dailies", "goal_days", "perfect_wars", "small_wins", "flawless_rounds", "days"]


static func stats(save: Dictionary) -> Dictionary:
	var s: Dictionary = {}
	for k: String in STAT_KEYS:
		s[k] = 0
	s["hired"] = {}
	var saved: Variant = save.get("stats", {})
	if saved is Dictionary:
		s.merge(saved as Dictionary, true)
	return s


## Counts a day played once per date.
static func touch_day(save: Dictionary, today: String) -> void:
	var st: Dictionary = stats(save)
	if str(save.get("last_day", "")) != today:
		st["days"] = int(st["days"]) + 1
		save["last_day"] = today
		save["stats"] = st


## event: hire {id}, merge {star}, battle {won, round, units, lost_units, full_front},
## banner {}, war {won, wins, stars, daily, seed, stars_seen, practice}.
static func apply(save: Dictionary, event: String, info: Dictionary, today: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var before: Dictionary = stats(save)
	var st: Dictionary = before.duplicate(true)
	touch_day(save, today)
	st["days"] = stats(save)["days"]
	var goal_events: Array = []
	match event:
		"hire":
			st["hires"] = int(st["hires"]) + 1
			var hired: Dictionary = st["hired"]
			var id: String = str(info.get("id", ""))
			hired[id] = int(hired.get(id, 0)) + 1
			goal_events.append(["hire", 0])
		"merge":
			st["merges"] = int(st["merges"]) + 1
			var star: int = int(info.get("star", 2))
			if star >= 3:
				st["star3"] = int(st["star3"]) + 1
			goal_events.append(["merge", star])
		"battle":
			if bool(info.get("won", false)):
				st["rounds_won"] = int(st["rounds_won"]) + 1
				goal_events.append(["win", 0])
				var units: int = int(info.get("units", 0))
				if units <= 3:
					goal_events.append(["win_small", 0])
				if units <= 2:
					st["small_wins"] = int(st["small_wins"]) + 1
				if int(info.get("round", 0)) == 5:
					goal_events.append(["round5", 0])
				if int(info.get("lost_units", 1)) == 0:
					st["flawless_rounds"] = int(st["flawless_rounds"]) + 1
					goal_events.append(["flawless", 0])
				if bool(info.get("full_front", false)):
					goal_events.append(["full_front", 0])
		"banner":
			goal_events.append(["banner", 0])
		"war":
			st["wars"] = int(st["wars"]) + 1
			var won: bool = bool(info.get("won", false))
			if won:
				st["wars_won"] = int(st["wars_won"]) + 1
				if int(info.get("stars", 0)) >= 3:
					st["perfect_wars"] = int(st["perfect_wars"]) + 1
			var daily: String = str(info.get("daily", ""))
			if daily != "":
				st["dailies"] = int(st["dailies"]) + 1
				var res: Dictionary = Streak.on_daily_done(save.get("streak", {}), daily)
				save["streak"] = res["state"]
				if str(res["note"]) == "freeze":
					out.append({"kind": "streak", "id": "freeze", "text": Strings.STREAK_FROZE})
			save["codex"] = Codex.after_war(save.get("codex", {}), info.get("stars_seen", {}) as Dictionary, int(info.get("wins", 0)))
			save["history"] = History.add(save.get("history", []), {
				"date": today, "seed": int(info.get("seed", 0)), "daily": daily, "practice": str(info.get("practice", "")),
				"wins": int(info.get("wins", 0)), "stars": int(info.get("stars", 0)), "won": won,
			})
			goal_events.append(["war", 0])
	var goals: Dictionary = DailyGoals.for_date(save.get("goals", {}), today)
	for ge: Array in goal_events:
		var res: Dictionary = DailyGoals.note(goals, str(ge[0]), 1, int(ge[1]))
		goals = res["state"]
		for id: String in res["done"]:
			out.append({"kind": "goal", "id": id, "text": Strings.GOAL_DONE % Strings.GOALS.get(id, id)})
		if bool(res["all_done"]):
			st["goal_days"] = int(st["goal_days"]) + 1
			out.append({"kind": "goals", "id": "all", "text": Strings.GOALS_ALL})
	save["goals"] = goals
	for id: String in Collection.ITEMS:
		if not Collection.is_unlocked(before, id) and Collection.is_unlocked(st, id):
			out.append({"kind": "look", "id": id, "text": Strings.NEW_LOOK % Strings.LOOK_NAMES.get(id, id)})
	for id: String in Achievements.newly(before, st):
		out.append({"kind": "achievement", "id": id, "text": Strings.ACHIEVED % (Strings.ACHIEVEMENTS.get(id, [id, ""]) as Array)[0]})
	save["stats"] = st
	return out


## Most hired unit id, or "".
static func favourite(st: Dictionary) -> String:
	var best: String = ""
	var n: int = 0
	var hired: Dictionary = st.get("hired", {})
	var keys: Array = hired.keys()
	keys.sort()
	for id: Variant in keys:
		if int(hired[id]) > n:
			n = int(hired[id])
			best = str(id)
	return best
