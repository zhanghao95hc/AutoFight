shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D atlas:source_color,filter_nearest,repeat_disable;
varying flat vec4 effect;
void vertex(){effect=INSTANCE_CUSTOM;}
void fragment(){
	vec2 cell=vec2(floor(clamp(effect.z,0.,.999)*6.),floor(effect.x+.5));
	vec4 paint=texture(atlas,(cell+clamp(UV,vec2(.002),vec2(.998)))/vec2(6.,26.));
	if (paint.a<.5) discard;
	// Preserve light cores, shift the secondary tones for hostile attacks.
	vec3 danger=effect.w>1.5?vec3(1.,.65,.07):vec3(1.,.18,.06);
	float tint=effect.w<.5?0.:.45*(1.-min(paint.g,paint.b));
	ALBEDO=mix(paint.rgb,danger,tint)*1.55;
	ALPHA=clamp(effect.y*1.15,0.,.97);
}
