extends Node
## Short synthesised tones and haptic patterns. Both respect the saved settings.
## Each tone is a soft click layered on a body tone. Repeats vary pitch by about 3%.

const MIX_RATE: int = 22050
const VOLUME_DB: float = -10.0
const PLAYERS: int = 8
## name: [start Hz, end Hz, seconds]
const TONES: Dictionary = {
	"tap": [720.0, 640.0, 0.05],
	"good": [520.0, 880.0, 0.12],
	"bad": [220.0, 140.0, 0.18],
	"win": [440.0, 1320.0, 0.45],
	"lose": [330.0, 110.0, 0.5],
	"coin": [990.0, 1480.0, 0.08],
	"place": [520.0, 430.0, 0.06],
	"bonk": [190.0, 150.0, 0.12],
	"sheet": [480.0, 560.0, 0.06],
	"hit": [320.0, 170.0, 0.06],
	"heal": [620.0, 930.0, 0.12],
	"fall": [260.0, 90.0, 0.3],
	"merge": [660.0, 1760.0, 0.3],
	"horn": [196.0, 262.0, 0.4],
	"banner": [440.0, 700.0, 0.25],
	"tear": [420.0, 110.0, 0.4],
}
## Weapon sounds made of filtered noise over a body tone:
## [filter start 0..1, filter end 0..1, body start Hz, body end Hz, body share, seconds].
const NOISES: Dictionary = {
	"bash": [0.5, 0.05, 210.0, 90.0, 0.6, 0.16],
	"thrust": [0.1, 0.6, 300.0, 200.0, 0.1, 0.11],
	"bow": [0.7, 0.15, 240.0, 130.0, 0.45, 0.13],
	"cut": [0.25, 0.9, 1900.0, 1300.0, 0.08, 0.1],
	"cast": [0.05, 0.4, 180.0, 420.0, 0.2, 0.2],
	"blast": [0.4, 0.02, 120.0, 45.0, 0.5, 0.36],
	"vanish": [0.5, 0.05, 500.0, 160.0, 0.15, 0.16],
}
## The same tone never restarts sooner than this.
const MIN_GAP_MS: int = 60
const HAPTIC_MS: int = 25
## Named haptic patterns: [pulse ms, amplitude 0..1, pulses, gap ms]. No pulse is over 30 ms.
const HAPTICS: Dictionary = {
	"tick": [12, 0.35, 1, 0],
	"select": [15, 0.5, 1, 0],
	"thud": [25, 0.8, 1, 0],
	"success": [12, 0.5, 3, 70],
	"error": [20, 0.7, 2, 90],
}
const MAX_PULSE_MS: int = 30

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last_ms: Dictionary = {}


func _ready() -> void:
	for key: String in TONES:
		var t: Array = TONES[key]
		_streams[key] = _make_tone(float(t[0]), float(t[1]), float(t[2]))
	for key: String in NOISES:
		_streams[key] = _make_noise(NOISES[key])
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


## Plays a tone. pitch 1.0 gets a small random spread so repeats do not sound identical.
func play(name: String, pitch: float = 1.0) -> void:
	if not Save.sound_on() or not _streams.has(name):
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last_ms.get(name, -MIN_GAP_MS)) < MIN_GAP_MS:
		return
	_last_ms[name] = now
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch * randf_range(0.97, 1.03) if is_equal_approx(pitch, 1.0) else pitch
	p.play()


## Pitch for step n of a chain: one semitone per step, capped at an octave.
static func chain_pitch(step: int) -> float:
	return pow(2.0, float(clampi(step, 0, 12)) / 12.0)


## Plays a named haptic pattern: tick, select, thud, success or error.
func haptic(name: String) -> void:
	if not Save.haptics_on() or not HAPTICS.has(name):
		return
	var h: Array = HAPTICS[name]
	var ms: int = mini(int(h[0]), MAX_PULSE_MS)
	var amp: float = float(h[1])
	Input.vibrate_handheld(ms, amp)
	for k: int in range(1, int(h[2])):
		get_tree().create_timer(float(int(h[3]) * k) / 1000.0, true, false, true).timeout.connect(func() -> void:
			if Save.haptics_on():
				Input.vibrate_handheld(ms, amp))


func buzz(ms: int = HAPTIC_MS) -> void:
	if Save.haptics_on():
		Input.vibrate_handheld(mini(ms, MAX_PULSE_MS))


func _make_noise(def: Array) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * float(def[5]))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var phase: float = 0.0
	var low: float = 0.0
	for i: int in count:
		var k: float = float(i) / float(count)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), lerpf(float(def[0]), float(def[1]), k))
		phase += TAU * lerpf(float(def[2]), float(def[3]), k) / MIX_RATE
		var env: float = minf(1.0, k * 30.0) * pow(1.0 - k, 1.6)
		var s: float = (low * (1.0 - float(def[4])) * 1.3 + sin(phase) * float(def[4])) * env
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
	return _wav(bytes)


func _make_tone(from_hz: float, to_hz: float, seconds: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * seconds)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in count:
		var k: float = float(i) / float(count)
		var hz: float = lerpf(from_hz, to_hz, k)
		phase += TAU * hz / MIX_RATE
		var env: float = minf(1.0, k * 40.0) * (1.0 - k)
		var s: float = (sin(phase) * 0.7 + signf(sin(phase)) * 0.15) * env
		# Soft transient: a few milliseconds of noise at the start.
		var t_ms: float = float(i) / MIX_RATE * 1000.0
		if t_ms < 8.0:
			s += randf_range(-1.0, 1.0) * 0.22 * (1.0 - t_ms / 8.0)
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	return _wav(bytes)


static func _wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav
