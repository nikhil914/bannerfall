class_name Daily
extends RefCounted
## One war per local date, the same for everyone who plays that day.


static func today() -> String:
	return date_string(Time.get_date_dict_from_system())


static func date_string(d: Dictionary) -> String:
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


static func seed_for(date: String) -> int:
	return absi(hash("bannerfall-daily-" + date)) % 1000000007


## Short date for buttons, for example "Dec 17".
static func short(date: String) -> String:
	const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var p: PackedStringArray = date.split("-")
	if p.size() != 3:
		return date
	return "%s %d" % [MONTHS[clampi(int(p[1]) - 1, 0, 11)], int(p[2])]


static func share_line(date: String, wins: int, rounds: int, banners: int, total: int) -> String:
	return Strings.SHARE_LINE % [date, wins, rounds, banners, total]
