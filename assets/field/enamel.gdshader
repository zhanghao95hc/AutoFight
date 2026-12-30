shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

void fragment(){
	vec3 paint = COLOR.rgb;
	float edge = 1.0 - max(dot(normalize(NORMAL), VIEW), 0.0);
	float gilded = smoothstep(.39,.87, max(paint.r,paint.b));
	ALBEDO = paint * .96;
	METALLIC = gilded * .19;
	ROUGHNESS = mix(.75,.38,gilded);
	EMISSION = paint * .078 + vec3(.14,.17,.21) * smoothstep(.65,.98,edge);
}
