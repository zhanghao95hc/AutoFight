// Stride authoring at the native atlas resolution. One full gait per cell.
// The planted foot travels back under the hip, then lifts, folds and passes.
// Paint the shin, knee plate and boot at the new joint locations; keep the
// original weapon, hands and hem above the moving legs.
import {K, colors} from './ink.mjs';
const iron=colors('1e1831 39344f 665a79 9786a0 d1bbc2 fff2d2');
const bronze=colors('21172b 412131 77402d a7673a eaa956 fde8a4');
const hide=colors('1a1529 342034 572f2e 8b4c35 bd7953 f2b478');
const jet=colors('1b1529 271a31 402539 65404a 925657 cd9867');
const bone=colors('28162b 5f373b 946055 c1896c f1cfa7 fffbde');
const frost=colors('312b4a 624e67 9a8090 d4b2b1 f3dcd2 fffbed');
// Centre of pelvis, height of belt from top, cut line, outside edges of
// the two boots. Values in percent. Side masks preserve trailing cloth,
// the mace, forward shield, scythe or bow in front of the leg.
const fit={
 U01:[49,64,79,22,67,iron],U01A:[51,62,78,24,70,iron],U01B:[50,63,80,23,71,iron],
 U02:[52,63,73,13,87,hide],U02A:[52,65,78,16,89,bronze],U02B:[53,62,79,16,90,hide],
 U03:[46,62,74,9,81,hide],U03A:[46,64,78,11,80,iron],U03B:[48,62,76,14,84,hide],
 U04:[51,66,78,24,78,hide],U04A:[51,66,82,22,79,hide],U04B:[49,64,78,23,78,hide],
 U05:[55,68,77,28,78,jet],U05A:[51,67,77,14,83,jet],U05B:[52,65,77,11,84,jet],
 U06:[49,68,88,21,68,hide],U07:[49,69,91,18,75,hide],U11:[49,65,92,18,67,jet],
 U08:[47,68,81,8,84,bronze],U08A:[47,68,81,0,92,iron],U08B:[45,68,81,0,95,bronze],
 U10:[46,61,75,0,80,iron],U10A:[46,63,76,0,80,iron],U10B:[47,62,76,0,83,iron],
 U12:[53,61,77,21,82,jet],U12A:[54,60,77,18,82,bronze],U12B:[53,65,77,20,82,jet],
 E01:[45,60,74,0,80,bronze],E02:[45,65,80,0,82,hide],E03:[44,61,74,8,62,iron],
 E04:[49,65,77,8,82,jet],E07:[47,66,76,9,84,hide],E11:[46,61,77,0,84,iron],
 E05:[46,67,91,8,71,jet],E08:[45,69,89,8,82,hide],E09:[46,67,90,9,66,jet],
 E13:[50,64,79,23,90,jet],E14:[50,65,81,10,92,bronze],E15:[50,63,75,7,94,iron],
 B01:[50,61,73,5,94,iron],S02:[46,59,71,0,81,bone]
};
const round=Math.round;
const unit=(x,y)=>Math.atan2(-x,y);
// Stance and swing have unequal timing. Two push-offs, one per leg.
const reach=[1,.55,.05,-.48,-.94,-1,-.38,.53];
const clearance=[0,0,0,0,0,.25,.42,.26];
const toe=[-.29,-.12,0,.05,.28,.69,.48,-.19];
const bob=[0,2,0,-1,0,2,0,-1];
function limb(page,x,y,tx,ty,c,r,far,plate,trim){
 const len=Math.hypot(tx-x,ty-y),end=round(len);
 const dark=Math.max(1,round(r*.45));
 const shade=n=>c[Math.max(0,n-(far?1:0))];
 page.within(x,y,()=>{
  page.line(K,0,0,0,end,2*r+2);
  page.line(shade(2),0,0,0,end,2*r);
  page.line(shade(1),1-r,0,1-r,end,dark);
  page.line(shade(3),1,0,1,end-2,r);
  page.line(shade(4),1,1,1,Math.max(2,end-5),dark);
  if(plate){
   page.line(K,-r,1,r,1,3);
   page.line(shade(3),-r,1,r,1);
   page.line(far?trim[3]:trim[4],-r+1,0,r-1,0,2);
   page.line(shade(5),1,0,r-1,0);
   page.line(shade(1),2-r,end-4,r-1,end-4,2);
  }
 },unit(tx-x,ty-y));
}
function boot(p,x,y,r,c,angle,far,trim){
 const shade=n=>c[Math.max(0,n-(far?1:0))];
 p.within(x,y,()=>{
  const tip=r+5;
  p.poly(K,-r,-3,r,-3,r+2,-1,tip,0,tip+1,4,-r-1,4);
  p.poly(shade(2),-r+1,-2,r,-2,tip,1,tip,2,-r,2);
  p.line(shade(1),-r,2,tip,2);
  p.line(shade(3),0,0,tip-2,0,2);
  p.line(shade(4),1,-1,r+1,-1);
  p.dot(tip-1,1,shade(4));
  if(!far)p.line(trim[3],-r,0,1,0);
 },angle);
}
function biped(p,id,img,left,top,frame){
 const {width:w,height:h}=img,code=id.slice(0,3);
 const [hipX,belt,join,lo,hi,c]=fit[id]||fit[code]||[50,64,85,20,78,hide];
 const heavy=['U01','U08','U10','E03','E11','E15','B01'].includes(code);
 const thin=code==='S02',dash=['U05','U12','E04','E13'].includes(code);
 const r=thin?2:heavy?6:dash?4:5;
 const trim=heavy||id.length===4?bronze:hide;
 const y0=top+round(h*belt*.01)+bob[frame],x0=left+round(w*hipX*.01);
 const length=top+h-1-y0;
 for(const far of [true,false]){
  const offset=far?1:-1;
  const i=(frame+(far?4:0))%8;
  const x=x0+offset*r;
  const fx=x0+round(reach[i]*Math.min(19,length*(heavy?.62:dash?.94:.73)))+offset*2;
  const lift=clearance[i]*length;
  const roll=toe[i],sole=(roll>0?r+5:-r)*Math.sin(roll)+4*Math.cos(roll);
  const fy=top+h-1-round(sole+lift)-(far?1:0);
  // The knee bends towards the direction of travel, never backwards.
  const bend=round(length*(.12+.47*clearance[i])+(i===1?2:0));
  const kx=round((x+fx)*.5)+bend;
  const ky=round((y0+fy)*.5)+(fx>=x?-1:1);
  limb(p,x,y0,kx,ky,c,r,far,false,trim);
  limb(p,kx,ky,fx,fy,c,r-1,far,!thin,trim);
  p.oval(K,kx,ky,r+1,r);
  p.oval(c[far?2:3],kx,ky,r,r-1);
  p.oval(c[far?3:4],kx+1,ky-1,Math.max(1,r-2),Math.max(1,r-3));
  if(!thin)p.line(c[far?4:5],kx,ky-r+2,kx+2,ky-r+2);
  boot(p,fx,fy,r-1,c,roll,far,trim);
 }
 return {join:round(join*h*.01),left:round(w*lo*.01),right:round(w*hi*.01)};
}
function trot(p,img,top,left,n,deer){
 const w=img.width,h=img.height,coat=deer?frost:jet;
 for(const far of [true,false])for(const front of [false,true]){
  const i=(n+(far!==front?4:0))%8;
  const x=left+round(w*(front?.67:.3))+(far?2:-2);
  const y=top+round(h*.64)+bob[n];
  const ax=x+round(reach[i]*h*.21);
  const ay=top+h-4-round(clearance[i]*h*.47)-(far?2:0);
  const kx=round((ax+x)/2)+(front?4:-5),ky=round((y+ay)/2);
  limb(p,x,y,kx,ky,coat,deer?3:4,far,false,coat);
  limb(p,kx,ky,ax,ay,coat,2,far,false,coat);
  p.oval(K,ax+1,ay,deer?3:5,3);
  p.oval(far?bronze[2]:bronze[3],ax+1,ay-1,deer?2:4,2);
  p.dot(ax+2,ay-2,bronze[5]);
 }
 return {join:round(h*.77),left:0,right:w};
}

