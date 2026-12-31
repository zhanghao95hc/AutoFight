shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;

uniform sampler2D atlas : source_color,filter_nearest,repeat_disable;
uniform float beat;
varying flat vec4 stamp;
void vertex(){
	stamp=INSTANCE_CUSTOM;
	vec4 foot=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	vec2 offset=(VERTEX.xy+vec2(0.,.4453125))*stamp.y;
	POSITION=PROJECTION_MATRIX*(foot+vec4(offset,.004,0.));
}
void fragment(){
	vec2 frame=vec2(mod(floor(beat+stamp.w),4.),stamp.x);
	vec4 px=texture(atlas,(frame+clamp(UV,vec2(.001),vec2(.999)))/vec2(4.,20.));
	if(px.a<.5)discard;
	ALBEDO=px.rgb*stamp.z+vec3(.005,.009,.018)*(1.-stamp.z);
}
