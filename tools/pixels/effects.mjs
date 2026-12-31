// BoardFX.Spark order. A basic attack has one short stroke, its weapon
// glint and a handful of chips. No skill wreath, lingering aura or echo.
import {Reel,clamp,ramp} from './spellwork.mjs';
const {abs,cos,sin}=Math;
const frames=new Reel(64,6,26);
const brush=[37,36,41,40,42,0,36,38,37,39,41,41,40,44,45,46,47,42,34,43,37,42,39,38,41,36];
const violet=[1.03,.67,1.46],amber=[1.33,1.1,.55],jade=[.54,1.32,.95];
const tint={4:jade,11:violet,18:[.98,1.04,1.24],20:amber,21:jade,24:violet,25:amber};
for(const [id,key] of brush.entries())for(let f=0;f<6;f++){
 frames.begin(id,f);
 const t=f/5,travel=id>=13&&id<=17;
 const blade=key===36||key===43;
 const colour=key===41?[107,190,255]:key===42?[106,224,126]:blade?[176,213,255]:[255,162,57];
 const paint=(x,y)=>{
  const axis=blade?y:key===38?(x*y<0?x-.13:x+.2):x;
  const reveal=travel?1:ramp(t*3.6+.12-axis,.26);
  const edge=abs(axis-(1.28*t-.57));
  return [reveal*(travel?1:ramp(axis+1.58-1.5*t,.54)),clamp(1-edge*5)*114];
 };
 if(id===22){
  for(const d of [-1,1])frames.plate(key,paint,.79,-d*.045,d*.095);
 }else frames.plate(key,paint,.98,0,0,tint[id]);
 for(let i=0;i<(travel?3:7);i++){
  const angle=1.43+i*2.397+id*.33;
  const v=cos(angle),w=sin(angle);
  const r=(8+17*t)*(1-.12*(i%3));
  const x=travel?-8-18*((t+i*.27)%1):v*r;
  const y=travel?w*6:w*r+t*t*4;
  const tail=travel?3:2+5*(1.-t);
  frames.fleck(x,y,travel?-tail:-v*tail,travel?0:-w*tail,.83,colour,travel?.63:.96-t*.37);
 }
}
frames.finish('sparks');
