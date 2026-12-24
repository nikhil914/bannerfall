shader_type spatial;
// Matte clay for figures and the tabletop. No textures: colour comes from the vertices, volume
// from one wrapped key light, a sky and ground fill, and a rim on edges that face up.
// The Compatibility renderer shades in sRGB space, so colours are used as they are.
render_mode ambient_light_disabled;

uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float wrap : hint_range(0.0, 1.0) = 0.35;
uniform vec3 fill_sky : source_color = vec3(0.75, 0.82, 1.0);
uniform vec3 fill_ground : source_color = vec3(0.55, 0.42, 0.36);
uniform float fill_energy = 0.5;
uniform vec3 rim_color : source_color = vec3(1.0, 0.96, 0.88);
uniform float rim_strength = 0.35;
uniform float edge_darken : hint_range(0.0, 1.0) = 0.3;
uniform float color_variation : hint_range(0.0, 0.3) = 0.04;
// Tabletop only: colour fades to edge_color away from the middle of the board.
uniform float edge_fade : hint_range(0.0, 1.0) = 0.0;
uniform vec3 edge_color : source_color = vec3(0.0);
uniform vec2 edge_half = vec2(4.0);
// Colour and strength of a hit flash, merge glow or banner glow on one figure.
instance uniform vec4 glow = vec4(0.0);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 tint;
varying float grain;
// Light of its own, for the mage's orb.
varying float self_light;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tint = COLOR.rgb;
	self_light = UV.y;
	grain = sin(VERTEX.x * 9.0 + VERTEX.z * 5.0) * sin(VERTEX.y * 11.0 + VERTEX.z * 7.0);
}

void fragment() {
	vec3 col = tint * (1.0 + color_variation * grain);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = 1.0 - facing;
	col *= 1.0 - edge_darken * smoothstep(0.5, 1.0, edge);
	float up = world_normal.y * 0.5 + 0.5;
	float inside = 1.0;
	if (edge_fade > 0.0) {
		vec2 q = abs(world_pos.xz) / edge_half;
		// Rounded square falloff, so no corner shows.
		float away = pow(pow(q.x, 4.0) + pow(q.y, 4.0), 0.25);
		inside = 1.0 - edge_fade * smoothstep(0.65, 1.0, away) * step(world_pos.y, -0.4);
	}
	col = mix(col, glow.rgb, glow.a * 0.65);
	ALBEDO = col * inside;
	ROUGHNESS = roughness;
	SPECULAR = 0.0;
	vec3 fill = mix(fill_ground, fill_sky, up) * fill_energy;
	float rim = edge * edge * edge * rim_strength * up;
	EMISSION = (col * fill + rim * rim_color * (0.25 + col)) * inside
			+ edge_color * (1.0 - inside)
			+ col * self_light + glow.rgb * glow.a * 0.45;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	// A broad, weak sheen; it disappears as roughness goes to one.
	float h = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	SPECULAR_LIGHT += pow(h, mix(48.0, 5.0, roughness)) * (1.0 - roughness) * 0.5 * d * ATTENUATION * LIGHT_COLOR / PI;
}
