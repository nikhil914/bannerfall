class_name Quality
extends RefCounted
## Graphics levels. The Graphics setting is Auto (0), High (1), Balanced (2), Saver (3) or
## Simple board (4, the flat 2D field). Auto starts at High and QualityWatch steps it down.

enum Level { AUTO, HIGH, BALANCED, SAVER, SIMPLE }

const NAMES_KEY: String = "graphics"
const AUTO_KEY: String = "graphics_auto"

## shadows: real sun shadow; msaa: 2x; scale: 3D render scale; particles: share of the
## effect budget; idle: slow ambient motion; fog: depth fog; glow: orb glow.
const PARAMS: Dictionary = {
	Level.HIGH: {"shadows": true, "msaa": true, "scale": 1.0, "particles": 1.0, "idle": true, "fog": true, "glow": false},
	Level.BALANCED: {"shadows": false, "msaa": true, "scale": 0.85, "particles": 0.7, "idle": true, "fog": false, "glow": false},
	Level.SAVER: {"shadows": false, "msaa": false, "scale": 0.7, "particles": 0.4, "idle": false, "fog": false, "glow": false},
}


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


static func params(level: int) -> Dictionary:
	return PARAMS.get(clampi(level, Level.HIGH, Level.SAVER), PARAMS[Level.HIGH])
