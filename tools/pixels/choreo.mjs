// One row per actor. Large changes come from the painted keys. Gait, grip,
// recoil, trailing fabric, equipment and breakup have their own timing.
import {Page} from './ink.mjs';
import {cel} from './atlas.mjs';
import {walk} from './stride.mjs';
export const W=120,H=104,X=59,Y=92,COLS=34,COUNT=34;
const round=Math.round;
// Positions on each painted cel, in hundredths of its visible width / height.
// Neutral, windup and contact are registered independently of the body.
const anchors={
 U01:[90,56,49,10,94,44],U02:[94,39,52,4,97,90],U03:[99,44,94,77,99,48],U04:[85,45,99,28,91,56],
 U05:[95,77,79,66,98,58],U06:[92,19,77,7,93,42],U07:[88,48,31,57,85,29],U08:[92,33,86,22,95,46],
 U09:[85,23,63,13,94,40],U10:[92,53,50,12,79,49],U11:[81,16,67,8,89,40],U12:[95,39,65,9,95,76],
 E01:[94,39,70,12,95,51],E02:[99,36,97,48,98,38],E03:[95,57,77,33,96,59],E04:[96,67,69,54,94,39],
 E05:[86,16,73,12,93,42],E06:[82,24,77,17,89,34],E07:[97,30,84,21,98,36],E08:[87,34,74,27,93,41],
 E09:[84,14,71,19,94,34],E10:[96,55,95,64,97,47],E11:[91,62,78,46,91,53],E12:[99,18,98,21,99,24],
 E13:[95,81,71,18,98,52],E14:[94,48,73,21,92,53],E15:[90,51,78,16,88,77],
 B01:[82,54,80,16,85,76],B02:[52,79,35,70,67,69],B02E:[52,79,65,70,34,70],B03:[92,44,87,30,94,48],
 S01:[84,24,75,11,97,55],S02:[94,44,78,14,93,41],S03:[94,24,86,19,95,38],S04:[96,43,74,17,96,68]
};
// The stride reaches farther for a pounce than a bash. Ranged weapons
// transfer impulse back through the shoulder. A bell stays on the ground.
const force={
 U01:5,U02:7,U03:-3,U04:-1,U05:8,U06:2,U07:4,U08:-5,U09:2,U10:4,U11:2,U12:6,
 E01:6,E02:-2,E03:4,E04:8,E05:2,E06:1,E07:3,E08:1,E09:3,E10:7,E11:5,E12:-2,
 E13:8,E14:4,E15:5,B01:1,B02:0,B02E:0,B03:3,S01:7,S02:6,S03:-3,S04:6
};
const robes=['U06','U07','U09','U11','E05','E06','E08','E09','S04'];
const mechanisms=['E12','S03','B02','B02E'];
const beasts=['S01','E10','B03'];
const guards=['U01','U10','E03','E11','E15','B01'];
const trim=id=>id==='B02E'?id:id.substring(0,3);

