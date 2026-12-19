class_name Streak
extends RefCounted
## Forgiving daily streak: counts days with a finished daily war. Up to two freezes cover a
## missed day each; one freeze comes back after every 7 days played. Without a freeze the
## streak starts again, but the best streak and the total days played always stay.
## A clock set backwards never adds days and never breaks the streak.

const MAX_FREEZES: int = 2
const REFILL_DAYS: int = 7


static func empty() -> Dictionary:
	return {"current": 0, "best": 0, "days": 0, "freezes": MAX_FREEZES, "last": "", "refill": 0}


## Day number of a YYYY-MM-DD date, or -1 when it does not parse.
static func day_number(date: String) -> int:
	var p: PackedStringArray = date.split("-")
	if p.size() != 3 or not p[0].is_valid_int() or not p[1].is_valid_int() or not p[2].is_valid_int():
		return -1
	var unix: int = Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12, "minute": 0, "second": 0})
	return int(floor(float(unix) / 86400.0))


static func from_save(v: Variant) -> Dictionary:
	var s: Dictionary = empty()
	if v is Dictionary:
		s.merge(v as Dictionary, true)
	return s


## Records a finished daily war on date. Returns {"state", "note"} where note is "",
## "same_day", "earlier", "freeze" (with "used") or "restart".
static func on_daily_done(state: Dictionary, date: String) -> Dictionary:
	var s: Dictionary = from_save(state)
	var day: int = day_number(date)
	if day < 0:
		return {"state": s, "note": "earlier"}
	var last: int = day_number(str(s["last"]))
	var note: String = ""
	var used: int = 0
	if last >= 0 and day == last:
		return {"state": s, "note": "same_day"}
	if last >= 0 and day < last:
		return {"state": s, "note": "earlier"}
	if last < 0 or int(s["current"]) == 0:
		s["current"] = 1
	else:
		var missed: int = day - last - 1
		if missed <= 0:
			s["current"] = int(s["current"]) + 1
		elif missed <= int(s["freezes"]):
			s["freezes"] = int(s["freezes"]) - missed
			s["current"] = int(s["current"]) + 1
			note = "freeze"
			used = missed
		else:
			s["current"] = 1
			note = "restart"
	s["last"] = date
	s["days"] = int(s["days"]) + 1
	s["best"] = maxi(int(s["best"]), int(s["current"]))
	s["refill"] = int(s["refill"]) + 1
	if int(s["refill"]) >= REFILL_DAYS:
		s["refill"] = 0
		s["freezes"] = mini(MAX_FREEZES, int(s["freezes"]) + 1)
	return {"state": s, "note": note, "used": used}


## The streak as it stands on today, without changing anything: 0 when it can no longer be
## kept with the freezes left.
static func current_on(state: Dictionary, today: String) -> int:
	var s: Dictionary = from_save(state)
	var last: int = day_number(str(s["last"]))
	var day: int = day_number(today)
	if last < 0 or day < 0:
		return int(s["current"]) if last >= 0 else 0
	var missed: int = day - last - 1
	if missed > int(s["freezes"]):
		return 0
	return int(s["current"])