export function walk(page,id,img,left,top,n){
 const code=id.slice(0,3),w=img.width,h=img.height;
 const animal=code==='E10'||code==='S01';
 const float=['U09','S04','E06'].includes(code);
 const mask=float?null:animal?trot(page,img,top,left,n,code==='S01'):biped(page,id,img,left,top,n);
 // Trailing cloth lags one beat. Ease that delay to zero by the shoulder
 // so the hem and the grip remain attached even on a fast passing step.
 const shoulder=[1,0,0,1,2,2,1,0][n];
 const carry=code==='U05'||code==='E04'||code==='E13'?3:1;
 const rise=float?[-3,-4,-5,-5,-4,-3,-2,-2][n]:bob[n];
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  const px=img.rgb[y*w+x];
  if(px===-1)continue;
  if(mask&&y>=mask.join&&x>=mask.left&&x<mask.right)continue;
  const trail=Math.max(0,1-x/(w*.31));
  const dx=shoulder-1;
  const dy=rise+round(trail*(float?-bob[n]:bob[(n+7)%8]-rise));
  const py=Math.min(top+h-1,top+y+dy);
  page.put(left+x+carry+dx,py,px);
  if(mask&&y===mask.join-1&&x>=mask.left&&x<mask.right)page.put(left+x+carry+dx,py+1,K);
 }
 return [carry+shoulder-1,rise];
}
