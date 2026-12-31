shader_type spatial;
// A unit picture on a quad that faces the camera. The light is painted into the picture, so it
// is drawn unshaded. The depth pre-pass keeps soft edges and still hides ground marks behind
// solid parts. The Compatibility renderer shades in sRGB space, so colours are used as they are.
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
// Paint look, the same numbers as Looks.PAINTS: 0 clay, 1 bright, 2 bronze.
uniform int paint = 0;
uniform vec3 bronze : source_color = vec3(0.69, 0.48, 0.27);
// Parts of this unit's picture, see UnitLife.PARTS. All in shares of the picture.
uniform vec4 eyes = vec4(-1.0);
uniform vec4 line_a = vec4(0.0);
uniform vec4 grip_a = vec4(0.0, 0.0, 0.0, 0.01);
uniform vec3 move_a = vec3(0.0);
uniform vec4 line_b = vec4(0.0);
uniform vec4 grip_b = vec4(0.0, 0.0, 0.0, 0.01);
uniform vec3 move_b = vec3(0.0);
// 1 when the second prop is a weapon that turns the other way, as two daggers do.
uniform float twin = 0.0;
// White where the picture shows a weapon that can come loose and turn in the hand. It is drawn
// by a second quad of the same mesh, in front of the body, with a gap for the hand.
uniform sampler2D weapon : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform bool loose = false;
uniform vec4 spark = vec4(0.0, 0.0, 0.01, 0.0);
uniform vec3 spark_color : source_color = vec3(1.0);
// Each unit has its own copy of the material for these. Instance uniforms would run out: the
// Compatibility renderer can address only 16 instances, and phones show garbage past that.
// Pose from UnitLife.Pose: lean, breath, act, blink; then head sideways, up and turn, and an
// extra turn of the weapon.
uniform vec4 pose = vec4(0.0);
uniform vec4 head = vec4(0.0);
// Colour and strength of a hit flash, merge glow or banner glow.
uniform vec4 glow = vec4(0.0);
// 1 is solid, 0 is gone.
uniform float solid = 1.0;

const float FEET = 0.875;
const vec2 NECK = vec2(0.52, 0.53);
const vec2 EYE = vec2(0.027, 0.031);

vec2 turned(vec2 p, vec2 centre, float a) {
	vec2 d = p - centre;
	return centre + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
}

// How much a point goes along with a prop: 1 on it, 0 out of its reach.
float held(vec2 p, vec4 line, vec4 grip) {
	vec2 d = line.zw - line.xy;
	float t = clamp(dot(p - line.xy, d) / max(dot(d, d), 0.0001), 0.0, 1.0);
	return 1.0 - smoothstep(grip.z, grip.w, distance(p, line.xy + d * t));
}

varying flat float piece;

void vertex() {
	vec2 p = UV;
	piece = UV2.x;
	if (piece > 0.5) {
		vec2 at = turned(p, grip_a.xy, move_a.z * pose.z + head.w) + move_a.xy * pose.z;
		float high = clamp((FEET - grip_a.y) / 0.735, 0.0, 1.0);
		VERTEX = loose ? vec3(at.x + pose.x * high * high - 0.5, FEET - at.y, 0.01) : vec3(0.0);
	} else {
		float up = clamp((FEET - p.y) / 0.735, 0.0, 1.0);
		float a = held(p, line_a, grip_a);
		float b = held(p, line_b, grip_b);
		vec2 q = p;
		// The chest widens and lifts what is above it.
		float chest = smoothstep(0.12, 0.32, up) * (1.0 - smoothstep(0.36, 0.52, up));
		q.x += (p.x - 0.5) * chest * pose.y * 0.045;
		q.y -= smoothstep(0.1, 0.45, up) * pose.y * 0.009;
		// The head turns around the neck. A staff beside it stays out of that.
		float skull = smoothstep(0.42, 0.56, up) * (1.0 - a);
		q = mix(q, turned(q, NECK, head.z) + vec2(head.x, -head.y), skull);
		// Props turn in the hand.
		q = mix(q, turned(q, grip_a.xy, move_a.z * pose.z + (loose ? 0.0 : head.w)) + move_a.xy * pose.z, a);
		q = mix(q, turned(q, grip_b.xy, move_b.z * pose.z - head.w * twin) + move_b.xy * pose.z, b);
		// The body bends from the ankles, so the boots stay put.
		q.x += pose.x * up * up;
		VERTEX = vec3(q.x - 0.5, FEET - q.y, 0.0);
	}
}

// Closes an eye by squeezing it flat; the skin around it takes the free room.
vec2 blinked(vec2 uv, vec2 eye) {
	vec2 d = uv - eye;
	if (abs(d.x) > EYE.x || abs(d.y) > EYE.y) {
		return uv;
	}
	float shut = pose.w * (1.0 - smoothstep(EYE.x * 0.8, EYE.x, abs(d.x)));
	float y = sign(d.y) * min(abs(d.y) / max(1.0 - shut, 0.14), EYE.y);
	return vec2(uv.x, eye.y + y);
}

void fragment() {
	vec2 uv = UV;
	if (pose.w > 0.01) {
		uv = blinked(blinked(uv, eyes.xy), eyes.zw);
	}
	// The gradient of the plain UV: a squeezed eye would jump to a blurred mip level.
	vec4 c = textureGrad(picture, uv, dFdx(UV), dFdy(UV));
	float lit = spark.w * max(pose.z, 0.0) * (1.0 - smoothstep(0.0, spark.z, distance(UV, spark.xy)));
	c.rgb = mix(c.rgb, spark_color, clamp(lit, 0.0, 0.9));
	float grey = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	if (paint == 1) {
		c.rgb = clamp(mix(vec3(grey), c.rgb, 1.25) * 1.06, 0.0, 1.0);
	} else if (paint == 2) {
		c.rgb = mix(c.rgb, bronze * (0.35 + 1.3 * grey), 0.72);
	}
	ALBEDO = mix(c.rgb, glow.rgb, glow.a * 0.6);
	if (loose) {
		float w = texture(weapon, UV).r;
		c.a *= piece > 0.5 ? w : 1.0 - w;
	}
	ALPHA = c.a * solid;
}
