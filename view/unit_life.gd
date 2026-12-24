class_name UnitLife
extends RefCounted
## Makes a flat unit picture move like a character: it breathes, sways, looks around, blinks and
## now and then does a small act of its own. UnitLife works out a pose from the time and the
## place alone, and view/shaders/unit_sprite.gdshader bends the picture into it. Looks only:
## nothing here reads or changes a battle.

## Where the parts of each picture are, in shares of the picture from its top left corner.
## eyes: middle of both eyes. tip: where the weapon strikes or shoots from. A prop turns around its grip and moves along: line is the
## middle line of the prop, reach is how far it takes the picture with it (fully, not at all),
## move is x, y and turn at full act. spark is a spot that lights up: x, y, radius, strength.
## lean, nod and hop are what the body does at full act.
const PARTS: Dictionary = {
	"shieldbearer": {
		"eyes": Vector4(0.4785, 0.4053, 0.5986, 0.3965), "tip": Vector2(0.77, 0.6),
		"line_a": Vector4(0.75, 0.53, 0.75, 0.72), "grip_a": Vector4(0.67, 0.62, 0.09, 0.15), "move_a": Vector3(-0.035, -0.055, -0.14),
		"line_b": Vector4(0.33, 0.7, 0.33, 0.7), "grip_b": Vector4(0.35, 0.58, 0.05, 0.13), "move_b": Vector3(0.0, -0.05, 0.1),
		"spark": Vector4(0.777, 0.62, 0.06, 0.5), "spark_color": Color("#fff2c0"),
		"lean": -0.02, "nod": -0.01, "hop": 0.05,
	},
	"archer": {
		"eyes": Vector4(0.4707, 0.4062, 0.5957, 0.3965), "tip": Vector2(0.25, 0.6),
		"line_a": Vector4(0.24, 0.31, 0.28, 0.8), "grip_a": Vector4(0.25, 0.6, 0.06, 0.12), "move_a": Vector3(-0.02, -0.05, 0.2),
		"line_b": Vector4(0.65, 0.67, 0.65, 0.67), "grip_b": Vector4(0.63, 0.56, 0.05, 0.12), "move_b": Vector3(0.03, -0.05, -0.2),
		"spark": Vector4(0.0, 0.0, 0.01, 0.0), "spark_color": Color.WHITE,
		"lean": 0.035, "nod": 0.0, "hop": 0.0,
	},
	"pikeman": {
		"eyes": Vector4(0.4775, 0.3975, 0.6016, 0.3877), "tip": Vector2(0.87, 0.36),
		"line_a": Vector4(0.28, 0.78, 0.86, 0.37), "grip_a": Vector4(0.57, 0.58, 0.05, 0.12), "move_a": Vector3(0.05, -0.045, -0.1),
		"line_b": Vector4(0.0, 0.0, 0.0, 0.0), "grip_b": Vector4(0.0, 0.0, 0.0, 0.01), "move_b": Vector3.ZERO,
		"spark": Vector4(0.83, 0.38, 0.06, 0.6), "spark_color": Color.WHITE,
		"lean": 0.03, "nod": 0.0, "hop": 0.0,
	},
	"mender": {
		"eyes": Vector4(0.502, 0.4004, 0.625, 0.3906), "tip": Vector2(0.275, 0.2),
		"line_a": Vector4(0.27, 0.2, 0.34, 0.86), "grip_a": Vector4(0.31, 0.6, 0.06, 0.11), "move_a": Vector3(-0.01, -0.05, 0.08),
		"line_b": Vector4(0.79, 0.52, 0.76, 0.55), "grip_b": Vector4(0.7, 0.6, 0.06, 0.12), "move_b": Vector3(0.0, -0.05, -0.35),
		"spark": Vector4(0.275, 0.21, 0.13, 0.55), "spark_color": Color("#c8ff9a"),
		"lean": 0.02, "nod": -0.012, "hop": 0.0,
	},
	"ember_mage": {
		"eyes": Vector4(0.5029, 0.416, 0.624, 0.4072), "tip": Vector2(0.27, 0.31),
		"line_a": Vector4(0.27, 0.31, 0.34, 0.86), "grip_a": Vector4(0.3, 0.6, 0.06, 0.11), "move_a": Vector3(-0.01, -0.06, 0.1),
		"line_b": Vector4(0.79, 0.5, 0.76, 0.55), "grip_b": Vector4(0.7, 0.6, 0.06, 0.12), "move_b": Vector3(0.01, -0.05, -0.3),
		"spark": Vector4(0.27, 0.31, 0.1, 0.6), "spark_color": Color("#ffe27a"),
		"lean": -0.02, "nod": -0.01, "hop": 0.0,
	},
	"shade": {
		"eyes": Vector4(0.4854, 0.3955, 0.6104, 0.3896), "tip": Vector2(0.17, 0.53),
		"line_a": Vector4(0.18, 0.55, 0.26, 0.65), "grip_a": Vector4(0.27, 0.65, 0.06, 0.12), "move_a": Vector3(0.02, -0.04, 0.6),
		"line_b": Vector4(0.86, 0.53, 0.75, 0.65), "grip_b": Vector4(0.74, 0.65, 0.06, 0.12), "move_b": Vector3(-0.02, -0.04, -0.6),
		"twin": 1.0,
		"spark": Vector4(0.86, 0.54, 0.07, 0.7), "spark_color": Color.WHITE,
		"lean": 0.0, "nod": 0.02, "hop": -0.03,
	},
}
## Seconds of one act or one look to the side.
const ACT_TIME: float = 1.25
const BLINK_TIME: float = 0.16


