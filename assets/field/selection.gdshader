shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 gilding : source_color;
void fragment() {
	vec2 p=(floor(UV*40.)+.5)/20.-1.;
	float r=length(p);
	float band=1.-smoothstep(.028,.052,abs(r-.79));
	float dot_d=min(abs(p.x),abs(p.y))+abs(max(abs(p.x),abs(p.y))-.94);
	float dot_lit=1.-smoothstep(.039,.063,dot_d);
	ALBEDO=mix(vec3(.006,.012,.02),gilding.rgb*1.6,max(band,dot_lit));
	ALPHA=max(1.-smoothstep(.062,.093,abs(r-.79)),1.-smoothstep(.06,.089,dot_d));
}
