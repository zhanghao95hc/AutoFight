import {K,I,W,Page,pens,colors,gold as G,steel as S,ink as N,red as R,ivory as B,leather as T,jade as J,copper as O,green as V,blue as L,violet as P,ice as C,plum as F} from './ink.mjs';
import {mkdirSync} from 'node:fs';
mkdirSync('qa-output/px15',{recursive:true});
// I01–I20, R01–R25, then the campaign's common UI symbols. 32px per icon.
const icons=new Page(9*32,6*32),qc=new Page(9*108,6*108);qc.data.fill(0x1a1b32);
for(let j=0;j<54;j++){
 const p=new Page(32,32);
 p.reset(15,15);
 const [dot,line,chain,poly,oval,gem,orb,at]=pens(p);
 const key=j<20?'I'+(j+1):j<45?'R'+(j-19):'M'+(j-44);
 function block(a,x,y,w,h){
  for(let i=0;i<h;i++)line(i===0?a[4]:i===h-1?a[1]:a[2],x,y+i,x+w-1,y+i);
  line(a[3],x,y+1,x,y+h-2);line(a[0],x+w-1,y+1,x+w-1,y+h-1);
 }
 function gear(a,x,y,r){
  for(let i=0;i<8;i++)at(x,y,()=>block(a,r-2,-2,5,5),i*.7854);
  orb(a,x,y,r);orb(N,x,y,r*.55);gem(a,x,y,r*.35,r*.35);
 }
 function flame(a=O){
  poly(a[1],-3,12,-11,5,-11,-7,-6,-2,1,-14,4,-5,9,-10,11,4,5,11);
  poly(a[2],-3,12,-9,5,-10,-5,-6,1,1,-11,2,-2,9,-7,9,4,5,10);
  poly(a[4],0,12,-7,5,-6,0,-3,3,1,-7,3,2,7,-3,6,6);
  gem(G,0,7,3,6);dot(5,-10,W);
 }
 function bottle(a,tall=false){
  if(tall){
   poly(a[1],-3,-9,4,-9,13,10,-12,10);
   poly(a[3],-7,-2,7,-2,10,8,-10,8);
   line(a[4],-7,-2,7,-2,2);
  }else{orb(a,0,3,10);line(a[4],-6,0,6,0,2);oval(a[5],-5,4,2)}
  block(a,-3,-11,7,7);block(T,-3,-13,7,4);block(G,-5,-10,11,3);
  dot(-6,4,W);line(W,3,3,4,4);
 }
 function mail(a,t){
  poly(a[1],-13,-10,-6,-13,0,-6,6,-13,13,-10,9,5,0,13,-9,5);
  poly(a[2],-11,-9,-7,-11,0,-4,7,-11,11,-9,7,5,0,11,-7,4);
  chain(a[4],[-11,-8,-7,-11,-1,-4,7,-11,10,-8],2);
  chain(a[3],[-8,2,0,8,8,2],2);gem(t,0,1,4,6);
 }
 function bell(a,b){
  orb(a,0,-10,3);orb(a,0,-2,8,9);
  poly(a[2],-7,-3,7,-3,10,7,-10,7);block(a,-12,5,25,4);orb(b,0,10,3);
  gem(b,0,-2,4,5);
 }
 function horn(a,b){
  poly(a[1],-12,4,-2,3,5,-1,9,-12,13,-3,9,7,-4,10,-12,8);
  chain(a[3],[-10,5,-2,5,5,2,10,-7],4);
  chain(a[4],[-10,4,-1,4,5,1,9,-8],2);line(b[2],-6,3,-6,9,3);
  line(b[4],6,-8,13,-2,3);dot(10,-8,W);
 }
 switch(key){
  case 'I1':orb(T,0,0,13);orb(L,0,0,10);orb(G,0,0,6);gem(L,0,0,3,4);break;
  case 'I2':poly(P[1],-7,-11,6,-11,12,9,2,12,-12,8,-5,-3);
   poly(L[2],-7,-10,4,-10,6,7,2,11,-11,8,-6,-4);line(L[4],-7,-10,-11,6,2);
   chain(G[3],[-11,6,0,10,11,6],2);block(B,-9,-11,18,6);gem(G,-1,-7);break;
  case 'I3':case 'R13':
   if(j===2)for(let d of [-1,1])for(let i=0;i<3;i++)line(S[4],8*d,i*5-6,13*d,i*5-9,3);
   mail(j===2?N:C,j===2?R:G);break;
  case 'I4':line(T[2],-11,12,-1,1,4);line(G[4],-11,0,1,12,3);
   poly(R[2],-6,2,6,-11,13,-13,9,-3,-1,7);line(R[4],-5,1,10,-12,2);line(W,-2,5,9,-5);
   gem(R,8,7,3,5);break;
  case 'I5':line(T[3],-12,13,7,-7,4);line(G[4],-6,6,-1,1,3);
   poly(S[2],-4,-1,13,-13,1,4);line(W,-3,-1,12,-13,2);
   chain(R[2],[-3,0,-8,-5,-12,-4],3);break;
  case 'I6':chain(G[3],[-11,-8,2,-4,6,0,1,5,-11,9],3);line(B[4],-11,-7,-11,7);
   line(T[3],-12,1,4,1,5);line(S[4],-10,-1,12,-1,2);chain(S[5],[7,-5,12,-1,7,3],2);break;
  case 'I7':gear(G,0,0,10);break;
  case 'I8':bottle(L);break;
  case 'I9':case 'I14':
   for(let i=0;i<3;i++){oval(T[1],i*2-2,4-i*3,10,6);oval(B[3],i*2-2,3-i*3,10,5);oval(T[1],i*2-2,3-i*3,8,3)}
   if(j===8){line(T[4],4,-3,9,-9,3);gem(O,9,-9,4,5);line(G[5],4,-13,7,-12);dot(13,-5,W)}
   else chain(S[4],[3,-5,3,-10,9,-12,11,-9,9,-6],3);break;
  case 'I10':bell(C,G);break;
  case 'I11':block(B,-6,-11,13,6);block(T,-12,-6,25,17);block(J,-11,-6,22,7);
   line(W,0,-4,0,8,4);line(W,-6,2,6,2,4);break;
  case 'I12':horn(B,V);chain(B[4],[-5,4,-6,-6,-9,-12],3);chain(B[3],[-6,-2,-1,-5,-2,-9],2);break;
  case 'I13':block(N,-8,-12,13,17);block(T,-10,-12,17,5);block(S,-9,1,21,9);
   for(let i=-7;i<11;i+=5)line(S[4],i,9,i,12,2);gem(G,-1,-3);break;
  case 'I15':line(S[2],-10,11,8,-7,6);line(W,-12,10,6,-8,2);line(T[3],-1,2,10,-9,7);line(G[4],5,-13,13,-5,3);break;
  case 'I16':case 'R14':
   if(j===15){block(G,-6,1,13,11);block(B,-4,-4,9,11);gem(O,0,-8,4,6)}
   else{block(S,-12,-10,25,22);block(N,-10,-7,20,19);flame();block(S,-13,8,27,4)}break;
  case 'I17':line(T[4],-8,-11,-8,13,3);poly(R[2],-6,-10,12,-10,7,-4,12,4,-6,4);
   line(R[4],-6,-10,11,-10,2);gem(G,1,-3,4,6);gem(G,-8,-11,2,3);break;
  case 'I18':chain(G[3],[-11,-11,-4,0,0,3,8,-6,10,-11],3);gem(G,0,5,7,8);gem(R,0,5,5,6);break;
  case 'I19':line(T[3],-10,12,10,-10,4);poly(S[2],-8,-7,5,-9,10,3,12,8,6,9,-4,-1,-12,-2);
   chain(W,[-11,-2,-4,-2,5,8,11,8],2);gem(R,3,-4);break;
  case 'I20':case 'R4':
   if(j===19)block(T,-11,-8,23,17);
   for(let d of [-1,1]){block(G,-10,d*10-1,21,4);poly(C[2],-7,d*9,7,d*9,0,0);line(C[5],-7,d*9,-1,0);line(G[4],-4,d*6,4,d*6,2)}
   gem(G,0,0,2,4);break;
  case 'R1':case 'R16':case 'R20':
   block(j===35?L:B,-10,-10,21,22);
   if(j===39){chain(T[2],[-10,-7,0,3,10,-7],2);gem(R,0,4,4,4)}
   else if(j===35){line(G[3],-7,-9,-7,10,2);gem(G,2,0,6,7)}
   else {for(let i=-5;i<6;i+=4)line(T[2],-5,i,5,i);orb(R,6,6,5);block(T,-12,-11,24,5)}
   break;
  case 'R2':for(let d of [-1,1]){orb(G,6*d,0,7,11);gem(d<0?C:P,6*d,0,6,9)}break;
  case 'R3':block(N,-7,0,15,10);block(S,-11,9,23,4);block(S,-12,-3,25,5);gem(R,0,-7,5,7);break;
  case 'R5':case 'M4':
   poly(G[2],-13,-8,-6,-2,0,-12,6,-2,13,-8,9,8,-9,8);chain(G[4],[-12,-7,-6,-1,0,-10,6,-1,12,-7],2);
   block(G,-10,6,21,5);gem(R,0,2,4,6);break;
  case 'R6':for(let i=-1;i<=1;i++){line(B[4],i*5,-12,i*5,3,2);line(V[4],i*5-2,-12,i*5,-9,3)}
   block(T,-8,-3,17,16);block(G,-9,-4,19,5);gem(V,0,6);break;
  case 'R7':bottle(V,true);dot(9,-8,V[5]);oval(V[4],-10,-6,2);break;
  case 'R8':orb(T,0,0,13);orb(G,0,0,10);chain(T[0],[-6,5,-6,-3,6,-3,6,5],3);line(W,-10,-6,10,-6,2);break;
  case 'R9':flame(C);gem(O,0,1);break;
  case 'R10':bell(N,R);line(R[3],-10,9,11,-9,2);break;
  case 'R11':poly(T[1],0,-13,10,-6,6,12,-6,12,-10,-6);chain(G[3],[0,-13,10,-6,6,12,-6,12,-10,-6,0,-13],2);
   line(S[4],0,-7,0,7,2);line(S[4],-5,-3,5,-3,2);break;
  case 'R12':orb(T,0,3,10);block(B,-6,-12,13,6);block(R,-5,-8,11,4);
   oval(W,0,2,6,5);oval(I,-2,2,1);oval(I,2,2,1);line(W,-2,8,2,8,2);break;
  case 'R15':case 'R18':horn(j===34?C:O,G);break;
  case 'R17':bottle(J);gem(C,0,3);break;
  case 'R19':line(T[3],-9,12,8,-6,4);line(S[3],-2,-10,11,2,7);line(W,1,-12,13,0,2);gear(O,-5,-4,5);break;
  case 'R21':gear(J,-5,4,6);gear(G,6,-5,6);break;
  case 'R22':for(let i=0;i<3;i++){chain(C[3],[-11,2+i*4,-6,i*4,1,3+i*4,11,i*4],2)}
   line(T[3],-11,-1,9,-8,6);orb(B,9,-8,4);line(T[1],-8,-1,4,-5);break;
  case 'R23':block(S,-12,-10,25,20);orb(N,0,0,8);gem(G,0,0,5,6);break;
  case 'R24':case 'M3':orb(G,0,0,12);orb(N,0,0,10);for(let i=0;i<4;i++)at(0,0,()=>gem(i===0?R:G,0,-6,3,6),i*1.57);
   gem(C,0,0);break;
  case 'R25':poly(T[3],-12,8,-5,-9,6,-11,12,7);chain(G[4],[-12,8,-5,-9,6,-11,12,7],3);
   for(let i=-5;i<9;i+=4)line(T[1],-6,i,7,i,2);line(G[3],-12,8,12,8,3);break;
  case 'M1':orb(G,0,0,13);orb(O,0,0,9);gem(G,0,0,6,7);line(W,-9,-8,-5,-11,2);break;
  case 'M2':flame();break;
  case 'M5':orb(R,-5,-4,7);orb(R,5,-4,7);poly(R[3],-12,-3,10,-3,0,12);line(R[4],-10,-1,-2,9,2);break;
  case 'M6':mail(L,G);break;
  case 'M7':bell(G,R);break;
  case 'M8':gear(S,0,0,10);break;
  case 'M9':gem(J,0,0,10,14);gem(G,0,0);break;
  default:throw Error(key);
 }
 p.contour();
 icons.stamp(p,j%9*32,Math.floor(j/9)*32);
 qc.stamp(p,j%9*108+5,Math.floor(j/9)*108+5,3);
}
icons.save('assets/pixels/icons.png');qc.save('qa-output/px15/inventory.png');
// Solid 15px profession emblems use a single tint at small sizes.
const seals=new Page(15*9,15);
for(let j=0;j<9;j++){
 const p=new Page(15,15);p.reset(7,7);
 const [dot,line,chain,poly,oval]=pens(p),c=0xffffff;
 switch(j){
  case 0:poly(c,-7,-5,0,-7,7,-5,6,1,3,5,0,7,-3,5,-6,1);break;
  case 1:poly(c,-4,1,3,-6,7,-7,6,-3,-1,4);line(c,-6,-1,1,6,2);line(c,-6,6,-3,3,3);break;
  case 2:line(c,-6,6,4,-4,3);poly(c,-3,-5,7,-7,5,3);break;
  case 3:for(let x of [-6,1])poly(c,x,7,x,-1,x+5,-7,x+4,1);break;
  case 4:poly(c,0,-7,3,-3,7,0,3,3,0,7,-3,3,-7,0,-3,-3);break;
  case 5:line(c,-6,0,6,0,5);line(c,0,-6,0,6,5);break;
  case 6:line(c,-5,0,5,-5,5);oval(c,0,4,3);break;
  case 7:poly(c,-7,-6,-3,-1,0,-7,3,-1,7,-6,6,5,-6,5);line(c,-5,7,5,7);break;
  case 8:poly(c,0,-7,7,0,0,7,-7,0);break;
 }
 seals.stamp(p,15*j,0);
}
seals.save('assets/pixels/seals.png');
