shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D atlas:source_color,filter_linear_mipmap,repeat_disable;
varying flat vec4 effect;
void vertex(){ effect=INSTANCE_CUSTOM; }
float stroke(float d,float w){
	return 1.-smoothstep(w-.012,w+.028,abs(d));
}
float taper(float d,float v,float w){
	return stroke(d,w*clamp(1.-v,0.,1.))*(1.-smoothstep(.86,1.,v));
}
void fragment(){
	int id=int(effect.x+.5);
	vec2 p=vec2(UV.x-.5,.5-UV.y)*2.;
	float t=effect.z;
	float r=length(p);
	vec2 a=abs(p);
	float m=0.;
	float edge=0.;
	vec3 hot=effect.w<.5 ? vec3(.26,.9,1.4) : (effect.w>1.5 ? vec3(1.55,.85,.11) : vec3(1.55,.39,.15));
	vec3 ink=hot;
	if(id<6){
		vec2 cell=vec2(mod(effect.x,3.),floor(effect.x/3.));
		vec3 paint=texture(atlas,(cell+mix(vec2(.02),vec2(.98),UV))/vec2(3.,2.)).rgb;
		ALBEDO=max(paint-vec3(.003),vec3(0.))*1.8;
		ALPHA=clamp(effect.y,0.,.85);
	}else{
		if(id==6){
			// Sword. One curving, asymmetric sweep with a fine return.
			float bent=p.x+.68*p.y*p.y+.18*p.y;
			m=taper(bent-.19,a.y,.16);
			edge=.80*taper(bent+.04,abs(p.y-.12)*1.24,.056);
		}else if(id==7){
			// Ambush. Two separate crossing blades.
			m=taper(p.x+.62*p.y-.06,a.y*1.16,.14);
			edge=taper(p.x-.64*p.y+.08,abs(p.y-.11)*1.3,.10);
			ink=vec3(1.25,.45,1.7);
		}else if(id==8){
			// Shield. Flat face and two pressure chevrons.
			m=taper(p.x-.06+a.y*.5,a.y*1.08,.15);
			edge=.87*taper(p.x-.49+a.y*.5,a.y*1.37,.10);
			ink=vec3(1.45,.82,.25);
		}else if(id==9){
			m=taper(p.y,a.x,.094)+taper(p.x-.47+a.y*1.32,a.y*2.3,.092);
			edge=taper(p.x-.05+a.y*1.16,a.y*2.41,.07);
		}else if(id==10){
			// A chipped, six-point frost crystal.
			vec2 spoke=vec2(.5*p.x-.866*p.y,.866*p.x+.5*p.y);
			m=max(taper(p.x,a.y,.098),taper(spoke.x,abs(spoke.y),.098));
			m=max(m,taper(.5*p.x+.866*p.y,abs(.866*p.x-.5*p.y),.098));
			edge=stroke(a.x+a.y-.41,.078);
			ink=vec3(.16,1.1,1.8);
		}else if(id==11){
			m=stroke(a.x+a.y-.63,.073);
			edge=stroke(a.x+a.y-.29,.097)+taper(p.x,a.y,.043);
			ink=vec3(.96,.32,1.9);
		}else if(id==12){
			// Hollow expanding percussion marks. Keep the centre clear.
			float wave=atan(p.y,p.x+.00001)*4.;
			m=stroke(r-.36-.42*t,.105)*smoothstep(-.73,.02,cos(wave));
			edge=stroke(r-.60-.32*t,.09)*smoothstep(.02,.65,sin(wave));
			ink=vec3(1.8,.46,.06);
		}else if(id==13){
			// Fletching and needle point stay directional even in grayscale.
			m=taper(p.y,a.x,.095)+taper(p.x-.76+a.y*1.53,a.y*2.35,.115);
			edge=taper(p.x+.48+a.y*1.2,a.y*3.19,.088);
		}else if(id==14){
			float orb=length(p-vec2(.34,0.));
			m=1.-smoothstep(.235,.32,orb);
			edge=max(1.-smoothstep(.31,.47,orb),taper(a.y-.085-.09*p.x,abs(p.x+.29)*1.53,.13));
			ink=vec3(1.83,.33,.035);
		}else if(id==15){
			m=stroke(length(p-vec2(.24,0.))-.32,.084);
			edge=taper(a.y-.17,abs(p.x+.48)*2.2,.085);
			ink=vec3(1.72,1.02,.25);
		}else if(id==16){
			m=stroke(abs(p.x-.18)*.73+a.y-.37,.081);
			edge=taper(p.y,abs(p.x+.36)*1.68,.083);
			ink=vec3(.63,.64,1.90);
		}else if(id==17){
			m=taper(p.y-.23*(1.-p.x*p.x),a.x,.29);
			edge=taper(p.y+.16,abs(p.x+.29)*1.80,.12);
			ink=vec3(.30,1.36,.56);
		}else{
			// Reflected damage. A small fan of metal splinters.
			m=taper(p.y,abs(p.x-.12)*1.27,.088);
			edge=taper(a.y-.35-.52*p.x,abs(p.x+.04)*1.58,.084);
			ink=vec3(.98,.60,.26);
		}
		float haze=(1.-smoothstep(.01,.85,r))*.18;
		ALBEDO=(mix(ink,vec3(1.54),.56)*m+ink*(edge+haze))*1.8;
		ALPHA=clamp(effect.y,0.,.91)*(1.-smoothstep(.90,1.,r));
	}
}
