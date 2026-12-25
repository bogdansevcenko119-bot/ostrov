// Сердце движка: мир из предметов, загрузка моделей, уровни в JSON, игровой цикл, события
import{M,V,Q,lim}from'./math.js';import{Renderer}from'./render.js';import{loadModel}from'./model.js';import{solid,push,height,ray}from'./solid.js';
let uid=1;
export class Engine{
 constructor(canvas,base=''){this.canvas=canvas;this.base=base;this.R=new Renderer(canvas);this.models={};this.objects=[];this.ev={};this.time=0;this.cam={eye:[0,3,8],at:[0,1,0],fov:1};this.extra=[];this.lines=[];this.dpr=Math.min(devicePixelRatio||1,2);this.R.dpr=this.dpr;this.fps=60;this.slow=0;this.snow=1;this.hour=12;const m=this.R.plane(1600,8,{name:'Ground',color:[.80,.84,.90],alpha:1,rough:.95,metal:0,emit:[0,0,0],cut:0,coat:0,shadow:0});this.earth={p:m,m:M.trs([0,-.17,0],Q.id()),live:1}}
 on(e,f){(this.ev[e]??=[]).push(f);return this}
 emit(e,...a){for(const f of this.ev[e]||[])f(...a)}
 load(name,file=name+'.glb',cb){if(this.has(name))return Promise.resolve(this.models[name]);return this.models[name]??=loadModel(this.R,this.base+file,cb).then(m=>{m.id=name;this.models[name]=m;for(const o of this.objects)if(o.m===name&&!o.part)this.bind(o);this.emit('model',name);return m}).catch(e=>{delete this.models[name];throw e})}
 has(n){const m=this.models[n];return!!m&&!m.then}
 // предмет: {m:модель, n:часть, x,y,z, a:поворот, s:размер}
 add(d){const o={y:0,a:0,s:1,n:'',...d,id:d.id||uid++};uid=Math.max(uid,o.id+1);this.objects.push(o);this.bind(o);return o}
 bind(o){if(!this.has(o.m)||!this.models[o.m].by[o.n]&&this.models[o.m].by[o.n]!==0&&o.n)return;o.part=this.models[o.m].part(o.n);this.emit('bind',o);this.place(o)}
 place(o){if(!o.part)return;const T=o.T=M.trs([o.x,o.y,o.z],Q.axis(0,1,0,o.a),[o.s,o.s,o.s]);if(!o.custom)o.draw=o.part.items.map(i=>({p:i.p,m:M.mul(T,i.m)}));o.c=Math.cos(o.a);o.k=Math.sin(o.a);const h=o.part;o.rad=Math.hypot(Math.max(-h.lo[0],h.hi[0]),Math.max(-h.lo[2],h.hi[2]))*o.s;this.dirty=1}
 remove(o){const i=this.objects.indexOf(o);if(i>=0)this.objects.splice(i,1);this.emit('remove',o);this.dirty=1}
 find(id){return this.objects.find(o=>o.id===id||o.tag===id)}
 local(o,x,z){const X=x-o.x,Z=z-o.z;return[(X*o.c-Z*o.k)/o.s,(X*o.k+Z*o.c)/o.s]}
 // вытолкнуть круг из всех препятствий; вернёт нормаль удара или null
 collide(p,R,skip){let hit=null;for(let n=0;n<3;n++){let any=0;for(const o of this.objects){if(o===skip||!o.part||o.ghost||o.y>1.5)continue;if(Math.hypot(p[0]-o.x,p[2]-o.z)>o.rad+R)continue;const S=solid(o.part);if(!S.any)continue;const[x,z]=this.local(o,p[0],p[2]),h=push(S,x,z,R/o.s);if(h){const X=(h[0]*o.c+h[1]*o.k)*o.s,Z=(-h[0]*o.k+h[1]*o.c)*o.s;p[0]+=X;p[2]+=Z;const l=Math.hypot(X,Z)||1;hit=[X/l,Z/l,o];any=1}}if(!any)break}return hit}
 floor(x,z){let h=0;for(const o of this.objects){if(!o.part||o.ghost||o.car||Math.hypot(x-o.x,z-o.z)>o.rad)continue;const[a,b]=this.local(o,x,z),q=height(solid(o.part),a,b)*o.s+(o.y||0);if(q>h&&q<1.2)h=q}return h}
 blocked(x,z){for(const o of this.objects){if(!o.part||Math.hypot(x-o.x,z-o.z)>o.rad+1)continue;const S=solid(o.part);if(!S.big)continue;const[a,b]=this.local(o,x,z);if(push(S,a,b,.35))return true}return false}
 // луч из точки экрана
 screenRay(px,py){const b=this.canvas.getBoundingClientRect(),x=(px-b.left)/b.width*2-1,y=1-(py-b.top)/b.height*2,I=M.inv(this.R.VP),a=M.p4(I,[x,y,-1]),c=M.p4(I,[x,y,1]);return[a,V.unit(V.sub(c,a))]}
 ground(px,py,h=0){const[o,d]=this.screenRay(px,py);if(d[1]>-.01)return null;const k=(h-o[1])/d[1];return[o[0]+d[0]*k,h,o[2]+d[2]*k]}
 pick(px,py,ok=()=>true){const[o,d]=this.screenRay(px,py);let best=1e9,r=null;for(const b of this.objects){if(!b.part||!ok(b))continue;const I=M.inv(b.T),O=M.pt(I,o),D=V.sub(M.pt(I,V.add(o,d)),O);let t=ray(b.part,O,D);if(b.rad<1.2){const c=[(b.part.lo[0]+b.part.hi[0])/2,(b.part.lo[1]+b.part.hi[1])/2,(b.part.lo[2]+b.part.hi[2])/2],w=M.pt(b.T,c),k=V.dot(V.sub(w,o),d),q=V.len(V.sub(V.add(o,V.mul(d,k)),w));if(q<.35+k*.012)t=Math.min(t,k)}if(t<best){best=t;r=b}}return r}
 // уровень
 save(){return{engine:'guba',v:1,name:this.name||'Мой уровень',hour:+this.hour.toFixed(2),snow:this.snow,objects:this.objects.map(o=>{const r={id:o.id,m:o.m,n:o.n};for(const k of['x','y','z','a','s'])r[k]=+o[k].toFixed(3);for(const k of['tag','lock','ghost'])if(o[k])r[k]=o[k];return r})}}
 open(j){if(j?.engine!=='guba'||!Array.isArray(j.objects))throw Error('Это не уровень движка');const L=j.objects.map(o=>{for(const k of['x','z'])if(!isFinite(o[k]))throw Error('В уровне испорчены координаты');return{id:+o.id||0,m:String(o.m),n:String(o.n||''),x:+o.x,y:+o.y||0,z:+o.z,a:+o.a||0,s:lim(+o.s||1,.1,10),...(o.tag?{tag:String(o.tag)}:{}),...(o.lock?{lock:1}:{}),...(o.ghost?{ghost:1}:{})}});this.emit('clear');this.objects=[];for(const o of L)this.add(o);this.name=String(j.name||'');this.setHour(+j.hour||12);this.snow=j.snow?1:0;this.emit('open')}
 setHour(h){this.hour=(h+24)%24;this.R.setTime(this.hour)}
 resize(){this.R.dpr=this.dpr;this.R.size(this.canvas.clientWidth,this.canvas.clientHeight)}
 frame(dt){this.time+=dt;this.emit('update',dt);this.draw()}
 draw(){this.resize();if(this.dirty){this.static=this.objects.filter(o=>o.draw&&!o.custom&&!o.hide).flatMap(o=>o.draw);this.lamps=this.objects.filter(o=>o.lampY&&o.part);this.dirty=0}const L=[this.earth,...this.static];for(const o of this.objects)if(o.custom&&o.draw&&!o.hide)L.push(...o.draw);L.push(...this.extra);const a=this.cam.at,lt=this.R.night>.3?this.lamps.map(o=>[o.x,o.y+o.lampY,o.z]).sort((p,q)=>Math.hypot(p[0]-a[0],p[2]-a[2])-Math.hypot(q[0]-a[0],q[2]-a[2])).slice(0,6):[];this.R.snow=this.snow;this.R.render(L,this.cam,{time:this.time,lights:lt,lines:this.lines,focus:this.focus,fog:this.fog})}
 start(){let last=0;const f=t=>{requestAnimationFrame(f);const d=Math.min(.05,(t-last)/1000||.016);if(t-last>0&&last)this.fps+=(1000/(t-last)-this.fps)*.05;last=t;this.frame(d);
   // если телефон не успевает, движок сам снижает чёткость
   if(this.auto!==false){if(this.fps<42)this.slow+=d;else this.slow=0;if(this.slow>2.5&&this.dpr>.8){this.dpr=Math.max(.8,this.dpr*.82);this.slow=0}}};requestAnimationFrame(f)}}
