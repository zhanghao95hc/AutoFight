import {K,I,W,Page,pens,colors,gold as G,steel as S,ink as N,red as R,ivory as B,leather as T,jade as J,copper as O,green as V,blue as L,violet as P,ice as C,plum as F} from './ink.mjs';
// 32-square terrain stamps, drawn at the same texel density across the board.
const tiles=new Page(96,96);
let seed=257;
function rng(n){seed=(Math.imul(1664525,seed)+1013904223)>>>0;return Math.floor(seed/4294967296*n)}
for(let i=0;i<9;i++){
 const p=new Page(32,32),[dot,line,chain,poly,oval,gem,orb,at]=pens(p);
 const a=colors(['415e51 627c55 738955 92a660 b8b575','765843 9e7753 b38e65 c49963 e1b881','414461 5a6680 627789 798598 93abb0','523748 6c4c48 865f50 a67359 c68e56','513243 734245 814f4c 85564d a96350','683939 935338 ab6846 c18049 e3a260','38584a 517855 66904c 9db052 e6d47d','292541 363951 494356 706988 d1c4a1','122c44 205171 327492 42a1aa b8ebce'][i]);
 p.data.fill(a[2]);
 for(let j=0;j<24;j++){
  const x=rng(32),y=rng(32);
  line(a[rng(3)+1],x,y,x+rng(4)+1,y);
 }
 if(i===0||i===6){
  for(let j=0;j<(i===6?35:6);j++){
   const x=rng(32),y=rng(32);
   line(a[1],x-2,y,x+2,y);
   chain(a[3],[x-2,y-2,x,y,x+1,y-3]);
   if(j%4===1)dot(x+1,y-3,a[4]);
  }
  if(i===6)for(let d=-1;d<2;d++)at(16,17,()=>{
   poly(a[0],0,6,-3,-5,0,-10,3,-4);line(V[5],0,3,0,-7,2);
  },d*.69);
 }
 if(i===1||i===4)for(let j=0;j<7;j++){
  const x=rng(32),y=rng(32);
  chain(a[1],[x,y,x+2,y-1,x+4,y]);dot(x+1,y-1,a[3]);
 }
 if(i===2||i===3||i===7){
  for(let j=0;j<2;j++){
   line(a[1],0,j*16,31,j*16);
   line(a[1],9+j*13,j*16,9+j*13,16+j*16);
   line(a[3],11+j*13,j*16+1,17+j*13,j*16+1);
  }
  if(i===3)for(let x of [3,28])for(let y of [3,28]){oval(a[0],x,y,1);dot(x,y-1,a[4])}
  if(i===7)for(let d of [-1,1]){line(K,6,16-10*d,26,16+10*d,5);line(W,6,16-10*d,26,16+10*d,3)}
 }
 if(i===5||i===8)for(let j=0;j<18;j++){
  const x=rng(31),y=rng(32);line(a[1+rng(4)],x,y,x+2+rng(12),y);
 }
 for(let j=1;j<31;j++){
  dot(j,0,a[3]);dot(0,j,a[3]);dot(j,31,a[0]);dot(31,j,a[0]);
 }
 tiles.stamp(p,i%3*32,Math.floor(i/3)*32);
}
tiles.save("assets/pixels/tiles.png");

