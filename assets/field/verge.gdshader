shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 district;
uniform vec2 shift;
varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	// World-anchored, 32 texels per cell. Mirror at the far edges for wide
	// windows and rotated cameras. Stay inside one 768 x 512 illustration.
	vec2 size = vec2(textureSize(atlas, 0)) * .5;
	vec2 texel = floor(ground * 32.) + shift + .5;
	vec2 uv = 1. - abs(mod(texel / size + .5, 2.) - 1.);
	vec2 safe_uv = (2. + uv * (size - 4.)) / size;
	vec3 ground_color = texture(atlas, (district + safe_uv) * .5).rgb;

	// A cool contact shadow separates the brass trim from the scenery.
	vec2 outside = abs(ground) - vec2(5., 4.);
	float edge = length(max(outside, vec2(0.)));
	float shade = smoothstep(.07, .75, edge) * (1. - .76 * smoothstep(1.8, 6., edge));
	vec2 lamp = (abs(ground) - vec2(5.47, 1.42)) * vec2(1.55, 1.4);
	float light = max(0., 1. - dot(lamp, lamp));
	float exposure = district.y > .5 ? .50 : .36;
	ALBEDO = vec3(.006, .010, .020) + ground_color * exposure * (.14 + .86 * shade)
		+ vec3(.060, .024, .006) * light * light;
}
