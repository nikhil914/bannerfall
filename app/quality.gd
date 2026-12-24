class_name Quality
extends RefCounted
## Graphics levels. The Graphics setting is Auto (0), High (1), Medium (2), Low (3) or
## Simple board (4, the flat 2D field). Auto starts at High and QualityWatch steps it down.

enum Level { AUTO, HIGH, BALANCED, SAVER, SIMPLE }

const NAMES_KEY: String = "graphics"
const AUTO_KEY: String = "graphics_auto"

const VISUALS_PATH: String = "res://data/visuals.tres"

static var _visuals: VisualDef


static func setting() -> int:
	return clampi(int(Save.get_value(NAMES_KEY, Level.AUTO)), Level.AUTO, Level.SIMPLE)


## The level in use: High, Balanced, Saver or Simple.
static func effective() -> int:
	return resolve(setting(), int(Save.get_value(AUTO_KEY, Level.HIGH)))


static func resolve(choice: int, auto_level: int) -> int:
	if choice == Level.AUTO:
		return clampi(auto_level, Level.HIGH, Level.SAVER)
	return clampi(choice, Level.HIGH, Level.SIMPLE)


static func simple_board() -> bool:
	return effective() == Level.SIMPLE


static func visuals() -> VisualDef:
	if _visuals == null:
		_visuals = load(VISUALS_PATH)
	return _visuals


## shadows: real sun shadow; msaa: 2x; scale: 3D render scale; particles: share of the effect
## budget; idle: strength of breathing and waving; rim: clay rim light.
static func params(level: int) -> Dictionary:
	var v: VisualDef = visuals()
	var i: int = clampi(level, Level.HIGH, Level.SAVER) - Level.HIGH
	return {
		"shadows": v.shadows[i], "msaa": v.msaa[i], "scale": v.render_scale[i],
		"particles": v.particles[i], "idle": v.idle[i], "rim": v.rim[i],
	}
