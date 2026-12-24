class_name ClayKit
extends RefCounted
## Materials for the clay look, built from the numbers in data/visuals.tres. Every 3D view
## takes its clay, tabletop and cloth from here, so new units match without extra work.

const CLAY: Shader = preload("res://view/shaders/clay.gdshader")
const CLOTH: Shader = preload("res://view/shaders/cloth.gdshader")
## Direction the key light travels: from the upper left, towards the back of the field.
const KEY_DIR: Vector3 = Vector3(0.5, -0.78, -0.38)


static func clay(rim: float) -> ShaderMaterial:
	var v: VisualDef = Quality.visuals()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = CLAY
	m.set_shader_parameter("roughness", v.roughness)
	m.set_shader_parameter("wrap", v.wrap)
	m.set_shader_parameter("fill_sky", v.fill_sky)
	m.set_shader_parameter("fill_ground", v.fill_ground)
	m.set_shader_parameter("fill_energy", v.fill_energy)
	m.set_shader_parameter("rim_color", v.rim_color)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("edge_darken", v.edge_darken)
	m.set_shader_parameter("color_variation", v.color_variation)
	return m


## Fully matte clay for the board. The table fades to edge towards half, in world units.
static func ground(edge: Color, half: Vector2) -> ShaderMaterial:
	var m: ShaderMaterial = clay(0.0)
	m.set_shader_parameter("roughness", Quality.visuals().ground_roughness)
	m.set_shader_parameter("edge_darken", 0.0)
	m.set_shader_parameter("edge_fade", 1.0)
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("edge_half", half)
	return m


static func cloth(amp: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = CLOTH
	m.set_shader_parameter("amp", amp)
	return m


static func key_light(shadows: bool) -> DirectionalLight3D:
	var v: VisualDef = Quality.visuals()
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.basis = Basis.looking_at(KEY_DIR.normalized(), Vector3.UP)
	sun.light_color = v.key_color
	sun.light_specular = 1.0
	sun.shadow_opacity = v.shadow_opacity
	sun.shadow_blur = 2.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	set_shadows(sun, shadows)
	return sun


static func set_shadows(sun: DirectionalLight3D, on: bool) -> void:
	var v: VisualDef = Quality.visuals()
	sun.shadow_enabled = on
	sun.light_energy = v.key_energy_shadow if on else v.key_energy_plain
