class_name HudBar
extends Control
## The middle of the top bar: banners left, the round with its pips, and gold. Lost rounds
## carry a cross and torn banners are cut short, so neither relies on colour. While a battle
## plays only the banners and the round stay.

const HEIGHT: float = 144.0
const GOLD_W: float = 170.0

var lives: int = 3
var max_lives: int = 3
var rounds: int = 10
var current: int = 1
## One entry per finished round: true won, false lost.
var results: Array[bool] = []
var gold: int = 0
## Round in the text; stays on the fought round until the player moves on.
var shown_round: int = 1
var combat: bool = false:
	set(v):
		combat = v
		queue_redraw()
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
	shown_round = run.round
	results = history
	gold = run.gold
	accessibility_name = "%s. %s. %s" % [
		Strings.BANNERS_SPOKEN % [lives, max_lives],
		Strings.ROUNDS_SPOKEN % [current, rounds, history.count(true), history.count(false)],
		Strings.GOLD_SPOKEN % gold,
	]
	if not run.banners.is_empty():
		var names: PackedStringArray = PackedStringArray()
		for b: BannerDef in run.banners:
			names.append(b.title)
		accessibility_name += Strings.BANNERS_RAISED_SPOKEN % ", ".join(names)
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
	var mid: float = size.y * 0.5
	var r: float = 30.0
	for i: int in max_lives:
		var c: Vector2 = Vector2(r + 4.0 + i * r * 1.75, mid)
		var standing: bool = i < lives
		var falling: bool = i == _tear and _tear_t > 0.0
		if standing or falling:
			var col: Color = Ui.ALLY
			var off: Vector2 = Vector2.ZERO
			if falling and not Ui.reduce_motion():
				off = Vector2(0, (1.0 - _tear_t) * r * 0.6)
				col = col.lerp(Ui.MUTED, 1.0 - _tear_t)
			IconGlyph.draw_icon(self, "banner", c + off, r, col)
		else:
			IconGlyph.draw_icon(self, "banner_torn", c, r, Ui.OUTLINE)
	var left: float = r * 2.0 + (max_lives - 1) * r * 1.75 + Ui.GAP
	var right: float = size.x - GOLD_W - Ui.GAP * 0.5
	var title: String = Strings.ROUND_TITLE % [shown_round, rounds]
	var ts: int = UnitCard.fit(font, title, right - left, Ui.fs(Ui.FONT_TITLE))
	var ty: float = mid + ts * 0.35 if combat else mid - 6.0
	draw_string(font, Vector2(left, ty), title, HORIZONTAL_ALIGNMENT_CENTER, right - left, ts, Ui.TEXT)
	if combat:
		return
	var step: float = (right - left) / float(maxi(rounds, 1))
	var pr: float = minf(step * 0.36, 13.0)
	for i: int in rounds:
		var c: Vector2 = Vector2(left + step * (i + 0.5), mid + 36.0)
		if i < results.size():
			if results[i]:
				draw_circle(c, pr, Ui.GOLD, true, -1.0, true)
			else:
				draw_circle(c, pr, Ui.BAD.darkened(0.25), true, -1.0, true)
				var d: float = pr * 0.5
				draw_line(c + Vector2(-d, -d), c + Vector2(d, d), Ui.BG, 4.0, true)
				draw_line(c + Vector2(d, -d), c + Vector2(-d, d), Ui.BG, 4.0, true)
		elif i + 1 == current:
			draw_arc(c, pr, 0, TAU, 24, Ui.TEXT, 5.0, true)
		else:
			draw_circle(c, pr * 0.5, Ui.OUTLINE, true, -1.0, true)
	var pill: Rect2 = Rect2(size.x - GOLD_W, mid - 42.0, GOLD_W, 84.0)
	draw_style_box(Ui.box(Ui.PANEL_HI, 42), pill)
	var pop: float = 1.0 + (0.25 * _gold_pop if not Ui.reduce_motion() else 0.0)
	IconGlyph.draw_icon(self, "coin", Vector2(pill.position.x + 46.0, mid), 28.0 * pop, Ui.GOLD)
	var fsz: int = UnitCard.fit(font, str(gold), GOLD_W - 92.0, Ui.fs(Ui.FONT_TITLE))
	draw_string(font, Vector2(pill.position.x + 82.0, mid + fsz * 0.35), str(gold), HORIZONTAL_ALIGNMENT_CENTER, GOLD_W - 98.0, fsz, Ui.GOLD)
