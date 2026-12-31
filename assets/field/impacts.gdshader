shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D atlas:source_color,filter_nearest,repeat_disable;
uniform sampler2D skills:source_color,filter_nearest,repeat_disable;
uniform vec2 sheet_rows;
varying flat vec4 effect;
void vertex(){effect=INSTANCE_CUSTOM;}
void fragment(){
	bool special=effect.x>=sheet_rows.x;
	float cols=special?10.:6.;
	float rows=special?sheet_rows.y:sheet_rows.x;
	vec2 cell=vec2(floor(clamp(effect.z,0.,.999)*cols),floor(effect.x+.5)-(special?sheet_rows.x:0.));
	vec2 coord=(cell+clamp(UV,vec2(.002),vec2(.998)))/vec2(cols,rows);
	vec4 paint=special?texture(skills,coord):texture(atlas,coord);
	if (paint.a<.5) discard;
	// Preserve light cores, shift the secondary tones for hostile attacks.
	vec3 danger=effect.w>1.5?vec3(1.,.65,.07):vec3(1.,.18,.06);
	float tint=effect.w<.5?0.:.45*(1.-min(paint.g,paint.b));
	if(special)tint*=smoothstep(.045,.24,max(paint.r,max(paint.g,paint.b)));
	ALBEDO=mix(paint.rgb,danger,tint)*1.55;
	ALPHA=clamp(effect.y*1.15,0.,.97);
}