// The raised barrel adds height without changing the size of its gunner.
// Fit by the soldier's stance, then leave room for the backswing or lunge.
// Entries are windup height, contact height, horizontal reach in atlas pixels.
const stance={
 U01:[85,74,97],U01A:[81,69,97],U01B:[85,74,97],U02A:[79,70,97],U02B:[81,73,97],
 U03:[72,61,101],U03A:[72,64,100],U05:[67,65,98],U05A:[71,67,97],U05B:[70,67,97],
 U06:[81,74,97],U06A:[85,74,97],U06B:[81,74,97],
 U08:[81,65,100],U08A:[87,74,103],U08B:[86,72,103],
 U09A:[73,67,97],U09B:[76,69,97],U10:[79,69,97],U11:[76,67,97],U11A:[79,68,97],U11B:[79,69,97],
 E02:[74,66,100],E04:[79,61,100],E05:[84,71,97],E07:[79,69,104],E10:[55,63,101],
 E12:[81,68,95],E14:[83,74,97],S03:[85,81,101]
};
export function prepare(id,poses){
 const code=trim(id);
 const h=Math.min(76,89*poses[0].h/poses[0].w);
 const [raise,contact,span]=stance[id]??[h*(guards.includes(code)?1.06:1),h*(['U05','U02','U12','S01','E10','E13'].includes(code)?.88:.97),97];
 const size=[h,raise,contact,Math.min(85,(raise+contact)*.515)];
 const frames=poses.map((img,k)=>cel(img,Math.min(size[k]/img.h,[89,97,span,98][k]/img.w)));
 // A flaring cape is wider than the torso, a diving raven much thinner.
 // Limit perceived size changes between the two adjacent painted poses.
 const mass=frame=>frame.rgb.reduce((n,px)=>n+(px>=0),0);
 const ratio=mass(frames[3])/mass(frames[0]);
 if(ratio>1.16||ratio<.88){
  const scale=Math.sqrt((ratio>1.16?1.14:.91)/ratio);
  frames[3]=cel(poses[3],Math.min(85/poses[3].h,104/poses[3].w,frames[3].height*scale/poses[3].h));
 }
 return frames;
}
// Pivot of the moving equipment on the fourth (driving) pose.
const drive={
 U01:[89,11],U02:[98,3],U03:[99,34],U04:[98,40],U05:[97,48],U06:[90,12],
 U07:[91,46],U08:[94,24],U09:[92,15],U10:[75,45],U11:[89,16],U12:[94,25],
 E01:[98,3],E02:[99,35],E03:[94,44],E04:[99,31],E05:[90,16],E06:[91,27],
 E07:[98,31],E08:[93,25],E09:[91,14],E10:[95,39],E11:[90,46],E12:[96,12],
 E13:[99,50],E14:[96,45],E15:[91,31],B01:[87,20],B02:[32,72],B02E:[68,72],
 B03:[94,42],S01:[92,42],S02:[97,4],S03:[94,15],S04:[95,27]
};
const strideFrames=[3,23,4,24,5,25,6,26];
const marks=[0,1,2,21,22];
const blend=(v,t,a)=>round(v+(t-v)*a);

// Keep ink at the contacts. Put the strongest light on top edges and small
// exposed metal clusters. Coordinates are local to the cel (no frame noise).
function finish(p,shine){
 const pixels=p.data,refs=pixels.slice();
 for(let i=W+1;i<refs.length-W-1;i++){
  const value=refs[i];if(value<0)continue;
  let r=value>>16,g=(value>>8)&255,b=value&255;
  const light=(r*2+g*3+b)/6;
  const top=refs[i-W]<0||refs[i-1]<0;
  const lower=refs[i+W]<0||refs[i+1]<0;
  const glint=shine>0&&light>126&&Math.abs(i%W+Math.floor(i/W)*.34-shine)<2.4;
  if(top&&light>42){
   r=blend(r,248,.23);g=blend(g,218,.21);b=blend(b,182,.18);
  }else if(lower&&light<104){
   r=blend(r,21,.39);g=blend(g,17,.37);b=blend(b,44,.41);
  }else if(light<52){
   b=Math.min(255,b+6);g=Math.min(255,g+2);
  }
  if(glint){r=blend(r,255,.73);g=blend(g,247,.72);b=blend(b,201,.62)}
  pixels[i]=(r<<16)|(g<<8)|b;
 }
}

// A stagger, then the top of the silhouette crumbles into cinders first.
// Small neighbouring groups share a velocity so single-pixel noise does not
// consume the outline. The last embers remain inside the occupied cell.
function fall(p,level){
 const ref=p.data.slice();p.data.fill(-1);
 for(let i=0;i<ref.length;i++){
  const c=ref[i];if(c<0)continue;
  const x=i%W,y=Math.floor(i/W);
  const a=x>>2,b=y>>2,seed=(a*79+b*43+a*b*11)%101;
  const threshold=level*23+(Y-y)*(.24+level*.21);
  const floor=Y-y;
  if(seed<threshold){
   if(seed+13>=threshold&&((x+y*3)&3)===0){
    const flight=level*3+(seed%9);
    p.put(x+(seed%5-2)*level,y-flight,seed%3===1?0xffda85:0xe96a38);
   }
   continue;
  }
  const shade=[.91,.73,.52,.36][level];
  const r=round((c>>16)*shade),g=round((c>>8&255)*shade),blue=round((c&255)*shade);
  const py=y+Math.min(floor,round(level*(2+floor*.075)));
  p.put(x+round(floor*level*.021),py,seed-threshold<6?0xff9636:r<<16|g<<8|blue);
 }
}

