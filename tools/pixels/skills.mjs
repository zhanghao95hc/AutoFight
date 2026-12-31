// Hand-drawn in the same integral grid as the board. Each row plays once.
// Motion is drawn into ten frames, including recovery into broken highlights.
import {Page,pens,ice as C,violet as V,copper as O,gold as G,red as R,green as L,jade as J,blue as B,plum as P,ivory as A} from './ink.mjs';
import {mkdirSync} from 'node:fs';
mkdirSync('qa-output/px16',{recursive:true});
const groups=[B,G,C,J,R,L,O,O,C,G,V,P,G,V,J,G,R,O,O,O,R,G,C,J,G,O,J,C,V,C,J,O,O,C];
const N=groups.length, atlas=new Page(640,64*N);
const contact=new Page(6*128,Math.ceil(N/6)*128);
contact.data.fill(0x192439);
const PI=Math.PI;
for(let id=0;id<N;id++)for(let frame=0;frame<10;frame++){
 const p=new Page(64,64);
 p.reset(31,31);
 const [dot,line,chain,poly,oval,gem,orb,at]=pens(p);
 const c=groups[id], t=frame/9, grow=Math.sin(Math.min(1,t*2)*PI/2), tail=Math.max(0,(t-.56)/.44);
 const size=1-.65*tail;
 // Pencil lines with a thicker coloured border, an incandescent inner thread and a sharp tip.
 function glint(x,y,a=4,q=c){
  a=Math.max(1,Math.round(a));
  poly(q[3],x-a,y,x-1,y-1,x,y-a-2,x+1,y-1,x+a,y,x+1,y+1,x,y+a+2,x-1,y+1);
  line(q[5],x-a*.5,y,x+a*.5,y);
  line(q[5],x,y-a*.8,x,y+a*.8);
 }
 function stroke(q,pts,w=2){
  chain(q[1],pts,w+2);chain(q[3],pts,w+1);chain(q[5],pts,Math.max(w-1,1));
 }
 function arc(x,y,r,h,start,end,q=c,w=2){
  const pts=[];
  for(let i=0;i<=24;i++){
   const a=start+(end-start)*i/24;
   pts.push(x+Math.cos(a)*r,y+Math.sin(a)*h);
  }
  stroke(q,pts,w);
 }
 function rays(n,offset,fn){
  for(let j=0;j<n;j++)at(0,0,()=>fn(j),offset+PI*2*j/n);
 }
 function dart(x1,x2,w,q=c){
  const k=x2-(x2-x1)*.30;
  poly(q[1],x1,0,k,-w,x2,0,k,w);
  poly(q[3],x1+2,0,k,-w+1,x2-2,0,k,w-1);
  poly(q[4],x1+5,0,k,-w+1,x2-2,0);
  line(q[5],x1+6,0,x2-3,0,2);
 }
 function petal(x,y,len,w,q=c){
  poly(q[1],x,y,x+len*.3,y-w,x+len,y-w*.6,x+len*.75,y+w*.4,x+len*.35,y+w);
  poly(q[3],x+2,y,x+len*.38,y-w+1,x+len-2,y-w*.6,x+len*.4,y+w-1);
  line(q[5],x+2,y,x+len*.77,y-w*.39);
 }
 function blaze(x,y,k,q=c){
  at(x,y,()=>{
   poly(q[1],-9,3,-10,-7,-5,-4,0,-18,3,-7,8,-11,8,1,4,6,-4,6);
   poly(q[3],-7,2,-8,-4,-4,-1,0,-14,2,-4,6,-7,6,1,3,5,-4,5);
   poly(q[5],-4,2,0,-7,4,1,2,4,-2,4);
  },k);
 }
 function comet(x,y,q){
  poly(q[1],x-31,y+1,x-3,y-8,x+6,y-5,x+9,y,x+4,y+6,x-5,y+7);
  poly(q[3],x-26,y,x,y-6,x+6,y,x,y+5);
  poly(q[5],x-14,y,x,y-3,x+4,y,x,y+3);
 }
 function slash(x,y,angle,mirror,q,w){
  at(x,y,()=>{
   const gap=w*size;
   poly(q[1],-12,-21,4,-15,14,-6,17,2,10,13,-10,20,5-gap,9,12-gap,0,4-gap,-10);
   poly(q[3],-8,-19,5,-13,14,-4,15,2,8,12,-6,18,8-gap,8,13-gap,0,5-gap,-11);
   chain(q[5],[-6,-18,5,-12,12,-5,14,2,7,12,-5,17],2);
   glint(12,-8+18*t,3,q);
  },angle,mirror);
 }
 const s=9+13*grow+3*tail;
 // Leave the victim's face visible. The strongest lines sweep across a rim.
 if(id<24&&frame<9)switch(id){
  case 0: // Bastion: twin gilded rim and four-pointed boss
   at(0,6-8*grow,()=>{
    const edge=[0,-19,17,-12,14,8,0,21,-14,8,-17,-12,0,-19];
    stroke(G,edge,2);stroke(C,[0,-13,11,-9,9,6,0,13,-9,6,-11,-9,0,-13],1);
    glint(0,-1,7,G);
   });break;
  case 1: // a crescent followed by a second rising blade
   slash(-2,0,-1.4+2.3*t,1,G,8);
   arc(-1,1,s+2,s+2,-2.2+2*t,.21+2*t,R,1);break;
  case 2: // armour splitter
   dart(-25,14+t*12,8);
   for(const sign of [-1,1])at(-3+9*t,0,()=>stroke(G,[-5,sign*16,7,sign*10,12,sign*3],2));
   glint(10+11*t,0,4);break;
  case 3:
   for(const d of [-1,0,1])at(-7,0,()=>dart(-17,17+12*grow,4,d?J:G),d*(.24+.46*t));
   arc(-8,0,21,22,-.71,.71,J,1);break;
  case 4: // alternating blades
  case 16:
  case 22:
   for(const d of [-1,1]){
    const a=id===16?.39:id===22?.65:.88;
    const x=d*3;
    at(x,0,()=>{dart(-24,23,5,d>0?c:A);glint(8+d*4,0,3)},d*a+(t-.45)*.26);
   }
   if(id===16){for(const d of [-1,1])at(0,0,()=>petal(3,-2,19,6),-.45,d)}
   if(id===22)arc(0,0,s+2,s+2,.26,2.8,C,1);
   if(id===4)stroke(R,[-12,13,0,20,12,13],2);
   break;
  case 5:
  case 14:
   arc(0,9,s,6,0,PI*2,J,1);
   if(id===5){
    rays(6,t*.83,()=>petal(5,0,s-4,6));
    gem(G,0,0,6,9);
   }else{
    for(const d of [-1,1])
     for(let j=0;j<3;j++)stroke(J,[d*5,12-j*8,d*16,7-j*8],1);
    line(L[2],-10,-3,10,-3,8);line(L[2],0,-13,0,7,8);
    line(L[5],-9,-3,9,-3,4);line(L[5],0,-12,0,6,4);
   }
   break;
  case 6:
   for(let j=0;j<3;j++){
    const a=2*PI*j/3+1.6*t;
    const x=Math.cos(a)*(s-6),y=Math.sin(a)*(s-9);
    blaze(x,y+2,a*.24);arc(x,y+2,10,5,.1,PI-.1,G,1);
   }
   glint(0,0,6,G);break;
  case 7:
   arc(0,7,s+2,7,.12,PI*2-.13,O,2);
   rays(9,.35*t,i=>dart(5+t*8,s+(i%3)*2,5*size,i%2?O:G));
   glint(0,0,7);break;
  case 8: // snowflake with a hollow centre
   rays(6,.13+.68*t,()=>{
    stroke(C,[5,0,s,0],2);
    for(const d of [-1,1])stroke(C,[s-11,0,s-6,d*6],1);
    gem(C,s,0,4,3);
   });
   arc(0,0,8,8,0,2*PI,B,1);break;
  case 9:
  case 15:
   for(let k=0;k<2;k++){
    let r=s+1-k*6;
    for(let d of [0,PI])arc(0,0,r,r*.89,d-.8,d+.8,k?G:O,1);
   }
   if(id===9){
    gem(G,0,1,7,13);glint(0,-2,4);
   }else{
    poly(G[2],-12,7,-8,0,-7,-9,0,-14,7,-9,8,0,12,7);
    stroke(G,[-12,7,-8,0,-7,-9,0,-14,7,-9,8,0,12,7],1);
    line(G[5],-10,6,10,6,3);orb(G,0,10,3);
   }
   break;
  case 10:
   for(const d of [-1,1])at(0,3,()=>{
    stroke(V,[-16,0,-11,9,16,16],3);
    orb(A,16,16,3);orb(A,18,12,3);
   },0,d);
   at(0,5-9*grow,()=>{
    oval(V[2],0,-2,12,11);oval(V[4],0,-3,10,9);
    poly(A[4],-7,1,7,1,6,11,-6,11);
    for(const d of [-1,1]){
     oval(V[0],5*d,-1,4,4);dot(5*d,-1,V[5]);line(V[1],d*2,7,d*2,11);
    }
    gem(V,0,-9,3,4);
   });break;
  case 11:
   slash(0,0,-1.3+2*t,-1,P,11);
   arc(2,1,22,23,1+2*t,3.6+2*t,V,2);gem(P,0,0,3,8);break;
  case 12:
   for(let k=0;k<4;k++){
    let a=k*PI/2;
    arc(0,0,s-3,s-3,a+.24,a+1.36,G,1);
   }
   rays(4,0,()=>dart(7,25,3));
   glint(0,0,5,R);break;
  case 13:
   arc(0,0,s,s,0,PI*2,V,2);
   at(0,0,()=>dart(-23,23,5,A),-PI/4);
   for(const d of [-1,1])gem(V,8*d,8*d,3,5);break;
  case 17:
   arc(0,9,s+2,9,0,PI*2,O,2);
   for(const d of [-1,1])blaze(d*12,6,d*.41,R);
   blaze(0,-3,0);break;
  case 18:
  case 21:
   at(0,-6+grow*9,()=>{
    if(id===21){
     stroke(G,[-13,-13,0,-2,13,-13],4);stroke(G,[-13,-23,0,-12,13,-23],3);
    }else dart(-22,4,8,O);
   },id===18?PI/2:0);
   for(let d of [-1,1])at(0,0,()=>{
    stroke(c,[0,6,8,8,14,3,25,6],2);
    dart(4,21+4*t,4,G);
    gem(c,13+s*.4,-7-7*t,2,5);
   },0,d);
   break;
  case 19:
   for(let k=0;k<3;k++)at(0,0,()=>blaze(0,-8,grow*.16,O),2*k*PI/3+t);
   gem(R,0,0,4,7);break;
  case 20:
   for(let d of [-1,1])at(0,0,()=>{
    for(let i=0;i<3;i++)at(0,0,()=>dart(4,25-i*4,6,i%2?R:O),-.9+i*.49+t*.3);
   },0,d);
   glint(0,3,6);break;
  case 23:
   for(let d of [-1,1])at(0,9*d,()=>{dart(-23,23,5,d>0?J:C);stroke(G,[-12,-5,-5,0,-12,5],1)});
   glint(6,0,3,G);break;
 }
if(id<24){
  // Fragments outlive the principal trail, drifting outwards, never flashing back.
  rays(7,.23*id+.11*t,j=>{
   const r=12+14*t+(j*7%3);
   if((j+id)%3===0)glint(r,0,Math.max(1,3-2*t),j%2?c:G);
   else line(c[(j%3)+2],r-2,0,r,0,frame<8?2:1);
  });
 }else if(id<29){
  // Concentration, one of five families. Inward-moving motes end in a small flare.
  const radius=22-12*t;
  const count=[4,3,5,6,4][id-24];
  rays(count,t*.95+(id-24)*.32,j=>{
   if(id===26)petal(radius-3,0,9,3);
   else if(id===25)at(radius+2,0,()=>blaze(0,0,PI/2,O),PI);
   else if(id===28)stroke(V,[radius+3,-4,radius-2,0,radius+3,4],2);
   else gem(c,radius,0,5,id===27?2:3);
   dot(radius+7,0,c[4]);
  });
  glint(0,0,1+t*6);
 }else{
  const x=12+2*Math.sin(t*PI);
  for(const d of [-1,1]){
   line(c[3],-24+5*t,9*d,x-6,3*d,2);
   line(c[5],-25+2*t,6*d,x-3,2*d);
   gem(c,-17+5*t,10*d,3,2);
  }
  if(id===29)dart(-26,27,7,C);
  if(id===30)for(let d of [-1,0,1])at(-3,0,()=>dart(-18,21-(d?6:0),4,d?J:G),d*.49);
  if(id===31)comet(x,0,O);
  if(id===32){comet(x,0,O);orb(G,x,0,9);orb(O,x,0,6);glint(x-2,-2,4)}
  if(id===33){
   dart(-17,26,9,B);gem(C,10,0,13,7);glint(7,-4,4);
  }
  glint(-10+19*t,3,3);
 }
 p.contour(0x20132d);
 if(!p.data.some(x=>x>=0))throw Error('empty '+[id,frame]);
 atlas.stamp(p,frame*64,id*64);
 if(frame===4)contact.stamp(p,id%6*128,Math.floor(id/6)*128,2);
}
atlas.save('assets/pixels/skills.png');
contact.save('qa-output/px16/glyphs.png');
