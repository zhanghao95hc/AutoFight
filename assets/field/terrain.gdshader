shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
void fragment(){
	float index=floor(UV2.x+.5);
	vec2 offset=vec2(mod(index,3.),floor(index/3.));
	vec2 texel=floor(clamp(UV,vec2(.0),vec2(.999))*32.)+.5;
	vec3 tile=texture(atlas,(offset+texel/32.)/3.).rgb;
	float edge=min(min(texel.x,32.-texel.x),min(texel.y,32.-texel.y));
	vec3 base=mix(tile,COLOR.rgb,index>5.5?.06:.23);
	ALBEDO=base*(edge<1.?.79:1.)*UV2.y;
	ROUGHNESS=1.;
}
