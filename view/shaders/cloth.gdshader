shader_type spatial;
// Waving banner cloth, coloured by its vertices. pulse lights it up when a banner is raised.
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

uniform float amp = 0.05;
uniform float speed = 2.6;
instance uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform vec3 pulse_color : source_color = vec3(1.0, 0.8, 0.3);

varying vec3 tint;
varying float fold;

void vertex() {
	float w = clamp(UV.x, 0.0, 1.0);
	float t = TIME * speed;
	fold = sin(t + VERTEX.x * 10.0 + VERTEX.y * 4.0) * w;
	VERTEX.z += fold * amp;
	VERTEX.y += sin(t * 0.7 + VERTEX.x * 6.0) * amp * 0.4 * w;
	tint = COLOR.rgb;
}

void fragment() {
	vec3 col = tint * (1.0 + fold * min(amp * 3.0, 0.2));
	ALBEDO = mix(col, pulse_color, pulse * 0.4);
	ROUGHNESS = 1.0;
	EMISSION = col * 0.5 + pulse_color * pulse * 0.35;
}
