class_name UnitFight
extends RefCounted
## How each weapon strikes. A swing has four beats: a wind-up read from the fighter's own timer
## before the blow, a very short strike after it, a moment of contact and a slower way back.
## The battle has decided everything already; this only says where the body and weapon are.

## wind: seconds of battle time before the blow. strike, hold, back: seconds after it.
## flight: seconds until a shot arrives.
const MOVES: Dictionary = {
	UnitDef.Role.TANK: {"wind": 0.36, "strike": 0.08, "hold": 0.06, "back": 0.24, "flight": 0.0},
	UnitDef.Role.PIERCE: {"wind": 0.4, "strike": 0.06, "hold": 0.06, "back": 0.24, "flight": 0.0},
	UnitDef.Role.RANGED: {"wind": 0.6, "strike": 0.02, "hold": 0.05, "back": 0.26, "flight": 0.17},
	UnitDef.Role.SPLASH: {"wind": 0.75, "strike": 0.09, "hold": 0.08, "back": 0.34, "flight": 0.24},
	UnitDef.Role.HEALER: {"wind": 0.6, "strike": 0.08, "hold": 0.12, "back": 0.3, "flight": 0.2},
	UnitDef.Role.ASSASSIN: {"wind": 0.36, "strike": 0.09, "hold": 0.2, "back": 0.12, "flight": 0.0},
}
## Second cut of the daggers, after the first.
const SECOND_CUT: float = 0.1
## Distance between the two front rows on the ground.
const NEXT_ROW: float = 1.75
## The spear reaches the unit behind a moment later.
const PIERCE_DELAY: float = 0.05


## State of one fighter's attack and the offsets it gives the unit.
class Swing:
	extends RefCounted
	## Wind-up, 0 to 1, and where it is heading.
	var wind: float = 0.0
	var wind_to: float = 0.0
	## Seconds since the blow, below 0 for none.
	var after: float = -1.0
	## World direction to the target, and the way there.
	var dir: Vector3 = Vector3.FORWARD
	var way: Vector3 = Vector3.FORWARD
	var pos: Vector3 = Vector3.ZERO
	var scale: Vector3 = Vector3.ONE
	var tilt: float = 0.0
	var solid: float = 1.0
	## The unit left its plinth behind.
	var away: bool = false

	func stop() -> void:
		wind = 0.0
		wind_to = 0.0
		after = -1.0
		rest()

	func rest() -> void:
		pos = Vector3.ZERO
		scale = Vector3.ONE
		tilt = 0.0
		solid = 1.0
		away = false

	func active() -> bool:
		return after >= 0.0 or wind > 0.001


static func beat(role: int, key: String) -> float:
	return float((MOVES[role] as Dictionary)[key])


## Seconds from the blow in the battle to the moment it lands on screen.
static func lands_after(role: int) -> float:
	return beat(role, "strike") + beat(role, "flight")


static func length(role: int) -> float:
	return beat(role, "strike") + beat(role, "hold") + beat(role, "back")


## How far a fighter steps in: least against the row in front, and all the way to a target
## further off, so the weapon always meets it.
static func step_in(way: Vector3, least: float) -> float:
	return maxf(least, way.length() - NEXT_ROW + least)


## 0 at rest, 1 at contact: speeds up into the hit, stays there, then eases back.
static func reach(role: int, t: float) -> float:
	var strike: float = beat(role, "strike")
	if t < 0.0:
		return 0.0
	if t < strike:
		return pow(t / strike, 2.0)
	t -= strike + beat(role, "hold")
	if t <= 0.0:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, t / beat(role, "back"))


static func advance(s: Swing, role: int, delta: float) -> void:
	if s.after >= 0.0:
		s.after += delta
		s.wind = maxf(0.0, s.wind - delta / maxf(beat(role, "strike"), 0.04))
		if s.after >= length(role):
			s.after = -1.0
			s.wind = 0.0
	else:
		s.wind = lerpf(s.wind, s.wind_to, 1.0 - exp(-delta * 16.0))
		if s.wind_to <= 0.0 and s.wind < 0.01:
			s.wind = 0.0


