// Import the four transparent master sheets at build time. Register objects
// by their alpha bounds, preserving the soft colour at partially covered edges.
import {execFileSync} from 'node:child_process';
import {readFileSync,mkdirSync} from 'node:fs';
import {Page} from './ink.mjs';
const {round,min,max,floor,ceil}=Math;
const names=['champions','adversaries','invocation','weapons'];
const W=128,proof=new Page(W*8,W*6);
const plates=[];
for(const [sheet,name] of names.entries()){
 const file='tools/pixels/masters/'+name+'.png';
 const png=readFileSync(file),w=png.readUInt32BE(16),h=png.readUInt32BE(20);
 const rgba=execFileSync('ffmpeg',['-loglevel','error','-i',file,'-f','rawvideo','-pix_fmt','rgba','-'],{maxBuffer:w*h*4+1024});
 if(rgba.length!==w*h*4)throw Error('Unexpected dimensions '+name);
 const col=[0,.25,.5,.75,1],row=[0,1/3,2/3,1];
 console.log(name,w,h);
 for(let j=0;j<12;j++){
  const id=sheet*12+j,c=j%4,r=floor(j/4);
  const x0=round(w*col[c]),x1=round(w*col[c+1]),y0=round(h*row[r]),y1=round(h*row[r+1]);
  let l=x1,t=y1,b=y0,a=x0;
  for(let y=y0;y<y1;y++)for(let x=x0;x<x1;x++){
   if(rgba[(y*w+x)*4+3]<95)continue;
   l=min(x,l);t=min(y,t);a=max(x,a);b=max(y,b);
  }
  if(a<=l||b<=t)throw Error('Missing plate '+id);
  const side=max(a-l,b-t)/(W-10),cx=(l+a)/2,cy=(t+b)/2;
  const data=new Uint8ClampedArray(W*W*4);
  for(let y=0;y<W;y++)for(let x=0;x<W;x++){
   const k=(floor(id/8)*W+y)*proof.w+id%8*W+x;
   let weight=0,red=0,green=0,blue=0;
   const n=ceil(side*1.5);
   for(let dy=0;dy<n;dy++)for(let dx=0;dx<n;dx++){
    const u=round(cx+side*(x-W/2+(dx+.5)/n)),v=round(cy+side*(y-W/2+(dy+.5)/n));
    if(u<x0||u>=x1||v<y0||v>=y1)continue;
    const s=(u+v*w)*4;
    const opacity=rgba[s+3];
    weight+=opacity;
    red+=rgba[s]*opacity;green+=rgba[s+1]*opacity;blue+=rgba[s+2]*opacity;
   }
   const fg=weight?[red/weight,green/weight,blue/weight].map(round):[0,0,0];
   const coverage=round(weight/(n*n)*min(1,x/3,y/3,(127-x)/3,(127-y)/3));
   data.set([...fg,coverage],(y*W+x)*4);
   const bg=(id+floor(id/8))%2?[32,35,51]:[42,45,61];
   proof.data[k]=fg.map((a,i)=>round(bg[i]+(a-bg[i])*coverage/255)).reduce((s,v)=>(s<<8)|v,0);
  }
  plates.push(data);
 }
}
mkdirSync('qa-output/casting',{recursive:true});
proof.save('qa-output/casting/brush.png');

// Sample registered brushwork into the animation cels. Work in premultiplied
// alpha so the black of transparent gutters never bleeds into the bright edges.
export const clamp=x=>min(1,max(0,x));
export const ramp=(x,width=.12)=>clamp(.5+x/width);
export class Reel extends Page{
 constructor(cell,frames,count){
  super(cell*frames,cell*count);
  this.cell=cell;this.alpha=new Uint8Array(this.data.length);
 }
 begin(id,f){
  this.base=id*this.cell*this.w+f*this.cell;
  this.reset(this.cell*(f+.5),this.cell*(id+.5));
 }
 paint(i,r,g,b,a){
  if(a<.006)return;
  const behind=(1-a)*this.alpha[i]/255,total=a+behind;
  const old=this.data[i],mix=(v,shift)=>min(255,round((v*a+((old>>shift)&255)*behind)/total));
  this.data[i]=(mix(r,16)<<16)|(mix(g,8)<<8)|mix(b,0);
  this.alpha[i]=round(255*total);
 }
 // Width is a fraction of one cel. Local coordinates run from -.5 to .5.
 plate(id,mask,width=.97,x0=0,y0=0,tone=null){
  const ink=plates[id],size=this.cell;
  for(let y=1;y<size-1;y++)for(let x=1;x<size-1;x++){
   const u=((x+.5)/size-.5-x0)/width,v=((y+.5)/size-.5-y0)/width;
   if(Math.abs(u)>=.499||Math.abs(v)>=.499)continue;
   const [a,shine=0]=mask(u,v);
   if(a<=0)continue;
   let r=0,g=0,b=0,w=0;
   for(const dx of [-.25,.25])for(const dy of [-.25,.25]){
    const px=floor(W*(.5+u+dx/(size*width))),py=floor(W*(.5+v+dy/(size*width)));
    if(px<0||px>=W||py<0||py>=W)continue;
    const k=(px+py*W)*4;
    const alpha=ink[k+3];
    r+=ink[k]*alpha;g+=ink[k+1]*alpha;b+=ink[k+2]*alpha;w+=alpha;
   }
   if(!w)continue;
   r/=w;g/=w;b/=w;
   if(tone){
    const value=.34*r+.46*g+.2*b;
    r=tone[0]*value;g=tone[1]*value;b=tone[2]*value;
   }
   const hi=shine*(max(r,g,b)/255);
   this.paint(this.base+y*this.w+x,r+hi,g+hi,b+hi,clamp(a)*w/1020);
  }
 }
 // Tapering spark with a hot core and a softer coloured falloff. Positions
 // and lengths are in pixels relative to the centre of this frame.
 fleck(x,y,dx,dy,radius,c,strength=1){
  const s=this.cell/2,l=dx*dx+dy*dy,span=radius*2.6;
  const left=max(1,floor(s+x+min(0,dx)-span)),right=min(this.cell-2,ceil(s+x+max(0,dx)+span));
  const top=max(1,floor(s+y+min(0,dy)-span)),bottom=min(this.cell-2,ceil(s+y+max(0,dy)+span));
  for(let py=top;py<=bottom;py++)for(let px=left;px<=right;px++){
   const u=px+.5-s-x,v=py+.5-s-y,t=clamp((u*dx+v*dy)/(l+.001));
   const d=((u-dx*t)**2+(v-dy*t)**2)/(radius*(1-.7*t))**2;
   const light=clamp(1.08-.95*d)*.92;
   const a=clamp((1.5-.85*d)+.03)+.45*clamp(1.-d/6)**2;
   this.paint(this.base+py*this.w+px,...c.map(value=>value+(255-value)*light),clamp(a)*strength*(1.-.64*t));
  }
 }
 finish(file){this.save('assets/pixels/'+file+'.png',this.alpha)}
}
