shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 slots;
instance uniform vec4 frame; // atlas cell, facing and reaction flash
instance uniform vec4 channel = vec4(0.0);
instance uniform float silhouette = 0.0;

vec4 sample_ink(vec2 uv){
	vec4 c=texture(atlas,uv);
	return vec4(sqrt(c.rgb)*c.a,c.a);
}

void fragment(){
	vec2 p=vec2(frame.z<0.0 ? 1.0-UV.x : UV.x,UV.y);
	vec2 uv=(frame.xy+clamp(p,vec2(.001),vec2(.999)))/slots;
	vec2 pixel=fwidth(uv);
	vec2 size=vec2(textureSize(atlas,0));
	vec4 ink=texture(atlas,uv);
	// In a small deployment cell, the visor, bow and the edge of the cape
	// can be thinner than one screen pixel. Keep coverage without blurring
	// portraits. The cutout participates in the same depth and mask passes.
	if(pixel.y*size.y>1.02){
		vec2 step_uv=min(pixel*.275,vec2(1.2)/size);
		vec4 sum=sample_ink(uv-step_uv)+sample_ink(uv+step_uv)
			+sample_ink(uv+vec2(step_uv.x,-step_uv.y))
			+sample_ink(uv+vec2(-step_uv.x,step_uv.y));
		if(sum.a<.5)discard;
		vec3 average=sum.rgb/sum.a;
		ink=vec4(average*average,1.);
		if(sum.a<2.5)ink.rgb*=.26;
	}else if(ink.a<.5)discard;
	float light=max(max(ink.r,ink.g),ink.b);
	float flash=frame.w*smoothstep(.035,.52,light);
	// Cool the shadow at the feet. Keep a warm glint on raised steel.
	vec3 dye=mix(vec3(1.20,1.16,1.13),vec3(1.04,1.08,1.23),smoothstep(.59,.91,p.y));
	vec3 reacted=mix(ink.rgb*dye,vec3(1.16,.81,.58),flash*.73);
	// Small, directional highlights confined to existing paint. Keep the
	// silhouette unchanged and leave the eye sockets and dark armour dark.
	if(channel.w>.001){
		float border=1.-min(texture(atlas,uv+vec2(frame.z*2.,0.)/size).a,texture(atlas,uv-vec2(0.,2.)/size).a);
		float rim=smoothstep(.026,.30,light)*(.035+border*.48);
		reacted+=channel.rgb*rim*channel.w;
	}
	ALBEDO=silhouette>0.5 ? vec3(1.,0.,0.) : reacted;
}
