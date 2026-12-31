shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying flat vec4 cue;
varying vec2 local;
void vertex(){
	cue=INSTANCE_CUSTOM;
	local=VERTEX.xz;
}
float band(float d,float w){
	return 1.-smoothstep(w-.012,w+.012,abs(d));
}
void fragment(){
	// BoardFX.Ground in increasing priority, from tint and ripples up to dragon breath.
	int kind=int(cue.x+.5);
	float amount=cue.y;
	int joins=int(cue.z+.5);
	vec2 p=(floor(local*40.)+.5)/40., a=abs(p);
	vec4 edges=vec4(.5+p.x,.5-p.x,.5+p.y,.5-p.y);
	float near_edge=min(min(edges.x,edges.y),min(edges.z,edges.w));
	float perimeter=1.;
	for(int i=0;i<4;i++){
		if((joins & (1<<i))==0){perimeter=min(perimeter,edges[i]);}
	}
	vec3 tint=COLOR.rgb;
	vec3 ink=vec3(.011,.017,.024);
	float alpha=COLOR.a;
	vec3 lit=vec3(1.25,1.03,.67);
	float r=length(p);
	if(kind==0){
		float edge=band(near_edge,.008*amount);
		float front=cue.w*(1.-smoothstep(.046,.075,edges.z));
		vec3 line=mix(ink,vec3(.12,1.,.91),band(edges.z-.031,.018));
		ALBEDO=mix(tint,line,front);
		ALPHA=max(front,mix(alpha,clamp(.28*amount,.27,.95),edge));
	}else if(kind<=2){
		float wave=band(r-(.50-.33*amount),.030);
		float stroke=kind==2 ? max(band(perimeter-.03,.018),.48*wave) : wave;
		ALBEDO=tint*1.5;
		ALPHA=alpha*(kind==2?.28+.69*stroke:stroke);
	}else{
		float glyph=0.;
		float stripe=0.;
		if(kind==8){
			// The arrow is always relative to logical rows, regardless of camera rotation.
			float y=cue.w==0.?a.y:p.y*cue.w;
			glyph=band(y-.31+.74*a.x,.032)*(1.-smoothstep(.145,.18,a.x));
			stripe=band(perimeter-.049,.039)*step(.5,fract((p.x+p.y)*4.));
		}else if(kind==7){
			glyph=band(a.x-.096,.022)*step(a.y,.28);
			stripe=band(perimeter-.112,.012);
		}else if(kind==6){
			glyph=band(a.x+a.y-.259,.03)+band(r-.076,.03);
		}else if(kind==5){
			glyph=max(band(p.x,.034)*step(a.y+.06,.18),band(length(vec2(p.x,p.y-.203)),.042));
			stripe=step(.55,fract((p.x+p.y)*4.))*step(perimeter,.106);
		}else if(kind==4){
			glyph=max(band(r-.213,.023),band(p.x+p.y,.045)*step(r,.248));
			stripe=step(.56,fract((p.x+p.y)*3.))*step(perimeter,.113);
		}else{
			glyph=band(r-.254,.022)*step(.41,fract(atan(p.y,p.x+.00001)*.955+1.));
			stripe=step(.50,fract((p.x-p.y)*4.))*step(perimeter,.09);
		}
		float border=band(perimeter-.023,.023);
		float mark=clamp(max(glyph,max(stripe,border)),0.,1.);
		float backing=1.-smoothstep(.063,.105,perimeter);
		vec3 fill=mix(tint*.51,ink,backing);
		ALBEDO=mix(fill,mix(tint*1.25,lit,clamp(glyph,0.,1.)),mark);
		ALPHA=max(mark*.98,max(.74*backing,alpha+.08*amount+band(near_edge,.009)*.14));
	}
}
