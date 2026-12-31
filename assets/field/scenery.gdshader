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
	// Small clusters on the terrain outside the playable rectangle.
	vec2 grid=floor(pos*24.);
	vec2 blocks=floor(grid/vec2(6.,3.));
	float seed=fract(sin(dot(blocks,vec2(12.9,72.4)))*439.31);
	float dither=step(.8,seed)*step(.75,fract(dot(grid,vec2(.03,.21))));
	vec2 flank=vec2(abs(pos.x)-5.,abs(pos.y));
	float shade=1.;
	if(flank.x>0. && flank.y<4. && sign(pos.x)*INV_VIEW_MATRIX[2].x<.38){
		vec2 a=(flank-vec2(.53,3.18))*vec2(2.7,6.);
		vec2 b=(flank-vec2(.47,1.42))*vec2(3.1,6.);
		vec2 d=(flank-vec2(1.6,2.35))*vec2(1.03,2.7);
		shade=min(shade,min(min(length(a),length(b)),length(d)));
	}
	float bank=step(.24,distance_to_table)*step(distance_to_table,.31);
	mist=(mist*vec3(.73,.85,1.)+vec3(.004,.004,.008))*(.78+floor(seed*3.)*.06+.22*dither+.38*bank)*(.44+.56*step(.91,shade));
	ALBEDO=mix(c,mist,veil);
	EMISSION=vec3(.004,.012,.019)*veil;
	ROUGHNESS=1.;
}
