shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D atlas:source_color,filter_nearest,repeat_disable;
uniform sampler2D skills:source_color,filter_nearest,repeat_disable;
uniform vec2 sheet_rows;
uniform float skill_frames;
varying flat vec4 effect;
void vertex(){effect=INSTANCE_CUSTOM;}
void fragment(){
	bool special=effect.x>=sheet_rows.x;
	float cols=special?skill_frames:6.;
	float rows=special?sheet_rows.y:sheet_rows.x;
	vec2 cell=vec2(floor(clamp(effect.z,0.,.999)*cols),floor(effect.x+.5)-(special?sheet_rows.x:0.));
	vec2 coord=(cell+clamp(UV,vec2(.002),vec2(.998)))/vec2(cols,rows);
	vec4 paint=special?texture(skills,coord):texture(atlas,coord);
	if (paint.a<.008) discard;
	paint.rgb*=COLOR.rgb;
	// Preserve light cores, shift the secondary tones for hostile attacks.
	vec3 danger=effect.w>1.5?vec3(1.,.65,.07):vec3(1.,.18,.06);
	float tint=effect.w<.5?0.:.39*(1.-min(paint.g,paint.b));
	if(special)tint*=smoothstep(.045,.24,max(paint.r,max(paint.g,paint.b)));
	// Keep the painted shadows and translucent tips, even on a bright board.
	vec3 ink=mix(paint.rgb,danger,tint);
	ALBEDO=ink*(special?1.17:1.24);
	ALPHA=paint.a*clamp(effect.y*(special?1.04:1.08),0.,.98);
}
