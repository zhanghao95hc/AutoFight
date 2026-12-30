shader_type spatial;
render_mode diffuse_burley,specular_disabled;
varying vec2 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec3 c=COLOR.rgb;
	float distance_to_table=max(abs(pos.x)-5.,abs(pos.y)-4.);
	float veil=smoothstep(-.03,.54,distance_to_table);
	float luma=dot(c,vec3(.21,.72,.07));
	vec3 mist=mix(c,vec3(luma),.58)*.32+vec3(.008,.019,.027);
	ALBEDO=mix(c,mist,veil);
	EMISSION=vec3(.004,.012,.019)*veil;
	ROUGHNESS=1.;
}
