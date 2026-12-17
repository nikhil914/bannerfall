extends Node
## Short synthesised tones and haptic pulses. Both respect the saved settings.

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
## The same tone never restarts sooner than this.
const MIN_GAP_MS: int = 60
const HAPTIC_MS: int = 25

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last_ms: Dictionary = {}


func _ready() -> void:
	for key: String in TONES:
		var t: Array = TONES[key]
		_streams[key] = _make_tone(float(t[0]), float(t[1]), float(t[2]))
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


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
	p.pitch_scale = pitch
	p.play()


func buzz(ms: int = HAPTIC_MS) -> void:
	if Save.haptics_on():
		Input.vibrate_handheld(ms)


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
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav
