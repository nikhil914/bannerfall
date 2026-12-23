shader_type spatial;
// A unit picture on a quad that faces the camera. The light is painted into the picture, so it
// is drawn unshaded. The depth pre-pass keeps soft edges and still hides ground marks behind
// solid parts. The Compatibility renderer shades in sRGB space, so colours are used as they are.
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
// Paint look, the same numbers as Looks.PAINTS: 0 clay, 1 bright, 2 bronze.
uniform int paint = 0;
uniform vec3 bronze : source_color = vec3(0.69, 0.48, 0.27);
// Colour and strength of a hit flash, merge glow or banner glow.
instance uniform vec4 glow = vec4(0.0);
// 1 is solid, 0 is gone.
instance uniform float solid = 1.0;

void fragment() {
	vec4 c = texture(picture, UV);
	float grey = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	if (paint == 1) {
		c.rgb = clamp(mix(vec3(grey), c.rgb, 1.25) * 1.06, 0.0, 1.0);
	} else if (paint == 2) {
		c.rgb = mix(c.rgb, bronze * (0.35 + 1.3 * grey), 0.72);
	}
	ALBEDO = mix(c.rgb, glow.rgb, glow.a * 0.6);
	ALPHA = c.a * solid;
}
