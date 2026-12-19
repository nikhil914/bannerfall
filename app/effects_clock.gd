class_name EffectsClock
extends RefCounted
## Time for field effects. Hit stop and slow motion scale this clock only, never
## Engine.time_scale, so menus, tweens and input keep real time. Also carries camera trauma:
## each event adds trauma, it decays over time, and the shake is trauma squared times smooth
## noise. Reduce motion turns hit stop and shake off.

const TRAUMA_DECAY: float = 0.5
const MAX_OFFSET: float = 0.06
const MAX_ROLL_DEG: float = 1.5

## 0 off, 1 low, 2 full.
var shake_level: int = 2
var calm: bool = false
var time: float = 0.0
var real_time: float = 0.0
var trauma: float = 0.0
var _stop: float = 0.0
var _slow: float = 0.0
var _slow_factor: float = 1.0


## Advances by a real frame delta and returns the scaled delta effects should use.
func advance(real_delta: float) -> float:
	real_time += real_delta
	trauma = maxf(0.0, trauma - TRAUMA_DECAY * real_delta)
	if _stop > 0.0:
		var used: float = minf(_stop, real_delta)
		_stop -= used
		real_delta -= used
	var scale: float = 1.0
	if _slow > 0.0:
		_slow = maxf(0.0, _slow - real_delta)
		scale = _slow_factor
	var d: float = real_delta * scale
	time += d
	return d


## Freezes effects for a short moment on a big impact (40 to 90 ms).
func hit_stop(seconds: float) -> void:
	if calm:
		return
	_stop = maxf(_stop, clampf(seconds, 0.0, 0.09))


func slow_motion(seconds: float, factor: float) -> void:
	if calm:
		return
	_slow = maxf(_slow, seconds)
	_slow_factor = clampf(factor, 0.1, 1.0)


func is_stopped() -> bool:
	return _stop > 0.0


func add_trauma(amount: float) -> void:
	if calm or shake_level <= 0:
		return
	trauma = minf(1.0, trauma + amount)


## Camera offset: x and y in board units, z is roll in degrees.
func shake() -> Vector3:
	if calm or shake_level <= 0 or trauma <= 0.0:
		return Vector3.ZERO
	var k: float = trauma * trauma * (0.5 if shake_level == 1 else 1.0)
	var t: float = real_time
	return Vector3(
		MAX_OFFSET * k * _noise(t, 0.0),
		MAX_OFFSET * k * _noise(t, 17.3),
		MAX_ROLL_DEG * k * _noise(t, 41.9))


## Smooth noise in -1..1 from a few sines at unrelated frequencies.
static func _noise(t: float, seed_offset: float) -> float:
	var x: float = t + seed_offset
	return (sin(x * 23.1) * 0.5 + sin(x * 37.7 + 1.3) * 0.3 + sin(x * 51.9 + 2.9) * 0.2)
