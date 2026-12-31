// Read original concept sheets without changing them. Find islands by their
// transparency, not a uniform crop: a horn, a scythe or a boot can pass a grid line.
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
const ref=[[12,301,306,575],[345,302,597,578],[621,350,966,578],[965,299,1252,578],[1278,336,1619,579]];
export const heroes=['U01','U04','U08','U09','U05'];
export const tables=[
 ...[0,4,8].map(base=>['','A','B'].flatMap(b=>Array.from({length:4},(_,i)=>'U'+('0'+(base+i+1)).slice(-2)+b))),
 Array.from({length:12},(_,i)=>'E'+('0'+(i+1)).slice(-2)),
 ['E13','E14','E15','B01','B02','B02E','B03','B01X','S01','S02','S03','S04']
];
const file=name=>'tools/pixels/masters/'+name+'.png';
const alphaMin=124;
function read(name){
 const main=name==='reference';
 const png=readFileSync(file(name)),w=png.readUInt32BE(16),h=png.readUInt32BE(20);
 const data=execFileSync('ffmpeg',['-loglevel','error','-i',file(name),'-f','rawvideo','-pix_fmt','rgba','-'],{maxBuffer:w*h*4+1024});
 if(data.length!==w*h*4)throw Error('Unexpected dimensions '+name+' '+data.length);
 const n=w*h,labels=new Uint16Array(n),stack=new Int32Array(n),pieces=[];
 let key=0;
 for(let j=0;j<n;j++)if(!labels[j]&&data[j*4+3]>=alphaMin){
  stack[0]=j;let size=1;
  key++;labels[j]=key;
  let left=w,right=-1,top=h,foot=-1,ax=0,ay=0;
  for(let i=0;i<size;i++){
   let k=stack[i],x=k%w,y=Math.floor(k/w);
   if(x<left)left=x;if(x>right)right=x;if(y<top)top=y;if(y>foot)foot=y;
   ax+=x;ay+=y;
   for(let m of [k-1,k+1,k-w,k+w])if(!labels[m]&&data[m*4+3]>=alphaMin&&Math.abs(x-m%w)<=1){
    labels[m]=key;stack[size++]=m;
   }
  }
  if(size<24)continue;
  const x=ax/size,y=ay/size;
  const slot=main?ref.findIndex(([l,t,r,b])=>x>=l&&x<r&&y>=t&&y<b):Math.floor(x*4/w)+Math.floor(y*3/h)*4;
  pieces.push({key,size,left,right,top,foot,slot});
 }
 return {name,w,h,data,labels,pieces};
}
export function getSheets(){
 const sheets={};
 for(let id of ['reference',...[1,2,3,4,5].flatMap(i=>['','wind','cut','drive'].map(x=>'t'+i+x))]){
  sheets[id]=read(id);
 }
 return sheets;
}
if(process.argv.includes('--audit')){
 for(const [key,img] of Object.entries(getSheets())){
  const units=img.pieces.filter(x=>x.size>=9000&&x.slot>=0);
  console.log(key,units.length,units.map(x=>x.slot).sort((a,b)=>a-b).join(' '));
  for(const p of img.pieces)if(p.slot>=0&&(p.size>360&&p.size<9000||p.right-p.left>420||p.foot-p.top>392))
   console.log([p.slot,p.size,p.left,p.top,p.right,p.foot].join(','));
 }
}
// Atlas registration. Distant specks are never part of a sprite. Retain the
// detached crystals and spell elements belonging to the cell of their owner.
export function region(img,slot){
 const chunks=img.pieces.filter(c=>c.slot===slot&&c.size>=72);
 const main=chunks.filter(c=>c.size>=8500);
 if(main.length!==1)throw Error('Check sheet '+img.name+' slot '+slot+' count '+main.length);
 let {left:l,right:r,top:t,foot:b}=main[0];
 const keep=new Set([main[0].key]);
 for(const piece of chunks){
  if(piece.right<l-48||piece.left>r+48||piece.top>b+36||piece.foot<t-56)continue;
  l=Math.min(l,piece.left);r=Math.max(r,piece.right);t=Math.min(t,piece.top);b=Math.max(b,piece.foot);
  keep.add(piece.key);
 }
 const w=r-l+1,h=b-t+1;
 if(w>(img.name==="t5cut"&&slot===6?480:440)||h>410)throw Error('Double check silhouettes: '+[img.name,slot,w,h]);
 return {img,l,t,w,h,keep};
}

// Supersample once in the game asset compiler instead of asking the runtime
// to reduce the native 300px poses in a different way for every zoom level.
export function cel(bounds,scale){
 const {img,l,t,w,h,keep}=bounds;
 const width=Math.round(w*scale),height=Math.round(h*scale);
 let rgb=new Int32Array(width*height).fill(-1);
 for(let y=0;y<height;y++)for(let x=0;x<width;x++){
  const x0=l+Math.round(x*w/width),x1=l+Math.round((x+1)*w/width);
  const y0=t+Math.round(y*h/height),y1=t+Math.round((y+1)*h/height);
  let count=0,red=0,green=0,blue=0;
  for(let j=y0;j<y1;j++)for(let i=x0;i<x1;i++){
   const k=j*img.w+i;
   if(!keep.has(img.labels[k]))continue;
   count++;red+=img.data[4*k];green+=img.data[4*k+1];blue+=img.data[4*k+2];
  }
  if(count>=.42*(x1-x0)*(y1-y0)){
   rgb[y*width+x]=(Math.round(red/count)<<16)|(Math.round(green/count)<<8)|Math.round(blue/count);
  }
 }
 return {rgb,width,height};
}
