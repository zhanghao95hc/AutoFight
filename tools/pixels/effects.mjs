import {K,I,W,Page,pens,colors,gold as G,steel as S,ink as N,red as R,ivory as B,leather as T,jade as J,copper as O,green as V,blue as L,violet as P,ice as C,plum as F} from './ink.mjs';
// Row numbers match BoardFX.Spark. Projectiles face right in authored space.
const sheet=new Page(48*6,48*26);
for(let id=0;id<26;id++)for(let n=0;n<6;n++){
 const p=new Page(48,48);
 p.reset(23,23);
 const [dot,line,chain,poly,oval,gem,orb,at]=pens(p);
 const t=n/5,r=6+9*t,f=Math.sin(t*Math.PI);
 const rays=(count,fn,a=0)=>{for(let i=0;i<count;i++)at(0,0,()=>fn(i),a+i*Math.PI*2/count)};
 function spark(x,y,c,q=3){
  line(c[3],x-q,y,x+q,y);line(c[4],x,y-q-1,x,y+q+1);
  line(c[5],x,y-1,x,y+1,2);
 }
 function streak(wide,near,far,c){
  poly(c[2],near,0,far-8,-wide,far,0,far-8,wide);
  poly(c[4],near+1,0,far-7,-wide*.65,far-1,0,far-7,wide*.65);
  line(c[5],near+10,0,far-3,0,2);
 }
 function ring(c,d,layers=2,angle=0){
  const pts=[0,-d,d*.71,-d*.71,d,0,d*.71,d*.71,0,d,-d*.71,d*.71,-d,0,-d*.71,-d*.71,0,-d];
  at(0,0,()=>{chain(c[2],pts,layers+1);chain(c[4],pts,layers)},angle);
 }
 function slash(c,q){
  at(0,0,()=>{
   poly(c[2],-12,-20,7,-14,16,-5,16,5,8,13,-14,20,1,10,6,2,5,-7);
   poly(c[4],-9,-19,6,-12,13,-6,15,2,11,9,-5,16,5,8,8,0,4,-10);
   chain(c[5],[-4,-16,7,-10,11,-6,13,1,10,7,3,12],2);
   chain(c[3],[-4,-9,1,-5,3,0,-1,6]);
   spark(12,2-8*t,c,3);
  },q);
 }
 switch(id){
  case 0: rays(7,i=>streak(i%2?1:3,r*.2,r+5+i%3,G),t);break;
  case 1:
   // The heavy sword drives straight down, leaving a split at the contact.
   at(0,-4+4*t,()=>streak(6,-18,16,L),Math.PI*.5);
   for(let d of [-1,1]){
    chain(C[3],[0,9,9*d,14,18*d,11],3);
    line(W,5*d,11,12*d,13,2);
    gem(L,12*d,5-n,2,4);
   }
   break;
  case 2: rays(6,i=>{line(C[4],1,0,r+4,0,2);chain(W,[r,-4,r-3,0,r,4])},t);break;
  case 3:
   at(0,9-6*t,()=>{
    poly(R[2],-3,7,-12,-3,-12,-13,-7,-7,-1,-22-4*f,4,-8,11,-18,11,-2,6,6);
    poly(O[3],-4,6,-10,-7,-6,-4,0,-17-3*f,3,-3,9,-11,8,0,4,6);
    poly(G[4],0,6,-6,-3,-2,-1,1,-11,2,-2,6,-5,4,3);
    gem(G,0,2,2,4);
   });
   spark(-14,-6-n,G,2);spark(14,-14-n,R,2);break;
  case 12:
   rays(9,i=>{
    const q=5+r*(i%2?.7:1);
    poly(R[2],1,-2,q,-5,q-3,0,q+2,4,4,2);
    poly(O[3],1,-1,q-1,-4,q-6,0,q,3,4,2);
    line(G[4],2,0,q-6,-1,2);
    dot(q+3,-2,W);
   },.15*t);
   oval(W,0,0,4+2*f);spark(-7,3,G);break;
  case 4:
   for(let j=0;j<3;j++){
    const x=[-12,0,12][j],y=[6,-4,3][j]-n;
    const size=j===1?7:4;
    line(J[2],x-size,y,x+size,y,size);line(J[2],x,y-size,x,y+size,size);
    line(J[4],x-size+1,y,x+size-1,y,size-2);line(J[4],x,y-size+1,x,y+size-1,size-2);
    line(J[5],x,y-size,x,y,2);
   }
   spark(-9,-12-n,J);spark(7,12-n,V);break;
  case 5:
   for(let c=0;c<2;c++){
    const h=14+n*.7-c*5;
    chain(c?W:L[3],[0,-h,-h,-h*.7,-h*.8,h*.4,0,h,h*.8,h*.4,h,-h*.7,0,-h],c?1:3);
   }
   gem(C,0,0,5,8);spark(-14,-11,C);break;
  case 6: slash(G,-.12+f*.17);break;
  case 7:
   for(let i of [-1,1])at(0,0,()=>streak(4,-20,19+2*f,i===1?F:C),i*.84);
   spark(0,0,F,4);break;
  case 8:
   for(let d of [-1,1]){
    at(2,0,()=>{
     chain(G[2],[2,-r-5,10,-r,14,-6,14,6,10,r,2,r+5],4);
     chain(G[5],[2,-r-5,10,-r,14,-6,14,6,10,r,2,r+5],2);
    },0,d);
   }
   line(G[3],-12,0,9,0,4);spark(1,0,G,7);break;
  case 9: streak(3,-21,22,C);chain(W,[1,-9,10,0,1,9],2);line(C[4],-15,6,0,6);line(C[4],-10,-5,0,-5);break;
  case 10:
   for(let j=-1;j<2;j++)at(0,9,()=>{
    gem(C,0,-10-f*2,4,j===0?14:10);
    line(C[5],-1,-16,1,-8,2);
   },j*(.42+t*.3));
   spark(-14,-3-n,C);spark(10,7,C);break;
  case 11: ring(P,r+3,2,.22+t);rays(3,i=>gem(P,0,-r,5,7),t);gem(P,0,0,3,5);break;
  case 13:
   line(S[4],-17,0,8,0,3);line(G[3],-16,1,8,1,2);
   poly(G[3],2,-5,18,0,2,5,6,0);chain(W,[3,-4,17,0,2,2],2);
   for(let d of [-1,1])line(C[4],-17,-4*d,-12,0,2);
   line(C[3],-20,0,-17,0);break;
  case 14: streak(7,-20,11,R);oval(R[2],5,0,8);oval(O[3],6,0,7);oval(G[5],7,-1,4);spark(-10,-4+4*f,G);break;
  case 15:
   chain(O[3],[-7,-4,-12,-9,-17,-8],3);spark(-17,-8,R);
   orb(N,1,0,10);chain(G[3],[-5,-8,0,-3,2,3,-1,9],3);
   line(W,4,-6,7,-4,2);break;
  case 16: streak(6,-16,18,C);poly(C[3],-6,0,0,-6,16,0,0,6);line(C[5],-6,-1,14,0,2);spark(-4,0,C);break;
  case 17:
   for(let j of [-1,1])at(-10,1,()=>{
    poly(J[2],0,0,10,-8,23,-5,12,2);poly(V[4],0,0,10,-5,23,-5,12,1);line(W,4,0,18,-4);
   },j*(.26+.14*f));
   spark(-8,0,J);break;
  case 18:
   rays(5,i=>{at(r,0,()=>gem(S,0,0,4,2),i*.84);dot(r+4,2,W)},.65*t);break;
  case 19: slash(P,.45*t);chain(P[4],[-7,-11,-1,-6,0,0,-3,7,-11,12],2);break;
  case 20: ring(G,r,2);ring(G,r+5,1);gem(G,0,0,3,6);break;
  case 21:
   for(let d of [-1,1])at(0,0,()=>{
    chain(J[3],[2,8,9,0,10,-6,8,-r-3],4);chain(V[5],[2,8,9,0,10,-6,8,-r-3],2);
    chain(V[4],[10,-2,15,-5,16,-11],2);
   },0,d);
   gem(J,0,1,4,6);break;
  case 22:for(let i of [-1,1])at(0,i*6,()=>streak(3,-18,19,C),.12*i);break;
  case 23:
   for(let i=-1;i<=1;i++)at(i*6,i*4,()=>streak(2,-r-2,14,F),-1.12);break;
  case 24: ring(P,r+3,1,.22);oval(B[4],0,-2,8,7);line(B[4],-4,5,4,5,4);
   for(let d of [-1,1]){oval(P[1],d*4,-1,2);dot(d*4,-1,P[4]);line(P[2],d*2,5,d*2,7)} break;
  case 25:for(let i of [-1,1])at(0,0,()=>slash(R,.32),0,i);break;
 }
 sheet.stamp(p,n*48,id*48);
}
sheet.save('assets/pixels/sparks.png');
