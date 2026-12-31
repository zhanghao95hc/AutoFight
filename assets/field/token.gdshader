shader_type spatial;
render_mode unshaded, fog_disabled;
instance uniform vec4 side; // hostile, elite, copy, stars
instance uniform vec4 inscription = vec4(0.0);
instance uniform float silhouette=0.0;
void fragment(){
	vec2 p=floor(UV*32.)-15.5;
	float d=length(p);
	if (d>16. || (side.x>.5 && abs(p.x)+abs(p.y)>21.)) discard;
	vec3 rim=side.x>.5 ? vec3(1.,.095,.063) : vec3(.02,.79,.85);
	vec3 dark=vec3(.011,.014,.041);
	vec3 ink=d>15.?dark : d>12.7 ? rim*(p.y>0.?1.:.5) : d>11. ? dark : vec3(.044,.056,.11);
	if (side.x>.5 && abs(p.x)<2. && p.y>10.) ink=vec3(1.,.67,.26);
	if (side.x<.5 && abs(abs(p.x)-5.)<1. && p.y>10.) ink=vec3(.86,1.,1.);
	// A lit inlay sits inside the team rim. It never expands across terrain.
	if(inscription.w>0.){
		float progress=inscription.w;
		vec2 a=abs(p);
		if(d<10.5)ink+=inscription.rgb*.14*progress;
		float carving=abs(a.x+a.y-10.);
		bool corners=(min(a.x,a.y)<1.6&&max(a.x,a.y)>6.&&max(a.x,a.y)<11.);
		if(d<11.&&(corners||(carving<1.&&min(a.x,a.y)<5.*progress)))
			ink=mix(ink,inscription.rgb*1.32,progress);
	}
	if (d>11. && d<14. && side.z>.5 && mod(p.x+p.y,5.)<2.) ink=vec3(.54,.26,1.);
	if (abs(p.x)>11. && side.y>.5 && abs(p.y)<2.) ink=vec3(1.,.53,.08);
	if (side.w>=2. && abs(p.y-10.)<1.4 && abs(p.x)<side.w*2. && mod(p.x+side.w*2.,4.)<2.) ink=vec3(1.,.72,.14);
	ALBEDO=silhouette>.5?vec3(0.,1.,0.):ink;
}