## Turns the swing into offsets for the unit and adds to its pose.
static func apply(s: Swing, role: int, p: UnitLife.Pose, look: VisualDef) -> void:
	s.rest()
	if not s.active():
		return
	var w: float = s.wind
	var h: float = reach(role, s.after)
	var side: float = s.dir.x
	match role:
		UnitDef.Role.TANK:
			# Crouches behind the shield, then drives it in with the whole body.
			s.pos = s.dir * (step_in(s.way, look.bash_reach) * h - look.lunge_windup * w)
			s.pos.y = 0.07 * sin(h * PI) + 0.03 * h
			s.scale = Vector3(1.0 + 0.06 * w + 0.05 * h, 1.0 - 0.1 * w + 0.05 * h, 1.0)
			s.tilt = -side * look.lunge_tilt * (h - 0.4 * w)
			p.act = 0.35 * w + 1.5 * h
			p.head.y -= 0.02 * w
		UnitDef.Role.PIERCE:
			# Pulls the spear back, then steps and thrusts it straight through.
			s.pos = s.dir * (step_in(s.way, look.lunge_reach) * h - look.lunge_windup * w)
			s.pos.y = 0.03 * h
			s.scale = Vector3(1.0 - 0.05 * h, 1.0 - 0.05 * w + 0.08 * h, 1.0)
			s.tilt = -side * look.lunge_tilt * h
			p.act = -1.1 * w + 1.7 * h
			p.turn += -0.28 * h
			p.lean += side * 0.05 * h - 0.03 * w
		UnitDef.Role.RANGED:
			# Raises and turns the bow at the target, holds the draw, then the shot kicks.
			var aim: float = maxf(w, 1.0 - smoothstep(0.1, 0.3, s.after) if s.after >= 0.0 else 0.0)
			p.act = 0.8 * aim
			p.turn += bow_turn(s.dir) * aim
			s.pos = -s.dir * 0.05 * h
			s.scale = Vector3(1.0 + 0.03 * h, 1.0 - 0.05 * h, 1.0)
			p.head.z += 0.05 * aim
			p.head.x -= 0.01 * aim
		UnitDef.Role.SPLASH:
			# Rises with the staff while the orb charges, then throws it forward.
			s.pos = Vector3(0, look.cast_lift * w, 0) + s.dir * 0.08 * h
			p.act = 1.5 * w - 0.7 * h * (1.0 - w)
			p.turn += -0.2 * w + 0.5 * h
			s.scale = Vector3(1.0 - 0.04 * w + 0.05 * h, 1.0 + 0.06 * w - 0.06 * h, 1.0)
			p.lean += -0.03 * w + 0.05 * h
		UnitDef.Role.HEALER:
			# Lifts the staff high and keeps it there while the light goes out.
			s.pos = Vector3(0, look.cast_lift * 0.7 * maxf(w, h), 0)
			p.act = 1.5 * maxf(w, h)
			p.head.y += 0.012 * maxf(w, h)
			p.blink = maxf(p.blink, smoothstep(0.5, 0.9, w))
		UnitDef.Role.ASSASSIN:
			_leap(s, p, w)


## The shade crouches, is gone in smoke, cuts twice beside the target and is back home.
static func _leap(s: Swing, p: UnitLife.Pose, w: float) -> void:
	s.scale = Vector3(1.0 + 0.08 * w, 1.0 - 0.16 * w, 1.0)
	p.act = 0.9 * w
	if s.after < 0.0:
		return
	var strike: float = beat(UnitDef.Role.ASSASSIN, "strike")
	var gone: float = strike + beat(UnitDef.Role.ASSASSIN, "hold")
	var t: float = s.after
	if t < strike * 0.6:
		s.solid = 1.0 - t / (strike * 0.6)
		return
	if t >= gone:
		s.solid = smoothstep(0.0, 0.8, (t - gone) / beat(UnitDef.Role.ASSASSIN, "back"))
		return
	s.away = true
	s.pos = s.way + beside(s.way)
	s.pos.y = 0.05
	s.solid = smoothstep(strike * 0.6, strike, t) * (1.0 - smoothstep(gone - 0.04, gone, t))
	# One cut each way.
	var cut: float = t - strike
	var swing: float = sin(clampf(cut / SECOND_CUT, 0.0, 2.0) * PI)
	p.act = 1.0
	p.turn += 0.9 * swing
	p.lean += 0.08 * swing
	s.tilt = -0.12 * swing


## Where the shade stands at its target: on the side it came from, a little in front.
static func beside(way: Vector3) -> Vector3:
	return Vector3(-0.42 if way.x > 0.0 else 0.42, 0.0, 0.12)


## Turn of the bow that points its back at the target. In the picture it points left.
static func bow_turn(dir: Vector3) -> float:
	return clampf(atan2(-dir.z, -dir.x), -1.45, 1.45)
