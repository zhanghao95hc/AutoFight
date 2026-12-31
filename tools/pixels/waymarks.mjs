// Route stations in march order, followed by party, lock, unlock, reroll and loot.
// Can be rebuilt separately with node tools/pixels/waymarks.mjs.
import {Page,pens,K,W,gold as G,red as R,leather as L,steel as S,
        blue as B,jade as J,ivory as V} from './ink.mjs';

const sheet=new Page(144,48);
for(let i=0;i<12;i++){
 const p=new Page(24,24);
 p.reset(12,12);
 const [dot,line,chain,poly,oval,gem,orb,at]=pens(p);
 switch(i){
  case 0: // pennant
   line(L[1],-6,-7,-6,9,3);line(G[4],-7,-7,-7,9);
   poly(R[1],-5,-7,1,-8,9,-6,6,-2,9,2,2,0,-5,2);
   poly(R[2],-5,-6,1,-7,7,-5,4,-3,7,0,1,-1,-5,0);
   chain(R[4],[-5,-7,1,-8,8,-6]);gem(G,0,-4,2,3);gem(G,-6,-9,2,2);
   break;
  case 1: // fork in the road
   line(L[1],0,-8,0,9,4);line(L[4],-1,-8,-1,9);
   for(const d of [-1,1])at(0,d*4,()=>{
    const a=d<0?G:J;
    poly(a[1],-9,-3,5,-3,9,0,5,3,-9,3);
    poly(a[3],-9,-3,5,-3,9,0,5,1,-9,1);
    line(a[4],-9,-3,5,-3);dot(0,-1,L[1]);dot(0,0,W);
   },0,-d);
   break;
  case 2: // sealed letter
   poly(V[2],-10,-6,9,-6,9,6,-10,6);
   poly(V[4],-10,-6,9,-6,9,4,-10,4);
   chain(V[2],[-10,5,0,-1,9,5]);chain(V[1],[-10,-5,0,2,9,-5]);
   chain(W,[-9,-5,0,1,8,-5]);line(W,-9,-6,8,-6);
   poly(R[2],-2,1,2,1,3,9,0,7,-3,9);orb(R,0,2,3);dot(0,1,W);
   break;
  case 3: // crossed blades
   for(const d of [-1,1])at(0,0,()=>{
    line(K,-7,7,7,-7,5);line(L[3],-8,8,-4,4,2);
    poly(S[2],-6,2,5,-9,9,-10,8,-6,-2,5);
    poly(S[4],-5,2,5,-8,9,-10,-4,4);
    line(W,-4,1,5,-8);line(G[2],-7,0,0,7,3);
    line(G[4],-7,-1,0,6);gem(G,-8,8,2,2);
   },0,d);
   break;
  case 4: // bounty
   for(const d of [-1,1])poly(R[3],d*4,-3,d*9,-9,d*8,-2,d*4,1);
   oval(V[2],0,-1,7);oval(V[4],0,-2,6);
   line(V[3],-4,6,4,6,4);
   for(const d of [-1,1]){
    oval(K,d*3,0,2);dot(d*3,0,R[3]);line(V[1],d*2,6,d*2,7);
   }
   gem(G,0,-7,3,4);line(K,0,3,0,4);
   break;
  case 5: // tent
   line(L[4],-2,-9,3,-2,2);line(L[4],2,-9,-3,-2,2);
   poly(L[1],0,-6,10,7,-10,7);poly(G[3],0,-6,8,5,-9,5);
   poly(L[3],0,-6,8,5,0,5);poly(K,0,-2,4,7,-4,7);
   line(W,-9,5,0,-6);line(G[4],0,-2,4,6);
   gem(R,0,7,2,3);dot(0,7,W);
   break;
  case 6: // keep
   for(const x of [-7,7,0])at(x,x?1:-4,()=>{
    line(S[2],0,-2,0,7,6);line(S[3],-2,-1,-2,7,2);
    poly(B[3],-4,-2,0,-8,4,-2);line(B[4],-4,-2,0,-8);
    line(G[3],-4,-2,4,-2);line(K,0,0,0,2);
   });
   line(S[3],-5,5,5,5,6);line(S[4],-5,2,5,2);
   oval(K,0,6,2,3);line(G[3],0,5,0,7);
   break;
  case 7: // company
   for(const [x,y,c] of [[-6,1,B],[6,1,B],[0,4,J]]){
    oval(K,x,y,5,6);oval(c[2],x,y+1,4,4);oval(c[4],x,y,3,2);
    oval(K,x,y-6,4);oval(c[3],x,y-6,3);oval(c[5],x-1,y-7,2);
   }
   break;
  case 8:case 9:{
   const c=i===8?G:J;
   const hook=[-5,-1,-5,-6,-2,-9,2,-9,5,-6,5,i===8?-1:-4];
   chain(S[2],hook,4);chain(S[4],hook,2);
   line(c[1],-3,3,4,3,11);line(c[3],-4,2,4,2,9);
   line(c[4],-7,-2,7,-2);line(c[2],-7,6,7,6);
   oval(K,0,1,2);line(K,0,2,0,5,2);
   break;
  }
  case 10: // reroll
   for(const angle of [0,Math.PI])at(0,0,()=>{
    chain(J[2],[-8,0,-7,-4,-3,-7,2,-7,6,-4],3);
    chain(J[4],[-9,-1,-7,-5,-3,-8,2,-8,6,-5]);
    poly(J[3],0,-2,8,-9,8,-2);line(J[5],1,-2,8,-9);
   },angle);
   break;
  case 11: // supply chest
   line(L[1],-3,1,4,1,13);line(L[3],-5,0,5,0,9);
   chain(G[4],[-9,-1,-9,-4,-6,-7,6,-7,9,-4,9,-1]);
   for(const x of [-7,7])line(G[3],x,-5,x,6,2);
   line(K,-9,0,9,0,2);line(G[4],-8,-2,8,-2);gem(G,0,1,4,4);dot(0,1,W);
   break;
 }
 p.contour();
 sheet.stamp(p,i%6*24,Math.floor(i/6)*24);
}
sheet.save('assets/pixels/waymarks.png');
