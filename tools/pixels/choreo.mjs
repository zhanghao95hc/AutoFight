// Native frame layout for one actor. The 3 illustrated keys provide all
// large changes of stance. Ground contacts, cloth and recoil are secondary.
import {Page} from './ink.mjs';
import {cel} from './atlas.mjs';
export const W=120,H=104,X=59,Y=92,COLS=34,COUNT=21;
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
 return poses.map((img,k)=>cel(img,Math.min([h,raise,contact][k]/img.h,[89,97,span][k]/img.w)));
}
export function animate(id,poses,j){
 const code=trim(id),bell=code==='B02'||code==='B02E',mechanical=mechanisms.includes(code);
 const robe=robes.includes(code),beast=beasts.includes(code),guard=guards.includes(code);
 const a=id.endsWith('A'),b=id.endsWith('B'),quick=['U05','U12','E10','E13','E04'].includes(code);
 const readyShot=j===9&&["U03","U04","U06","U07","U08","U09","U11","E02","E05","E06","E07","E08","E09","E12","E14","S03","B03"].includes(code);
 const action=readyShot||[10,11,20].includes(j)||j===18&&code==='B03';
 const wind=!readyShot&&[8,9,19].includes(j)||j===16||j===14&&guard;
 const pose=action?2:wind?1:0;
 const {rgb,width:w,height:h}=poses[pose];
 const p=new Page(W,H);const impulse=force[code];
 const step=j>=3&&j<=6;
 const stride=step?[1,.24,-1,-.22][j-3]:0;
 const targetX=bell?0:readyShot?0:round(action?(impulse*(j===11?.55:j===20?1.12:1)):wind?(j===9?-1:j===14?2:j===16?1:a?-5:-3):j===7?-2:j===13?-4:j===14?2:j===12?2:0);
 const gravity=j===16?-4:step&&[4,6].includes(j)?-2:beast&&j===10?-2:0;
 const upper=bell||mechanical?0:j===7?2:j===13?3:j===11&&quick?1:j===1?-1:j===2?1:j===15?-2:j===19?-1:0;
 const kneeY=round(h*(beast?.76:.71));
 const torsoX=(readyShot?0:j===9?2:j===13?-3:j===11?impulse>0?1:-2:j===14?1:0);
 // The lower body has a left and right knee pivot. Cloth overlaps the knees.
 // Leave a few pixels of overlap at the waist so that the joints stay covered.
 function part(l,r,t,bottom,pivotX,pivotY,angle,dx,dy){
  const cs=Math.cos(angle),sn=Math.sin(angle);
  for(let y=t;y<bottom;y++)for(let x=l;x<r;x++){
   const color=rgb[y*w+x];
   if(color<0)continue;
   // Wing buffet shares the extended wing, without the breath at its snout.
   if(j===18&&code==='B03'&&x>=80&&y>=36&&y<=44)continue;
   const rx=x-pivotX,ry=y-pivotY;
   const px=round(pivotX+cs*rx-sn*ry+dx)+X-Math.floor(w*.5)+targetX;
   const py=round(pivotY+sn*rx+cs*ry+dy)+Y-h+1+gravity;
   if(j===17){
    const ember=(x*23+y*17+x*y*13)%41;
    if(ember<21*(1-y/h))continue;
    if(ember<24*(1-y/h)){p.put(px,py,0xff9741);continue}
   }
   p.put(px,py,color);
   // Fill subpixel holes at a rigid hinge.
   if(angle!==0&&y>t&&rgb[(y-1)*w+x]!==-1&&p.data[(py-1)*W+px]===-1)p.put(px,py-1,color);
  }
 }
 if(step&&!mechanical&&!robe){
  const split=round(w*.51);
  for(const leg of [-1,1]){
   const center=round(w*(leg===-1?.32:.7)),lift=leg*stride;
   part(leg<0?0:split,leg<0?split:w,kneeY-2,h,center,kneeY,.23*lift,0,lift>0?-3:-1);
  }
  part(0,w,0,kneeY+2,0,0,0,0,0);
 }else if(mechanical){
  // Bell frames and cart wheels must keep their registration.
  if(bell&&j===11){
   const joint=round(.42*h),left=round(w*.21),right=round(w*.79);
   part(0,w,0,joint,0,0,0,0,0);
   part(0,left,joint,h,0,0,0,0,0);part(right,w,joint,h,0,0,0,0,0);
   part(left,right,joint,h,w*.5,joint,code==="B02"?.12:-.12,0,0);
  }else part(0,w,0,h,0,0,0,0,j===13?-2:j===15?-1:0);
  if(bell&&j===18)for(let k=0;k<p.data.length;k++)if(p.data[k]!==-1)p.data[k]=(p.data[k]>>1)&0x7f7f7f;
 }else{
  const waist=round(h*(robe?.76:.62));
  part(0,w,waist-3,h,0,0,0,0,0);
  part(0,w,0,waist+2,0,0,0,torsoX,upper);
 }
 const pt=anchors[code];
 const tip=[round((pt[pose*2]*.01-.5)*w)+targetX+torsoX,round((1-pt[pose*2+1]*.01)*h)-upper-gravity];
 return {p,tip};
}
