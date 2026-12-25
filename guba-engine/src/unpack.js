// Распаковка сжатой геометрии (формат EXT_meshopt_compression), написана по открытому описанию формата
const zig=v=>v&1?~(v>>>1):v>>>1;
export function vertices(out,count,stride,src){if(src[0]!==0xa0)throw Error('вершины: незнакомый формат');const max=Math.min((0x2000/stride)&~15,256),d=new Uint8Array(16),last=src.slice(src.length-stride);let p=1;
 for(let base=0;base<count;base+=max){const n=Math.min(count-base,max),groups=(n+15)>>>4,head=(groups+3)>>>2;for(let b=0;b<stride;b++){const h=p;p+=head;for(let g=0;g<groups;g++){const mode=src[h+(g>>>2)]>>>((g&3)<<1)&3;
  if(mode===0)d.fill(0);else if(mode===3){for(let i=0;i<16;i++)d[i]=src[p++]}else{const s=p,two=mode===1;p+=two?4:8;for(let i=0;i<16;i++){const v=two?src[s+(i>>>2)]>>>(6-((i&3)<<1))&3:src[s+(i>>>1)]>>>(4-((i&1)<<2))&15;d[i]=v===(two?3:15)?src[p++]:v}}
  const m=Math.min(16,n-g*16);for(let i=0;i<m;i++){last[b]=last[b]+zig(d[i])&255;out[(base+g*16+i)*stride+b]=last[b]}}}}}
export function triangles(out,count,src){if(src[0]!==0xe1)throw Error('треугольники: незнакомый формат');const E=new Uint32Array(32),F=new Uint32Array(16),aux=src.length-16;let code=1,p=1+count/3,next=0,last=0,k=0;
 const leb=()=>{let n=0;for(let i=0;;i+=7){const b=src[p++];n|=(b&127)<<i;if(b<128)return n}},idx=()=>last=last+zig(leb())>>>0,pv=v=>{F.copyWithin(1,0);F[0]=v},pe=(a,b)=>{E.copyWithin(2,0);E[0]=b;E[1]=a};
 for(let t=0;t<count;t+=3){const c0=src[code++],x=c0>>>4,y=c0&15;let a,b,c;if(x<15){a=E[x*2];b=E[x*2+1];if(y===0){c=next++;pv(c)}else if(y<13)c=F[y];else{c=y===13?--last:y===14?++last:idx();pv(c)}pe(b,c);pe(c,a)}
  else{let e;if(y<14){e=src[aux+y];a=next++}else{e=src[p++];if(e===0)next=0;a=y===14?next++:idx()}const z=e>>>4,w=e&15,far=y>=14;b=z===0?next++:far&&z===15?idx():F[z-1];c=w===0?next++:far&&w===15?idx():F[w-1];pv(a);if(z===0||far&&z===15)pv(b);if(w===0||far&&w===15)pv(c);pe(a,b);pe(b,c);pe(c,a)}out[k++]=a;out[k++]=b;out[k++]=c}}
