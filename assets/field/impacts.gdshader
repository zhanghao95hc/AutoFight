shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D atlas:source_color,filter_linear_mipmap,repeat_disable;
varying flat vec2 effect;
void vertex(){ effect=INSTANCE_CUSTOM.xy; }
void fragment(){
	vec2 cell=vec2(mod(effect.x,3.),floor(effect.x/3.));
	vec3 paint=texture(atlas,(cell+mix(vec2(.02),vec2(.98),UV))/vec2(3.,2.)).rgb;
	ALBEDO=max(paint-vec3(.003),vec3(0.))*1.8;
	ALPHA=clamp(effect.y,0.,.85);
}