## How far each part is from its rest. All zero is the picture as it was drawn.
class Pose:
	extends RefCounted
	## Sideways at the top of the head, breath from -1 to 1, act (below 0 winds up, 1 is full),
	## eyes from 0 open to 1 shut.
	var lean: float = 0.0
	var breath: float = 0.0
	var act: float = 0.0
	var blink: float = 0.0
	## Extra turn of the weapon in the hand.
	var turn: float = 0.0
	## Head sideways, head up, head turn.
	var head: Vector3 = Vector3.ZERO

	func clear() -> void:
		lean = 0.0
		breath = 0.0
		act = 0.0
		blink = 0.0
		turn = 0.0
		head = Vector3.ZERO

	func body() -> Color:
		return Color(lean, breath, act, clampf(blink, 0.0, 1.0))

	func head_color() -> Color:
		return Color(head.x, head.y, head.z, turn)


static func part(id: String, key: String, fallback: float = 0.0) -> float:
	return float((PARTS.get(id, {}) as Dictionary).get(key, fallback))


## Where a point on the weapon is after the shader bent the picture, on the unit's quad.
static func on_weapon(id: String, p: Pose, at: Vector2) -> Vector3:
	var parts: Dictionary = PARTS.get(id, {})
	if parts.is_empty():
		return Vector3(at.x - 0.5, UnitPicture.FEET - at.y, 0.0)
	var grip: Vector4 = parts["grip_a"]
	var move: Vector3 = parts["move_a"]
	var hand: Vector2 = Vector2(grip.x, grip.y)
	var q: Vector2 = hand + (at - hand).rotated(move.z * p.act + p.turn) + Vector2(move.x, move.y) * p.act
	var up: float = clampf((UnitPicture.FEET - at.y) / 0.735, 0.0, 1.0)
	return Vector3(q.x + p.lean * up * up - 0.5, UnitPicture.FEET - q.y, 0.0)


static func tip(id: String) -> Vector2:
	return (PARTS.get(id, {}) as Dictionary).get("tip", Vector2(0.5, 0.5))


## Fills p with how a unit stands at time t. seed is its place, so neighbours never move in step.
## acts fades the acts and looks out, 1 to 0, for when a battle needs the attention.
static func stand(p: Pose, t: float, seed: int, look: VisualDef, amount: float, acts: float) -> void:
	p.clear()
	if amount <= 0.0:
		return
	var off: float = float(seed) * 1.7
	var pace: float = 1.0 + 0.1 * sin(float(seed) * 2.3)
	var breath: float = t * look.breath_speed * pace + off
	var sway: float = t * look.breath_speed * 0.5 * pace + off * 1.3
	p.breath = sin(breath) * amount
	p.lean = look.idle_sway * sin(sway) * amount
	# The head follows the body a little late.
	p.head = Vector3(0.0, look.idle_nod * sin(breath - 0.7), look.idle_turn * sin(sway - 0.8)) * amount
	p.blink = blink_at(t, seed)
	var every: float = look.act_every * (0.8 + 0.5 * _part_of(float(seed) * 0.618))
	var at: float = t / every + _part_of(float(seed) * 0.377)
	var u: float = _part_of(at) * every / ACT_TIME
	if u >= 1.0 or acts <= 0.0:
		return
	if (int(at) + seed) % 2 == 0:
		p.act = act_curve(u) * acts
	else:
		# A look to one side and back.
		var side: float = 1.0 if int(at * 0.5) % 2 == 0 else -1.0
		var k: float = smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.75, 1.0, u)) * acts * amount
		p.head.x += side * look.look_aside * k
		p.head.z += side * look.look_aside * 2.0 * k


## An act over u from 0 to 1: winds up, goes to full, shakes there for a moment, settles.
static func act_curve(u: float) -> float:
	if u <= 0.0 or u >= 1.0:
		return 0.0
	var wind: float = -0.22 * sin(clampf(u / 0.18, 0.0, 1.0) * PI)
	var hold: float = smoothstep(0.16, 0.36, u) * (1.0 - smoothstep(0.72, 1.0, u))
	return wind + hold * (1.0 + 0.1 * sin(u * TAU * 4.0))


## 1 while the eyes are shut. Every other blink is a double one.
static func blink_at(t: float, seed: int) -> float:
	var every: float = 2.8 + 1.9 * _part_of(float(seed) * 0.713)
	var at: float = t / every + _part_of(float(seed) * 0.291)
	var s: float = _part_of(at) * every
	if (int(at) + seed) % 2 == 0 and s > BLINK_TIME * 1.6:
		s -= BLINK_TIME * 1.6
	return sin(s / BLINK_TIME * PI) if s < BLINK_TIME else 0.0


static func _part_of(v: float) -> float:
	return v - floorf(v)