// A 4-frame windmill, fluttering banners, pulsing furnace & animated flame.
const land=new Page(4*64,20*64);
for(let i=0;i<20;i++)for(let n=0;n<4;n++){
 const p=new Page(64,64),[dot,line,chain,poly,oval,gem,orb,at]=pens(p);
 p.reset(32,60);
 let flicker=[0,2,-1,1][n];
 function box(c,x,y,w,h){for(let j=0;j<h;j++)line(c,x,y+j,x+w-1,y+j)}
 function block(t,x,y,w,h){
  box(K,x-1,y-1,w+2,h+2);box(t[1],x,y,w,h);box(t[2],x,y,w-2,h-1);box(t[3],x+1,y,w-3,1);
 }
 function flame(x,y,z=1){
  at(x,y,()=>{
   poly(R[2],-6,0,-8,-10,-5,-7,flicker,-16-flicker,6,-4,4,0);
   poly(O[3],-5,0,-4,-5,flicker,-11,2,-6,6,-9,4,0);
   poly(G[5],-2,0,0,-7+flicker,2,0);dot(3,-13-flicker,W);dot(-5,-15+n,R[4]);
  },0,z);
 }
 if(i===0||i===1){
  const a=colors(i===0?'162333 183946 24504f 327160 55965f 99bf72':'302036 5a2837 9b4135 ca6030 ea972b f7cc67');
  block(T,-3,-25,7,25);
  for(let j=0;j<4;j++){
   const y=-8-j*11,h=22-j*3;
   poly(a[0],-h,y,0,y-25,h,y,2,y+5);
   for(let k=-4;k<=4;k++){
    const x=Math.floor(k*h/4.5),z=y-Math.abs(k)*1.25;
    poly(a[1+Math.abs(k)%2],x-5,z,x*.68,z-9,x+5,z,x,z+4);
    chain(a[x<0?3:2],[x-3,z+1,x,z+2,x+3,z],2);
    line(a[4],x-2,z-3,x+1,z-4);
   }
  }
  poly(a[3],-10,-45,0,-58,8,-46,-2,-43);
  line(a[5],-4,-52,0,-58,2);
 }else if(i===2||i===3){
  const a=i===2?J:R;
  block(T,-1,-52,3,53);gem(G,0,-54,3,5);block(G,-14,-49,29,3);
  for(let y=0;y<29;y++){
   const x=Math.round(Math.sin(.18*y+n*1.57)*y*.09);
   line(a[1],x-10,y-45,x+10,y-45);line(a[2],x-9,y-45,x+6,y-45);
   dot(x-8,y-45,G[3]);dot(x+8,y-45,G[3]);
  }
  for(let d of [-1,1])poly(a[2],0,-17,10*d,-18,10*d,-10);
  gem(G,0,-32,6,8);gem(a,0,-32,3,5);
 }else if(i===4||i===5){
  const a=i===4?S:T;
  for(let j=0;j<5;j++){
   const x=[-13,3,15,-6,8][j],y=[-8,-15,-7,-5,-3][j];
   poly(a[0],x-10,y,x-7,y-9,x+2,y-12,x+10,y-5,x+9,y+4,x-6,y+4);
   poly(a[1],x-10,y,x-7,y-8,x+2,y-11,x+6,y-3,x+3,y+1,x-5,y+3);
   poly(a[2],x-10,y,x-7,y-8,x+2,y-11,x+5,y-7,x-4,y-5);
   line(a[3],x-7,y-8,x+1,y-11);
  }
 }else if(i===6){
  block(T,-13,-33,27,35);
  for(let x=-11;x<13;x+=5)line(R[2],x,-32,x,0,4);
  for(let y of [-30,-5])block(N,-15,y,31,5);
  oval(K,0,-33,15,5);oval(T[2],0,-34,13,4);oval(I,0,-34,9,2);
  gem(G,0,-15,7,8);gem(R,0,-15,4,6);flame(4,-34);
 }else if(i===7){
  block(S,-13,-33,27,34);block(N,-16,-38,33,6);
  for(let d of [-1,1])block(G,10*d-1,-32,3,27);
  flame(0,-39);gem(G,0,-20,5,7);
 }else if(i===8){
  poly(T[1],-16,0,-8,-37,8,-37,17,0);
  poly(B[3],-13,-1,-7,-37,5,-37,10,-1);
  for(let y of [-20,-3])block(T,-14,y,29,3);
  block(T,-5,-14,9,14);box(I,-3,-12,5,12);
  poly(R[1],-19,-34,0,-52,18,-34);poly(R[3],-18,-35,0,-51,7,-35);
  for(let d=0;d<4;d++)at(0,-32,()=>{
   block(B,7,-2,19,6);line(T[1],0,-2,27,-2,2);
   for(let j=10;j<26;j+=5)line(T[3],j,-2,j,3);
  },n*Math.PI/8+d*Math.PI/2);
  orb(T,0,-32,5);
 }else if(i===9||i===10||i===11){
  const a=i===9?S:N;
  block(a,-20,-42,41,42);
  for(let j=0;j<5;j++)for(let x=-18+(j%2)*4;x<12;x+=10)block(a,x,-32+6*j,9,5);
  for(let x of [-15,15])block(T,x-2,-40,5,41);
  if(i===9){
   box(N[0],-10,-36,21,22);block(G,-23,-43,47,4);
   poly(L[1],-25,-44,0,-58,25,-44);chain(C[3],[-25,-44,0,-58,25,-44],2);
   at(0,-36,()=>{poly(G[3],-4,0,4,0,9,14,-9,14);block(G,-10,12,21,3);orb(G,0,17,3)},flicker*.08);
  }else{
   block(N,-18,-54,12,14);block(O,-19,-52,14,3);block(T,-2,-46,19,6);
   block(N,-11,-20,23,20);box(R[1],-9,-16,19,15);flame(0,-2);
   for(let x=-9;x<10;x+=6)line(N[1],x,-16,x,-1,2);
   if(i===10)for(let j=0;j<8;j++)at(2,-30,()=>block(O,8,-1,5,4),j*.7854+n*.196);
   if(i===10)orb(O,2,-30,9);else gem(R,2,-30,6,10);
  }
 }else if(i===12||i===13){
  const a=i===12?S:T;
  block(a,-30,-26,60,25);
  for(let j=0;j<3;j++)for(let k=0;k<5;k++)block(a,-29+12*k,-21+j*7,11,6);
  for(let x=-29;x<30;x+=16)block(a,x,-35,11,10);
  if(i===13)for(let j=0;j<3;j++)line(R[3],j*14-20,-14,j*14-11,-14,2);
 }else if(i===14){
  for(let j=0;j<15;j++){let x=j*3-21;line(V[j%3+1],x,0,x+j%4-2,-4-j%7,3);if(j%3===0)oval(G[4],x,-4-j%7,1)}
 }else if(i===16){
  block(T,-3,-39,6,40);
  block(T,-20,-37,38,9);block(T,-16,-27,32,8);
  for(let x of [-13,10])orb(S,x,-32,1);
  chain(K,[3,-36,0,-30,4,-27,1,-22],2);
  line(B[4],-13,-25,-5,-25,2);line(B[4],6,-24,11,-24,2);
  chain(G[3],[-9,-16,4,-16,9,-13,4,-10,-9,-10],2);
 }else if(i===17){
  const step=[2,5,8,4][n];
  block(S,-19,-8,39,8);block(O,-17,-31-step,35,7);
  for(let z=0;z<4;z++)block(T,-14,-9-z*(4+step/3),29,5);
  for(let d of [-1,1]){block(N,d*18-2,-41,5,37);orb(G,d*18,-37,3)}
  line(G[2],-15,-29-step,15,-29-step,2);
  gem(R,0,-17,5,6);line(O[3],19,-11,26,-17,5);
 }else if(i===18){
  for(let j=0;j<4;j++){
   const y=-14+j*4,x=-25+(j*13+n*4)%19;
   line(0x485066,x,y,x+30,y);line(0x626e84,x+9,y-1,x+37,y-1);
  }
 }else if(i===19){
  for(let j=0;j<9;j++){
   const x=j*6-26,y=-7-Math.floor(Math.sin(j+n)*3);
   line(R[1],x-3,y,x+4,y,4);line(O[2],x-3,y,x+4,y,2);dot(x+1,y-1,O[4]);
   if(j%3===0)dot(x-2,y-10-flicker,R[3]);
  }
 }else{
  block(N,-21,-17,43,18);
  for(let x of [-16,16])block(G,x-2,-20,5,21);
  block(T,-22,-24,45,9);block(G,-4,-16,9,9);gem(C,0,-12);
 }
 p.contour();
 land.stamp(p,n*64,i*64);
}
land.save("assets/pixels/scenery.png");
