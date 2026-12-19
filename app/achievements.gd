class_name Achievements
extends RefCounted
## Local achievements for playing and for skill. None for logging in or time spent.

## id: [stat, need]
const DEFS: Dictionary = {
	"battles_10": ["rounds_won", 10],
	"battles_50": ["rounds_won", 50],
	"battles_200": ["rounds_won", 200],
	"wars_1": ["wars", 1],
	"wars_10": ["wars", 10],
	"wars_50": ["wars", 50],
	"victory_1": ["wars_won", 1],
	"victory_5": ["wars_won", 5],
	"victory_20": ["wars_won", 20],
	"hire_50": ["hires", 50],
	"hire_200": ["hires", 200],
	"star3": ["star3", 1],
	"perfect": ["perfect_wars", 1],
	"few": ["small_wins", 1],
	"dailies_7": ["dailies", 7],
}


static func have(stats: Dictionary, id: String) -> int:
	return mini(int(stats.get(str((DEFS[id] as Array)[0]), 0)), need(id))


static func need(id: String) -> int:
	return int((DEFS[id] as Array)[1])


static func earned(stats: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in DEFS:
		if have(stats, id) >= need(id):
			out.append(id)
	return out


static func newly(before: Dictionary, after: Dictionary) -> Array[String]:
	var was: Array[String] = earned(before)
	var out: Array[String] = []
	for id: String in earned(after):
		if not was.has(id):
			out.append(id)
	return out
