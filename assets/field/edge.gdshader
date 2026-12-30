shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
void vertex(){
	vec3 n=normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	vec4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	// Extrude the silhouette in screen units, moving it just behind the painted faces.
	clip.xy+=2.0*clip.w*normalize(n.xy+vec2(0.0001))*max(1.18,VIEWPORT_SIZE.y/655.)/VIEWPORT_SIZE;
	clip.z-=.00011*clip.w;
	POSITION=clip;
}
void fragment(){ ALBEDO=vec3(.004,.008,.016); }
