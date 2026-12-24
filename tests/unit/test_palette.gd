extends GutTest
## Role and banner colours have to stay apart for players with colour-blindness as well.
## Vision is simulated with the Machado et al. matrices at full strength, distance is CIE76.

const NORMAL: Array = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
const DEUTAN: Array = [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
const PROTAN: Array = [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]
const TRITAN: Array = [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]]
const XYZ: Array = [[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]]
const MIN_DISTANCE: float = 15.0

var war: WarDef = load("res://data/war.tres")


func _mul(m: Array, v: Vector3) -> Vector3:
	var out: Vector3 = Vector3.ZERO
	for i: int in 3:
		out[i] = float(m[i][0]) * v.x + float(m[i][1]) * v.y + float(m[i][2]) * v.z
	return out


func _lab(c: Color, vision: Array) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var seen: Vector3 = _mul(vision, Vector3(l.r, l.g, l.b)).clamp(Vector3.ZERO, Vector3.ONE)
	var t: Vector3 = _mul(XYZ, seen) / Vector3(0.9505, 1.0, 1.089)
	for i: int in 3:
		t[i] = pow(t[i], 1.0 / 3.0) if t[i] > 0.008856 else 7.787 * t[i] + 16.0 / 116.0
	return Vector3(116.0 * t.y - 16.0, 500.0 * (t.x - t.y), 200.0 * (t.y - t.z))


func _check(colours: Dictionary) -> void:
	var visions: Dictionary = {"normal": NORMAL, "deutan": DEUTAN, "protan": PROTAN, "tritan": TRITAN}
	var ids: Array = colours.keys()
	for v: String in visions:
		for a: int in ids.size():
			for b: int in range(a + 1, ids.size()):
				var d: float = _lab(colours[ids[a]], visions[v]).distance_to(_lab(colours[ids[b]], visions[v]))
				assert_gt(d, MIN_DISTANCE, "%s: %s and %s" % [v, ids[a], ids[b]])


func test_unit_colours_stay_apart() -> void:
	var colours: Dictionary = {}
	for u: UnitDef in war.units:
		colours[u.id] = u.colour
	_check(colours)


## Two banners may share a role colour, but then their weave has to differ.
func test_banner_colours_or_weaves_differ() -> void:
	var weaves: Dictionary = {}
	var colours: Dictionary = {}
	for b: BannerDef in war.banners:
		assert_true(BannerArt.WEAVES.has(b.id), b.id)
		weaves[BannerArt.WEAVES.get(b.id, "")] = true
		colours[b.id] = b.colour
	assert_eq(weaves.size(), war.banners.size())
	_check(colours)


func test_emblems_stand_out() -> void:
	for u: UnitDef in war.units:
		assert_gt(Ui.contrast(UnitArt.ink_on(u.colour), u.colour), 3.0, u.id)
	for b: BannerDef in war.banners:
		assert_gt(Ui.contrast(UnitArt.ink_on(b.colour), b.colour), 3.0, b.id)
