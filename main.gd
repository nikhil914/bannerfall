extends Shell

var war: WarDef = load("res://data/war.tres")


func app_title() -> String:
	return "Bannerfall"


func tagline() -> String:
	return "Draft a warband, set the lines and hold for ten rounds."


func accent() -> Color:
	return Color("#e0605a")


func play_label() -> String:
	return "New campaign"


func title_extras(box: VBoxContainer) -> void:
	var best: int = int(Save.get_value("best_wins", 0))
	if best > 0:
		box.add_child(Ui.label("Most battles won: %d" % best, Ui.FONT, Ui.GOLD))


func make_game(_level: int) -> Control:
	var view: WarView = WarView.new()
	view.setup(war, int(Time.get_unix_time_from_system() * 1000.0) % 1000000007)
	return view