// A short taper in the plane of the weapon. Preserve the hand and blade over
// the trail. The larger hit effect on the board still belongs to the target.
function edge(p,id,j,tip){
 const code=trim(id);
 const late=j===28;
 const cast=j===20||j===28;
 const x=X+tip[0],y=Y-tip[1];
 const hue=code==='U12'||code==='S04'||id==='U05B'?0xb893ff:code==='E04'||code==='E13'?0xec7953:0xffca69;
 const dab=(u,v,c)=>{
  const i=round(u),k=round(v);
  if(i>1&&i<W-2&&k>1&&k<H-2&&p.data[k*W+i]===-1)p.put(i,k,c);
 };
 const sweep=(sx,sy,cx,cy,ex,ey)=>{
  const start=late?.61:cast?0:.34;
  for(let k=0;k<=70;k++){
   const t=k/70;
   if(t<start||late&&k%9>5)continue;
   const r=1-t,u=r*r*sx+2*r*t*cx+t*t*ex,v=r*r*sy+2*r*t*cy+t*t*ey;
   dab(u,v,t<.55||late?hue:0xffefce);
   if(!late&&t>.36&&t<.88)dab(u-1,v,hue);
   if(!late&&cast&&t>.56&&t<.78)dab(u-4,v-2,hue);
  }
 };
 if(['U02','U12','S04'].includes(code)){
  const down=code==='U02';
  const reach=Math.min(W-4,x+6);
  sweep(x-29,y-(down?67:51),reach+8,y-39,x+1,y-1);
  if(id==='U02B')sweep(x-27,y+2,reach+3,y-18,x+1,y-45);
 }else if(['U05','E01','E04','E13','S02'].includes(code)){
  sweep(x-28,y-14,x-14,y-6,x+2,y);
 }else if(['U03','U04','E02','E12'].includes(code)&&!late){
  for(const offset of [-1,1])for(let i=0;i<8;i++)dab(x-3+i,y+offset*(4-i*.25),i<4?hue:0xfff0b2);
 }else if(['U08','S03'].includes(code)){
  for(let i=0;i<4;i++){
   const left=x-4-i*4+(late?-5:0),up=y-8-(i%3)*4-(late?6:0);
   dab(left,up,hue);
   if(!late)dab(left+1,up-1,0xffeed1);
  }
 }
}

