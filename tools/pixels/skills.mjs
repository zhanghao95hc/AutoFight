// Skill.Art order, then the five wreaths, ribbon and secondary glints.
// Twelve independent exposures per row. The only runtime input is battle time.
import {Reel,clamp,ramp} from './spellwork.mjs';
const {PI,sin,cos,atan2,sqrt,abs,min,max}=Math;
const fx=new Reel(96,12,41);
const gold=[255,177,45],fire=[255,82,18],ice=[81,198,255],jade=[58,255,151];
const rose=[255,41,128],ghost=[178,92,255],white=[243,242,255];
const tones=[gold,fire,ice,jade,rose,jade,fire,fire,ice,gold,ghost,rose,
 gold,ghost,jade,gold,rose,fire,fire,fire,fire,gold,ice,jade,
 gold,fire,jade,ice,ghost, ice,jade,fire,fire,ice, gold,fire,jade,ice,ghost,white,white];
const ease=t=>1-(1-clamp(t))**3;
const pulse=(d,w)=>clamp(1-abs(d)/w)**2;
function glint(x,y,r,c,a=1){
 fx.fleck(x,y,0,0,.65*r,c,.67*a);
 for(const d of [-1,1]){
  fx.fleck(x,y,d*r*1.24,0,1.14,c,a);
  fx.fleck(x,y,0,d*r*1.81,1.31,c,a);
 }
}
function strike(id,t,c){
 const rise=[0,5,6,7,8,10,14,17].includes(id);
 const sweep=id===1||id===11;
 const crushing=id===18||id===21;
 const dart=[2,3,12,19,23].includes(id);
 const chiming=[9,13,15].includes(id);
 const leaf=id===5||id===14;
 const falloff=1-ramp(t-.72,.6);
 // Time to uncover each brushstroke. Blades lead with the cutting edge,
 // the ice crown rises in uneven ridges, and the bell sends waves out
 // from the clapper. Recede along the same path, broken up by curling ash.
 fx.plate(id,(x,y)=>{
  const distance=sqrt(x*x+y*y);
  let path=distance*1.8;
  if(rise)path=.5-y;
  if(crushing)path=y+.5;
  if(dart)path=x+.48;
  if(chiming||id===20)path=abs(x)*2;
  if(id===8)path+=.12*sin(x*26)+.09*sin(x*54);
  if(id===4||id===16||id===22)path=y+.4+(x*y<0?.17:-.21);
  if(sweep)path=.5+atan2(y*(id===1?1:-1),x)/(PI*1.76);
  if(id===23&&y>0)path+=.17;
  const smoke=.048*sin(x*31+y*12+t*10)+.036*cos(y*29-x*14-t*6);
  const front=t*(sweep?3.7:4.1)+(rise?.42:.34);
  const lit=pulse(path-front+.14,.34)*130+pulse(path-2.26*t+.30,.19)*80;
  const reveal=ramp(front-path+smoke,.26);
  const decay=ramp(.63+path*.34-t+smoke,.38);
  return [reveal*decay,lit];
 },id===8||id===20?.99:.94,0,rise?.03-.052*ease(t):0);
 // Hot splinters arc away from the impact. Launch angles, delays and
 // gravity vary for every fragment and are deterministic on a replay seek.
 for(let i=0;i<23;i++){
  const k=(i*17+id*7)%29,h=(i*7+id*3)%13;
  const dt=clamp(t*1.27-.013*(k%13));
  const a=2.39996*i+.47*id;
  const speed=.66+k*.011;
  let dx=cos(a),dy=sin(a);
  let x=dx*(11+34*ease(dt))*speed,y=dy*(11+34*ease(dt))*speed;
  if(crushing||id===7||id===8){
   x=dx*(6+41*ease(dt))*speed;
   y=18-(108+h*4)*dt+(107+h*2)*dt*dt;
   dy=-1+2*dt;
  }else if(rise){
   x=cos(a+dt*(leaf?1.2:.22))*(15+31*ease(dt))*speed;
   y=(h-6)*4+23-52*dt;
   dx=leaf?-sin(a+dt):.11*sin(5*dt+k);dy=-1;
  }else if(dart){
   x=85*((dt*.79+h*.09)%1)-42;
   y=dy*(11+24*dt)*speed;dx=1;dy*=.24;
  }else if(sweep){
   const b=a+(id===1?1:-1)*ease(dt)*1.25;
   x=cos(b)*(18+26*ease(dt))*speed;y=sin(b)*(18+25*ease(dt))*speed;
   dx=-sin(b);dy=cos(b);
  }else y+=9*dt*dt;
  const alpha=clamp(1.3-dt*1.24)*clamp((46-max(abs(x),abs(y)))/4);
  const len=(2+k%7)*(1.-dt*.8);
  if(i%7===0)glint(x,y,1.8+2.2*pulse(dt-.39,.46),c,alpha);
  else fx.fleck(x,y,-dx*len,-dy*len,.84+(h%4)*.23,i%3?c:gold,alpha);
 }
 if(sweep){
  // The pin of light turns the corner ahead of the coloured edge.
  const a=(id===1?1:-1)*(-1.9+4.32*ease(t*1.24));
  glint(33*cos(a),32*sin(a),6,c,falloff);
 }else if(chiming){
  for(const d of [-1,1])glint(d*(12+28*ease(t)),5-6*sin(6*t),4,c,falloff);
 }else if(!rise)glint(dart?-26+59*ease(t*1.2):0,crushing?19:0,7,c,falloff);
}
function charge(id,t,c){
 const hand=id<29;
 const type=hand?id:id-10;
 const extent=hand?.87-.41*t:1.;
 // Wind the two sides of the wreath in opposite directions. The negative
 // space between the lobes stays open for the base and team colour.
 fx.plate(type,(x,y)=>{
  const a=.5+atan2(abs(x),y)/PI;
  const peak=pulse(a-t*.99-.56,.27);
  const fade=hand?.57+.39*t:ramp(1.23-t-a*.18,.46);
  return [fade,peak*135];
 },extent,0,hand?-.045:.014);
 for(let i=0;i<15;i++){
  const offset=i*2.39996+type*.57;
  const a=offset+t*(hand?2.2:1.18);
  const d=(hand?37-29*t:39)-i%7;
  const x=cos(a)*d,y=sin(a)*d*.71;
  const energy=.38+.62*pulse(cos(offset+t*4),.73);
  if(i%4===0)glint(x,y,4,c,energy);
  else fx.fleck(x,y,6*sin(a),-4*cos(a),1.53,c,energy);
 }
 if(hand)glint(0,0,4+9*t,c);
}
function flight(id,t,c){
 const wake=id===39;
 fx.plate(wake?35:id,(x,y)=>[1,pulse(x-1.3*t+.67,.17)*115],.985);
 for(let i=0;i<11;i++){
  const dx=(t*1.6+i*.369)%1;
  const x=23-66*dx,y=sin(1.24*i+dx)*(.13+dx*.23)*(wake?39:68);
  fx.fleck(x,y,-6,2*sin(i),1.1,c,1.-dx*.67);
 }
 if(!wake)glint(22+5*sin(t*4),-3,3.4,c);
}
function echo(t){
 const r=6+32*ease(t);
 for(const d of [-1,1]){
  fx.plate(34,(x,y)=>[clamp(1.3-t*2),30],.57,d*.12,-.05*d,[1.24,1.24,1.24]);
 }
 for(let i=0;i<12;i++){
  const a=i*2.39996;
  const dx=cos(a),dy=sin(a);
  fx.fleck(r*dx,r*dy+7*t,-dx*(12-6*t),-dy*8,1.71,white,.81);
 }
 glint(0,0,9-8*t,white);
}
for(const [id,c] of tones.entries())for(let f=0;f<12;f++){
 fx.begin(id,f);
 const t=f/11;
 if(id<24)strike(id,t,c);
 else if(id<29||id>=34&&id<39)charge(id,t,c);
 else if(id===40)echo(t);
 else flight(id,t,c);
}
fx.finish('skills');
