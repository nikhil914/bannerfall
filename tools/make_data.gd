extends SceneTree
## Writes res://data/war.tres. Run: godot --headless --path apps/bannerfall -s res://tools/make_data.gd

const R: Dictionary = {
	"tank": UnitDef.Role.TANK, "ranged": UnitDef.Role.RANGED, "splash": UnitDef.Role.SPLASH,
	"healer": UnitDef.Role.HEALER, "assassin": UnitDef.Role.ASSASSIN, "pierce": UnitDef.Role.PIERCE,
}

## id, title, role, colour, cost, hp, attack, reach, cooldown, min_round, front
const UNITS: Array = [
	["shieldbearer", "Shieldbearer", "tank", "#7fa7d9", 3, 230.0, 11.0, 1, 1.0, 1, true],
	["archer", "Archer", "ranged", "#8bc34a", 3, 90.0, 16.0, 3, 1.0, 1, false],
	["pikeman", "Pikeman", "pierce", "#e0a050", 3, 140.0, 15.0, 2, 1.1, 1, true],
	["mender", "Mender", "healer", "#f2f2f2", 4, 95.0, 15.0, 3, 1.4, 2, false],
	["ember_mage", "Ember Mage", "splash", "#ff7043", 4, 80.0, 21.0, 3, 1.6, 3, false],
	["shade", "Shade", "assassin", "#9c6ade", 4, 110.0, 26.0, 3, 1.2, 4, true],
]

## id, title, text, colour, roles, hp, attack, reach, speed
const BANNERS: Array = [
	["iron_wall", "Iron Wall", "Shieldbearers and Pikemen +25% health", "#7fa7d9", ["tank", "pierce"], 1.25, 1.0, 0, 1.0],
	["eagle_eye", "Eagle Eye", "Archers and Ember Mages +20% attack", "#8bc34a", ["ranged", "splash"], 1.0, 1.2, 0, 1.0],
	["quick_step", "Quick Step", "Shades and Pikemen act 25% faster", "#9c6ade", ["assassin", "pierce"], 1.0, 1.0, 0, 1.25],
	["kind_hearts", "Kind Hearts", "Menders heal 50% more and have +20% health", "#f2f2f2", ["healer"], 1.2, 1.5, 0, 1.0],
	["war_drums", "War Drums", "Everyone +10% attack", "#e57373", ["tank", "ranged", "splash", "healer", "assassin", "pierce"], 1.0, 1.1, 0, 1.0],
	["long_pikes", "Long Pikes", "Pikemen reach one row further and +10% attack", "#e0a050", ["pierce"], 1.0, 1.1, 1, 1.0],
]


func _init() -> void:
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
