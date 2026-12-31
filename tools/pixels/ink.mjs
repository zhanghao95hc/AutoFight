// Native sprite authoring primitives. Node 22+, no image libraries or art inputs.
// Coordinates are relative to the character's planted foot, with Y increasing down.
import {deflateSync,crc32} from 'node:zlib';
import {writeFileSync} from 'node:fs';
const word=x=>{const w=Buffer.alloc(4);w.writeUInt32BE(x);return w};
function chunk(name,data){
 const part=Buffer.concat([Buffer.from(name),data]);
 return Buffer.concat([word(data.length),part,word(crc32(part))]);
}
export const colors=s=>s.split(' ').map(x=>parseInt(x,16));
export const [K,I,W]=colors("130f24 2a2034 fff8d6");
export const gold=colors('542133 994027 d5792a f5b641 ffe991 fffff1'),
 steel=colors('24243d 484467 777b9d b1bacb ebe8de fffef4'),
 blue=colors('171b48 23317b 344ebb 4b7ded 76c5ff e2faff'),
 skin=colors('65263a a04a37 e6864d fbbb7b ffd8a1 fff1c4'),
 red=colors('450f2d 841431 c62939 ff5643 ffa858 fff584'),
 violet=colors('211540 41236a 6733a1 9950d0 d488ff ffcaff'),
 leather=colors('341629 672b28 974829 c87538 eca764 ffd386'),
 jade=colors('112438 104357 117179 24b699 77f4c4 e6ffd7'),
 green=colors('14263a 144537 29723e 59a13c a0da4f f4fa99'),
 ice=colors('102a55 205caa 139fdd 34dff9 9affff f1ffff'),
 ink=colors('171327 25203d 383356 574971 907ba2 d7c8e3'),
 ivory=colors('46253c 7a4c55 b48574 e6bb86 ffe7b4 fffde0'),
 copper=colors('432032 87322f c55627 f58834 f9bd63 fff190'),
 plum=colors('2a1537 501e51 902262 c83b74 ff8287 ffd3b1');
const round=Math.round;
export class Page{
 constructor(w,h){this.w=w;this.h=h;this.data=new Int32Array(w*h).fill(-1);this.reset()}
 reset(x=0,y=0){this.x=x;this.y=y;this.a=1;this.b=0;this.c=0;this.d=1}
 save(file,opacity=null){
  const {w,h,data}=this,buf=Buffer.alloc((w*4+1)*h);
  for(let i=0;i<data.length;i++)if(data[i]!==-1)buf.writeUInt32BE(((data[i]<<8)|(opacity?opacity[i]:255))>>>0,1+Math.floor(i/w)+i*4);
  writeFileSync(file,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',Buffer.concat([word(w),word(h),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(buf,{level:9})),chunk('IEND',Buffer.alloc(0))]));
 }
 point(x,y){return [round(this.x+x*this.a+y*this.c),round(this.y+x*this.b+y*this.d)]}
 within(x,y,fn,angle=0,m=1){
  const {a,b,c,d}=this,ox=this.x,oy=this.y,[px,py]=this.point(x,y),s=Math.sin(angle),t=Math.cos(angle);
  this.x=px;this.y=py;this.a=m*(t*a+s*c);this.b=m*(t*b+s*d);this.c=t*c-s*a;this.d=t*d-s*b;
  fn(); Object.assign(this,{x:ox,y:oy,a,b,c,d});
 }
 put(x,y,v){if(x>=0&&y>=0&&x<this.w&&y<this.h)this.data[y*this.w+x]=v}
 dot(x,y,v){this.put(...this.point(x,y),v)}
 line(v,x,y,u,w,k=1){
  let [x1,y1]=this.point(x,y),[x2,y2]=this.point(u,w),n=Math.max(1,Math.abs(x1-x2),Math.abs(y1-y2));
  for(let j=0;j<=n;j++){
   const ax=round(x1+(x2-x1)*j/n),ay=round(y1+(y2-y1)*j/n),q=Math.floor(k/2);
   for(let dx=-q;dx<k-q;dx++)for(let dy=-q;dy<k-q;dy++)this.put(ax+dx,ay+dy,v);
  }
 }
 chain(v,p,k=1){for(let j=2;j<p.length;j+=2)this.line(v,p[j-2],p[j-1],p[j],p[j+1],k)}
 poly(v,...pts){
  const p=[];let low=1e4,high=-1e4;
  for(let i=0;i<pts.length;i+=2){let q=this.point(pts[i],pts[i+1]);p.push(q);low=Math.min(q[1],low);high=Math.max(high,q[1])}
  for(let y=low;y<=high;y++){
   const cuts=[];
   for(let i=0,j=p.length-1;i<p.length;j=i++){
    const [x0,y0]=p[j],[x1,y1]=p[i];
    if((y0>y)!=(y1>y))cuts.push(x0+(y-y0)*(x1-x0)/(y1-y0));
   }
   cuts.sort((a,b)=>a-b);
   for(let j=0;j<cuts.length;j+=2)for(let x=Math.ceil(cuts[j]);x<=Math.floor(cuts[j+1]);x++)this.put(x,y,v);
  }
  this.chain(v,[...pts,pts[0],pts[1]]);
 }
 oval(v,x,y,w,h=w){
  if(w<=0||h<=0)return;
  const r=this.point(x,y),n=Math.ceil(Math.max(w,h));
  for(let i=-n;i<=n;i++)for(let j=-n;j<=n;j++)if(((this.a*i+this.b*j)/w)**2+((this.c*i+this.d*j)/h)**2<1.095)this.put(r[0]+i,r[1]+j,v);
 }
 gem(t,x,y,w=3,h=4){
  this.poly(t[1],x,y-h,x+w,y,x,y+h,x-w,y);
  this.poly(t[3],x,y-h+1,x+w-1,y,x,y+h-1,x-w+1,y);
  this.poly(t[4],x,y-h+1,x,y+1,x-w+1,y);
  this.line(t[5],x,y-h+1,x-1,y-1);
 }
 relief(t,x,y,w,h=w){
  this.oval(K,x,y,w+1,h+1);this.oval(t[1],x,y,w,h);this.oval(t[2],x,y-1,w-.3,h-.7);
  this.oval(t[3],x+1,y-1,w-.9,h-1);this.line(t[4],x,y-h+1,x+Math.floor(w*.55),y-h+1);this.dot(x+1,y-h,t[5]);
 }
 contour(v=K){
  const {data,w,h}=this,ref=data.slice();
  for(let i=w+1;i<w*(h-1)-1;i++)if(ref[i]<0&&(ref[i-1]>=0||ref[i+1]>=0||ref[i+w]>=0||ref[i-w]>=0))data[i]=v;
 }
 stamp(tile,left,top,mag=1){
  for(let i=0;i<tile.data.length;i++)if(tile.data[i]>=0){
   const x=left+(i%tile.w)*mag,y=top+Math.floor(i/tile.w)*mag;
   for(let j=0;j<mag;j++)for(let k=0;k<mag;k++)this.put(x+j,y+k,tile.data[i]);
  }
 }
}
export function pens(p){return ['dot','line','chain','poly','oval','gem','relief','within'].map(name=>p[name].bind(p))}
