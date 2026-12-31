shader_type spatial;
render_mode unshaded, fog_disabled;
instance uniform vec4 side; // hostile, elite, copy, stars
instance uniform vec4 inscription = vec4(0.0);
instance uniform float silhouette=0.0;
instance uniform float fade=0.0;

void fragment(){
	// Enamel, metal lip and shadow are all inside the old footprint.
	vec2 p=(floor(UV*48.)-23.5)*(2./3.);
	vec2 a=abs(p);
	float d=length(p);
	bool enemy=side.x>.5;
	if (d>16. || (enemy && a.x+a.y>21.)) discard;
	if(fade>0. && d>16.*(1.-fade*fade))discard;
	vec3 rim=enemy ? vec3(1.,.11,.055) : vec3(.02,.78,.83);
	vec3 iron=vec3(.012,.014,.036);
	float front=step(0.,p.y);
	vec3 ink=iron;
	if(d<15.1){
		ink=rim*(.50+.46*front);
		if(d>14.25)ink=mix(ink,vec3(1.,.91,.73),.28*front);
		if(d<12.75)ink=iron;
		if(d<11.8)ink=vec3(.136,.089,.104)+vec3(.19,.14,.055)*front;
		if(d<10.9){
			ink=vec3(.059,.065,.118)+rim*(.018+.018*front);
			if(length(p*vec2(.91,1.54))<8.8)ink*=.40;
			if(length(p*vec2(.92,2.))<6.9)ink*=.36;
		}
	}
	// Small silver clasps on allied rims. Enemy arcs keep their open cuts.
	if(enemy && a.x<2. && p.y>10. && d<15.)ink=vec3(1.,.68,.25);
	if(!enemy && abs(a.x-5.)<1. && p.y>10. && d<15.)ink=vec3(.85,1.,1.);
	if(inscription.w>.001 && d<11.){
		float power=inscription.w;
		float carving=abs(a.x+a.y-10.);
		bool corners=min(a.x,a.y)<1.4 && max(a.x,a.y)>6.;
		ink+=inscription.rgb*.105*power;
		if(corners || (carving<.88 && min(a.x,a.y)<5.*power))
			ink=mix(ink,inscription.rgb*1.32,power);
	}
	if(d>11. && d<14. && side.z>.5 && mod(p.x+p.y,5.)<2.)ink=vec3(.54,.26,1.);
	if(side.y>.5 && abs(a.x-13.)+a.y<3.)ink=vec3(1.,.53,.08);
	if(side.w>=2. && a.x<side.w*2.35){
		float gem=abs(mod(p.x+side.w*2.35,4.7)-2.35)+abs(p.y-10.);
		if(gem<2.4)ink=iron;
		if(gem<1.95)ink=p.y<10. ? vec3(1.,.93,.38) : vec3(1.,.55,.055);
	}
	ALBEDO=silhouette>.5?vec3(0.,1.,0.):ink*(1.-fade*.84);
}
