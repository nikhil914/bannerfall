extends SceneTree
## Writes res://data/war.tres and res://data/visuals.tres.
## Run: godot --headless --path . -s res://tools/make_data.gd [visuals]
## With visuals only the look and feel numbers are written.

const R: Dictionary = {
	"tank": UnitDef.Role.TANK, "ranged": UnitDef.Role.RANGED, "splash": UnitDef.Role.SPLASH,
	"healer": UnitDef.Role.HEALER, "assassin": UnitDef.Role.ASSASSIN, "pierce": UnitDef.Role.PIERCE,
}

## id, title, role, colour, cost, hp, attack, reach, cooldown, min_round, front
## Colours stay apart for colour-blind players too; tests/unit/test_palette.gd checks it.
const UNITS: Array = [
	["shieldbearer", "Shieldbearer", "tank", "#5aa9f0", 3, 230.0, 11.0, 1, 1.0, 1, true],
	["archer", "Archer", "ranged", "#1c8f63", 3, 90.0, 16.0, 3, 1.0, 1, false],
	["pikeman", "Pikeman", "pierce", "#f7c53f", 3, 140.0, 15.0, 2, 1.1, 1, true],
	["mender", "Mender", "healer", "#f1ece0", 4, 95.0, 15.0, 3, 1.4, 2, false],
	["ember_mage", "Ember Mage", "splash", "#e5562b", 4, 80.0, 21.0, 3, 1.6, 3, false],
	["shade", "Shade", "assassin", "#7a3fb8", 4, 110.0, 26.0, 3, 1.2, 4, true],
]

## id, title, text, colour, roles, hp, attack, reach, speed
const BANNERS: Array = [
	["iron_wall", "Iron Wall", "Shieldbearers and Pikemen +25% health", "#5aa9f0", ["tank", "pierce"], 1.25, 1.0, 0, 1.0],
	["eagle_eye", "Eagle Eye", "Archers and Ember Mages +20% attack", "#1c8f63", ["ranged", "splash"], 1.0, 1.2, 0, 1.0],
	["quick_step", "Quick Step", "Shades and Pikemen act 25% faster", "#7a3fb8", ["assassin", "pierce"], 1.0, 1.0, 0, 1.25],
	["kind_hearts", "Kind Hearts", "Menders heal 50% more and have +20% health", "#f1ece0", ["healer"], 1.2, 1.5, 0, 1.0],
	["war_drums", "War Drums", "Everyone +10% attack", "#ef9ac0", ["tank", "ranged", "splash", "healer", "assassin", "pierce"], 1.0, 1.1, 0, 1.0],
	["long_pikes", "Long Pikes", "Pikemen reach one row further and +10% attack", "#f7c53f", ["pierce"], 1.0, 1.1, 1, 1.0],
]


## Look and feel of the 3D field (see VisualDef). Fields left out keep their defaults.
const VISUALS: Dictionary = {
	"roughness": 0.88, "ground_roughness": 1.0, "wrap": 0.35,
	"rim_color": "#fff4e0", "edge_darken": 0.35, "color_variation": 0.04,
	"key_color": "#fff0d8", "key_energy_shadow": 0.74, "key_energy_plain": 1.42,
	"fill_sky": "#c3d4ff", "fill_ground": "#8a6f66", "fill_energy": 0.42,
	"shadow_opacity": 0.6, "contact_shadow": 0.5,
	"merge_time": 0.42, "merge_squash": 0.3, "merge_glow": 1.0,
	"hit_flash": 0.4, "hit_squash": 0.1, "rally_time": 0.9, "idle_amount": 0.018,
}


func _init() -> void:
	var v: VisualDef = VisualDef.new()
	for key: String in VISUALS:
		var value: Variant = VISUALS[key]
		v.set(key, Color(str(value)) if value is String else value)
	print("visuals err %d" % ResourceSaver.save(v, "res://data/visuals.tres"))
	if OS.get_cmdline_user_args().has("visuals"):
		quit()
		return
	var war: WarDef = WarDef.new()
	war.budgets = PackedInt32Array([8, 19, 30, 42, 55, 68, 81, 94, 108, 122])
	for u: Array in UNITS:
		var d: UnitDef = UnitDef.new()
		d.id = u[0]
		d.title = u[1]
		d.role = R[u[2]]
		d.colour = Color(u[3])
		d.cost = u[4]
		d.hp = u[5]
		d.attack = u[6]
		d.reach = u[7]
		d.cooldown = u[8]
		d.min_round = u[9]
		d.front = u[10]
		war.units.append(d)
	for b: Array in BANNERS:
		var d: BannerDef = BannerDef.new()
		d.id = b[0]
		d.title = b[1]
		d.text = b[2]
		d.colour = Color(b[3])
		var roles: PackedInt32Array = PackedInt32Array()
		for r: String in b[4]:
			roles.append(R[r])
		d.roles = roles
		d.hp_mult = b[5]
		d.attack_mult = b[6]
		d.reach_bonus = b[7]
		d.speed_mult = b[8]
		war.banners.append(d)
	print("err %d" % ResourceSaver.save(war, "res://data/war.tres"))
	quit()
