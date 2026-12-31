shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;

uniform sampler2D atlas : source_color,filter_nearest,repeat_disable;
uniform sampler2D landmarks : source_color,filter_nearest,repeat_disable;
uniform float beat;
varying flat vec4 stamp;
void vertex(){
	stamp=INSTANCE_CUSTOM;
	vec4 foot=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	vec2 offset=(VERTEX.xy+vec2(0.,.4453125))*stamp.y;
	POSITION=PROJECTION_MATRIX*(foot+vec4(offset,.004,0.));
}
void fragment(){
	vec4 px;
	if (stamp.x >= 20.) {
		float id = stamp.x - 20.;
		float row = floor(id / 3.);
		// The three root lines in the 1254-square sheet are unevenly spaced.
		float start = row < .5 ? 0. : (row < 1.5 ? 401. : 835.);
		float end = row < .5 ? 400. : (row < 1.5 ? 830. : 1254.);
		vec2 uv = (floor(clamp(UV,0.,.999)*96.) + .5) / 96.;
		vec2 point = vec2(mod(id,3.)*418. + uv.x*418.,mix(start,end,uv.y));
		px = texture(landmarks,point / 1254.);
	} else {
		vec2 frame=vec2(mod(floor(beat+stamp.w),4.),stamp.x);
		px=texture(atlas,(frame+clamp(UV,vec2(.001),vec2(.999)))/vec2(4.,20.));
	}
	if(px.a<.5)discard;
	ALBEDO=px.rgb*stamp.z+vec3(.005,.009,.018)*(1.-stamp.z);
}