export function animate(id,poses,j){
 const code=trim(id),bell=code==='B02'||code==='B02E',mechanical=mechanisms.includes(code);
 const robe=robes.includes(code),beast=beasts.includes(code),guard=guards.includes(code);
 const a=id.endsWith('A'),quick=['U05','U12','E10','E13','E04'].includes(code);
 const ranged=['U03','U04','U06','U07','U08','U09','U11','E02','E05','E07','E08','E09','E12','E13','E14','B01','B02','B02E','B03','S03'].includes(code);
 const step=strideFrames.indexOf(j);
 const idle=marks.includes(j);
 const death=[17,30,31,32].indexOf(j);
 const advancing=j===27||j===9&&!ranged||j===14&&guard||j===33;
 const action=[10,11,20,28].includes(j)||j===9&&ranged||j===18&&code==='B03';
 const wind=[8,16,19].includes(j);
 const reload=j===11&&['U03','E02'].includes(code);
 const pose=reload?1:advancing?3:action?2:wind?1:0;
 const {rgb,width:w,height:h}=poses[pose];
 const p=new Page(W,H),impulse=force[code];
 const stepX=j===11?.5:j===20||j===28?1.13:j===9?0:1;
 let dx=bell?0:round(action?impulse*stepX:advancing?(j===33?-1:2):wind?(j===16?1:a?-4:-3):j===7?-2:j===13?-4:j===14?2:j===12?2:0);
 let dy=j===16?-4:beast&&j===10?-2:0;
 const top=Y-h+1,left=X-Math.floor(w*.5);
 const breath=({1:-1,2:1,21:-2,22:2})[j]||0;
 const sway=j===21?-2:j===1?-1:j===22?2:j===2?1:j===13?2:j===15?-3:0;
 const upper=mechanical?0:j===7?3:j===13?4:j===11&&quick?2:j===15?-3:j===19?-1:j===12?2:j===29?1:j===33?2:death>=0?4:breath;
 const torso=mechanical?0:j===13?-3:j===11?impulse>0?1:-2:j===28?(impulse>0?1:-3):j===15?-1:j===21?-1:j===22?1:j===29?-1:death>=0?-2:0;
 dx=Math.max(1-left-Math.min(0,torso),Math.min(dx,W-1-left-w-Math.max(0,torso)));
 const base=anchors[code];
 const [ax,ay]=pose===3?drive[code]:base.slice(pose*2,pose*2+2);
 let tip=[round((ax*.01-.5)*w)+dx+torso,round((1-ay*.01)*h)-upper-dy];
 if(step>=0&&!mechanical&&!code.startsWith('B')){
  const [strideX,strideY]=walk(p,id,poses[0],left,top,step);
  tip[0]+=strideX;tip[1]-=strideY;
 }else{
  const waist=round(h*(robe?.77:beast?.74:.65));
  // Pose-dependent pieces with their own pivots: crystal, wing, plume,
  // cloak tail and suspended bell. Keep the arm and its weapon together.
  const tail=robe?.28:quick?.3:.23;
  const floating=code==='U09'&&idle;
  const joint=round(.42*h);
  const ring=bell&&pose===0&&j!==18;
  const angle=ring?sway*.033:bell&&j===11?(code==='B02'?.12:-.12):0.;
  const wheel=mechanical&&!bell&&step>=0;
  const wx=round(w*(code==='S03'?.406:.32)),wy=round(h*(code==='S03'?.745:.776)),radius=round(h*.217);
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   let color=rgb[y*w+x];
   if(color<0)continue;
   if(j===18&&code==='B03'&&x>=80&&y>=36&&y<=44)continue;
   let px=left+x+dx,py=top+y+dy;
   if(angle&&y>=joint&&x>w*.225&&x<w*.775){
    px+=round((y-joint)*angle);py-=round((x-w*.5)*angle);
   }else if(wheel&&Math.hypot(x-wx,y-wy)<radius){
    const a=step*Math.PI/16,cs=Math.cos(a),sn=Math.sin(a);
    const sy=wy+round((y-wy)*cs-(x-wx)*sn),sx=wx+round((x-wx)*cs+(y-wy)*sn);
    if(rgb[sy*w+sx]>=0)color=rgb[sy*w+sx];
   }else if(!mechanical){
    const weight=Math.min(1,Math.max(0,(waist+7-y)/14));
    px+=round(torso*weight);py+=round(upper*weight);
    if(floating&&x>w*.73&&y<h*.41)py+=sway;
    if(idle&&x<w*tail&&y<h*.7&&y>h*.14){
     const loose=Math.min(1,(h*.7-y)/7,(y-h*.14)/7);
     py+=round(sway*(1-x/(w*tail))*1.7*loose);
    }
   }else if(!bell&&y<h*.47){
    py+=breath;px+=j===13?-3:j===11?-1:0;
   }
   if(bell&&j===18)color=(color>>1)&0x7f7f7f;
   p.put(px,py,color);
   if((angle||sway||upper<0||torso!==0)&&y>0&&rgb[(y-1)*w+x]!==-1&&p.data[(py-1)*W+px]===-1)p.put(px,py-1,color);
  }
  if(floating)tip[1]-=sway;
  if(bell)tip[0]+=round(h*.34*angle);
 }
 finish(p,({7:48,8:65,19:74,27:95,10:110,20:111,15:76,33:93})[j]||0);
 if([10,20,28].includes(j))edge(p,id,j,tip);
 if(death>=0)fall(p,death);
 return {p,tip};
}
