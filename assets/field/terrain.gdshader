shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 ground;
void vertex() { ground=VERTEX.xz; }
void fragment() {
	float index=floor(UV2.x+.5);
	vec2 offset=vec2(mod(index,3.),floor(index/3.));
	// Mirrored sampling gives continuity across cells without an atlas seam.
	vec2 uv=abs(fract((ground+vec2(.2,.7))/vec2(6.4,5.4))*2.-1.);
	vec3 tex=texture(atlas,(offset+mix(vec2(.026),vec2(.974),uv))/vec2(3.,2.)).rgb;
	float gray=dot(tex,vec3(.24,.65,.11));
	vec3 pigment=mix(vec3(gray),tex,.66);
	vec3 base=mix(COLOR.rgb,pigment,.61);
	vec2 edge=min(UV,1.-UV);
	float joint=min(edge.x,edge.y);
	float bevel=smoothstep(.0,.035,joint);
	float light=1.+.22*(1.-smoothstep(.0,.037,edge.y));
	float inset=smoothstep(.01,.12,joint);
	ALBEDO=base*(.62+.26*bevel+.12*inset)*light*UV2.y;
	ROUGHNESS=1.;
}
