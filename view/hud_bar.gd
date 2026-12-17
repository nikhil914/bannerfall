class_name HudBar
extends Control
## Banners left, round pips and gold, drawn in one bar. Lost rounds carry a cross and
## torn banners are cut short, so neither relies on colour.

const HEIGHT: float = 120.0

var lives: int = 3
var max_lives: int = 3
var rounds: int = 10
var current: int = 1
## One entry per finished round: true won, false lost.
var results: Array[bool] = []
var gold: int = 0
var _tear: int = -1
var _tear_t: float = 0.0
var _gold_pop: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(run: WarRun, history: Array[bool]) -> void:
	if run.gold != gold:
		_gold_pop = 1.0
	lives = maxi(run.lives, 0)
	max_lives = run.war.lives
	rounds = run.war.rounds
	current = run.round
	results = history
	gold = run.gold
	accessibility_name = "%s. %s. %s" % [
		Strings.BANNERS_SPOKEN % [lives, max_lives],
		Strings.ROUNDS_SPOKEN % [current, rounds, history.count(true), history.count(false)],
		Strings.GOLD_SPOKEN % gold,
	]
	queue_redraw()


## Plays the tear on banner index (0 based) as it falls.
func tear(index: int) -> void:
	_tear = index
	_tear_t = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _tear_t <= 0.0 and _gold_pop <= 0.0:
		return
	var speed: float = 1.0 / Ui.SLOW
	_tear_t = maxf(0.0, _tear_t - delta * speed * 0.5)
	_gold_pop = maxf(0.0, _gold_pop - delta * speed)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var bg: StyleBoxFlat = Ui.box(Ui.PANEL, Ui.RADIUS)
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	var mid: float = size.y * 0.5
	var r: float = size.y * 0.3
	for i: int in max_lives:
		var c: Vector2 = Vector2(Ui.PAD * 0.6 + r + i * r * 2.0, mid)
		var standing: bool = i < lives
		var falling: bool = i == _tear and _tear_t > 0.0
		if standing or falling:
			var col: Color = Ui.ENEMY
			var off: Vector2 = Vector2.ZERO
			if falling and not Ui.reduce_motion():
				off = Vector2(0, (1.0 - _tear_t) * r * 0.6)
				col = col.lerp(Ui.MUTED, 1.0 - _tear_t)
			IconGlyph.draw_icon(self, "banner", c + off, r, col)
		else:
			IconGlyph.draw_icon(self, "banner_torn", c, r, Ui.OUTLINE)
	var pips_left: float = Ui.PAD * 0.6 + max_lives * r * 2.0 + Ui.GAP
	var gold_w: float = 250.0
	var pips_right: float = size.x - gold_w - Ui.GAP
	var step: float = (pips_right - pips_left) / float(maxi(rounds, 1))
	var pr: float = minf(step * 0.32, r * 0.55)
	for i: int in rounds:
		var c: Vector2 = Vector2(pips_left + step * (i + 0.5), mid)
		if i < results.size():
			if results[i]:
				draw_circle(c, pr, Ui.GOLD)
			else:
				draw_circle(c, pr, Ui.BAD.darkened(0.25))
				var d: float = pr * 0.55
				draw_line(c + Vector2(-d, -d), c + Vector2(d, d), Ui.BG, 4.0, true)
				draw_line(c + Vector2(d, -d), c + Vector2(-d, d), Ui.BG, 4.0, true)
		elif i + 1 == current:
			draw_arc(c, pr, 0, TAU, 24, Ui.TEXT, 5.0, true)
		else:
			draw_circle(c, pr * 0.45, Ui.OUTLINE)
	var coin_c: Vector2 = Vector2(size.x - gold_w + r * 0.6, mid)
	var pop: float = 1.0 + (0.2 * _gold_pop if not Ui.reduce_motion() else 0.0)
	IconGlyph.draw_icon(self, "coin", coin_c, r * 0.8 * pop, Ui.GOLD)
	var fsz: int = Ui.fs(Ui.FONT_TITLE)
	var text: String = str(gold)
	draw_string(font, Vector2(coin_c.x + r * 1.1, mid + fsz * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Ui.GOLD)
