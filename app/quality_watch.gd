class_name QualityWatch
extends RefCounted
## Watches frame times on the play screen. In Auto it steps the graphics down one level
## (High, Balanced, Saver) when the 90th percentile frame stays over 20 ms for 3 seconds.
## If Saver still runs over 33 ms for 5 seconds it asks once to offer Simple board.
## It never steps up during a session and ignores the first 2 seconds after a screen change.

const WINDOW: int = 180
const WARMUP: float = 2.0
const SLOW_MS: float = 20.0
const SLOW_FOR: float = 3.0
const SAVER_MS: float = 33.0
const SAVER_FOR: float = 5.0

var level: int = Quality.Level.HIGH
var auto: bool = true
## True once the Simple board offer was made (or answered) on this device.
var offered: bool = false

var _times: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _filled: int = 0
var _since: float = 0.0
var _bad: float = 0.0


func _init(start_level: int = Quality.Level.HIGH, is_auto: bool = true, was_offered: bool = false) -> void:
	level = clampi(start_level, Quality.Level.HIGH, Quality.Level.SAVER)
	auto = is_auto
	offered = was_offered
	_times.resize(WINDOW)


## Call on every screen change, and after a step down.
func reset() -> void:
	_since = 0.0
	_bad = 0.0
	_filled = 0
	_next = 0


## One frame of frame_ms. Returns "" or "down" (level already lowered) or "offer".
func sample(frame_ms: float) -> String:
	var dt: float = frame_ms / 1000.0
	_since += dt
	if _since < WARMUP:
		return ""
	_times[_next] = frame_ms
	_next = (_next + 1) % WINDOW
	_filled = mini(_filled + 1, WINDOW)
	if _filled < WINDOW or not auto:
		return ""
	var p90: float = percentile(0.9)
	if level < Quality.Level.SAVER:
		_bad = _bad + dt if p90 > SLOW_MS else 0.0
		if _bad >= SLOW_FOR:
			level += 1
			reset()
			return "down"
		return ""
	_bad = _bad + dt if p90 > SAVER_MS else 0.0
	if _bad >= SAVER_FOR and not offered:
		offered = true
		_bad = 0.0
		return "offer"
	return ""


func percentile(p: float) -> float:
	var n: int = _filled
	if n == 0:
		return 0.0
	var a: PackedFloat32Array = _times.slice(0, n) if n < WINDOW else _times.duplicate()
	a.sort()
	return a[clampi(int(ceil(p * n)) - 1, 0, n - 1)]
