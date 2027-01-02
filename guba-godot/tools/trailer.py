# седельный тягач своей конструкции: форма, стёкла, двери, салон, колёса. Координаты игры: x влево, y вверх, z вперёд
import bpy,bmesh,math,json,numpy as np,sys
from mathutils import Vector,Matrix
import fast_simplification as fs
bpy.ops.wm.read_factory_settings(use_empty=True)
B=lambda x,y,z:(x,-z,y)
col=bpy.context.scene.collection
def ob(name,V,F,mat=None,smooth=False):
    m=bpy.data.meshes.new(name); m.from_pydata([B(*v) for v in V],[],F); m.update(); o=bpy.data.objects.new(name,m); col.objects.link(o)
    if mat: setm(o,mat)
    if smooth: m.polygons.foreach_set('use_smooth',[True]*len(m.polygons))
    return o
def M(n): return bpy.data.materials.get(n) or bpy.data.materials.new(n)
def setm(o,n): o.data.materials.clear(); o.data.materials.append(M(n))
def app(o):
    bpy.context.view_layer.objects.active=o
    for q in bpy.context.selected_objects: q.select_set(False)
    o.select_set(True)
    for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
    return o
def dele(o): bpy.data.objects.remove(o,do_unlink=True)
def dup(o,n=None): q=o.copy(); q.data=o.data.copy(); q.name=n or o.name+'_d'; col.objects.link(q); return q
def box(c,s,mat,bev=0.0,seg=2,rot=None,name='b'):
    x,y,z=[v/2 for v in s]; V=[(a*x,b*y,c_*z) for a in(-1,1) for b in(-1,1) for c_ in(-1,1)]; F=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    o=ob(name,V,F,mat); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
    if rot: o.data.transform(Matrix.Rotation(rot[1],4,{'x':'X','y':'Z','z':'Y'}[rot[0]]) if rot[0]!='z' else Matrix.Rotation(-rot[1],4,'Y'))
    o.data.transform(Matrix.Translation(B(*c)))
    if bev: md=o.modifiers.new('b','BEVEL'); md.width=bev; md.segments=seg; md.limit_method='ANGLE'; md.harden_normals=False; app(o); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons))
    return o
def boo(a,b,op='DIFFERENCE',keep=False):
    md=a.modifiers.new('x','BOOLEAN'); md.operation=op; md.object=b; md.solver='EXACT'; app(a)
    if not keep: dele(b)
    return a
def rrect(w,h,r,n=8,tl=None): # скруглённый прямоугольник
    P=[]
    for cx,cy,a0 in((w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)):
        for i in range(n+1): a=math.radians(a0+90*i/n); P.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return P
def prism(P,f0,f1,mat='CarBlack',name='p'): # контур P: f0(u,v)->точка, f1(u,v)->точка
    n=len(P); V=[f0(*p) for p in P]+[f1(*p) for p in P]; F=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    o=ob(name,V,F,mat); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def lathe(P,seg,mat,name='l',axis='x',c=(0,0,0),closed=False): # профиль P: (вдоль оси, радиус)
    V=[];F=[];n=len(P)
    for i in range(seg):
        a=2*math.pi*i/seg
        for u,r in P: V.append({'x':(c[0]+u,c[1]+r*math.cos(a),c[2]+r*math.sin(a)),'y':(c[0]+r*math.cos(a),c[1]+u,c[2]+r*math.sin(a)),'z':(c[0]+r*math.cos(a),c[1]+r*math.sin(a),c[2]+u)}[axis])
    for i in range(seg):
        for k in range(n if closed else n-1): a,b=i*n+k,i*n+(k+1)%n; c_,d=((i+1)%seg)*n+(k+1)%n,((i+1)%seg)*n+k; F.append((a,b,c_,d))
    o=ob(name,V,F,mat,True); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def arc(P,a0,a1,seg,mat,c,closed=True): # профиль (x,радиус) по дуге вокруг оси x
    V=[];F=[];n=len(P)
    for i in range(seg+1):
        a=a0+(a1-a0)*i/seg
        for u,r in P: V.append((c[0]+u,c[1]+r*math.sin(a),c[2]+r*math.cos(a)))
    for i in range(seg):
        for k in range(n if closed else n-1): a,b=i*n+k,i*n+(k+1)%n; F.append((a,b,b+n,a+n))
    o=ob('arc',V,F,mat,True); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def tube(pts,r,mat,seg=8,name='t'):
    cu=bpy.data.curves.new(name,'CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=max(1,seg//4); cu.use_fill_caps=True; sp=cu.splines.new('POLY'); sp.points.add(len(pts)-1)
    for p,q in zip(sp.points,pts): p.co=(*B(*q),1)
    o=bpy.data.objects.new(name,cu); col.objects.link(o); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); dele(o); o=bpy.data.objects.new(name,me); col.objects.link(o); setm(o,mat); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); return o
def text(s,size,c,mat,depth=.01,ry=0.0): # надпись лицом вперёд
    cu=bpy.data.curves.new('tx','FONT'); cu.body=s; cu.size=size; cu.extrude=depth; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.space_character=1.15
    try: cu.font=bpy.data.fonts.load('/home/claude/godot/p/data/Inter-SemiBold.otf',check_existing=True)
    except Exception as e: print(e)
    o=bpy.data.objects.new('tx',cu); col.objects.link(o); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); dele(o); o=bpy.data.objects.new('tx',me); col.objects.link(o)
    # текст лежит в xy блендера, лицом к +z. Нужно лицом к −y блендера (вперёд), слева направо для смотрящего спереди
    me.transform(Matrix.Rotation(math.pi/2,4,'X')); me.transform(Matrix.Rotation(ry,4,'Z')); me.transform(Matrix.Translation(B(*c))); setm(o,mat); return o
SCR=[]
# ---------- колёса
def wheel(s,rear):
    L=[]; w=.158; R=.515
    def tyre(c): # профиль шины с канавками; c: смещение наружу
        P=[(-.105,.30),(-.135,.335),(-.155,.40),(-w,.455),(-.150,.492),(-.138,.506)]
        for g in(-.075,-.025,.025,.075): P+=[(g-.007,R-.002 if abs(g)<.05 else R-.004),(g-.006,R-.016),(g+.006,R-.016),(g+.007,R-.002 if abs(g)<.05 else R-.004)]
        P+=[(.138,.506),(.150,.492),(w,.455),(.155,.40),(.135,.335),(.105,.30)]; o=lathe([(s*(u+c),r) for u,r in P],56,'pTyre'); L.append(o)
        # насечки протектора
        for i in range(44):
            a=2*math.pi*i/44
            for sg in(1,-1): b=box((s*(c+sg*.118),0,R-.004),(.045,.008,.012),'pTyre'); b.data.transform(Matrix.Rotation(a,4,'X')); L.append(b)
    cs=[0.0] if not rear else [.0,-.345]
    for c in cs: tyre(c)
    if not rear: # диск наружу, ступица, гайки
        P=[(.105,.302),(.112,.288),(.09,.278),(.04,.272),(.015,.255),(.0,.215),(.005,.165),(.03,.150),(.055,.145),(.06,.10),(.095,.085),(.10,.06),(.10,.0)]
    else: P=[(.105,.302),(.112,.288),(.09,.276),(.0,.270),(-.09,.262),(-.115,.22),(-.11,.165),(-.085,.150),(-.055,.145),(-.05,.10),(.045,.095),(.055,.07),(.055,.0)]
    o=lathe([(s*u,r) for u,r in P],56,'CarMetal'); hr=.222 if rear else .235
    for i in range(10): # вентиляционные окна
        a=2*math.pi*i/10; h=lathe([(-.3,.0),(-.3,.030),(.3,.030),(.3,.0)],14,'CarBlack',c=(0,hr*math.cos(a),hr*math.sin(a))); o=boo(o,h)
    L.append(o); b0=.0 if not rear else -.10; L.append(lathe([(s*(b0-.14),.27),(s*(b0-.12),.27),(s*(b0-.12),.0)],32,'CarBlack'))
    for i in range(10): a=2*math.pi*(i+.5)/10; x=.042 if not rear else -.072; L.append(lathe([(s*(x-.03),.0165),(s*(x+.014),.0165),(s*(x+.022),.010),(s*(x+.022),0)],6,'CarMetal',c=(0,.168*math.cos(a),.168*math.sin(a)))); 
    return L

import sys
KIND=sys.argv[-1]
L0=[] ; A=L0
KP=7.4 # от центра тележки до шкворня
ZF=KP+1.55; ZR=ZF-13.6
wX=1.02
def wh_(s):
    o=wheel(s,0)
    return o
# рама
for s in(1,-1):
    A.append(box((s*.47,1.05,(ZF-.3+ZR)/2),(.10,.20,ZF-ZR-.7),'CarBlack',.008,1)); A.append(box((s*.47,1.05,1.2),(.05,.34,7.2),'CarBlack'))
    for z in np.arange(ZR+.5,ZF-.3,1.05): A.append(box((s*.85,1.08,z),(.72,.09,.07),'CarBlack'))
    for zz in(-1.31,0,1.31): # крылья, подвеска
        A.append(arc([(s*.84,.585),(s*1.245,.585),(s*1.245,.605),(s*.84,.605)],.25,math.pi-.25,18,'CarPlast',(0,.515,zz))); A.append(box((s*.47,.72,zz+.25),(.12,.42,.10),'CarBlack',.01,1)); A.append(lathe([(.50,.09),(.56,.13),(.63,.10),(.69,.13),(.76,.09)],16,'CarBlack',axis='y',c=(s*.47,0,zz-.28)))
    A.append(box((s*.47,.80,ZR+.14),(.09,.66,.10),'CarBlack',.006,1)); A.append(box((s*.47,.98,ZR+.55),(.09,.30,.90),'CarBlack',.006,1))
    # опоры
    A.append(box((s*.62,.80,KP-2.35),(.12,.60,.12),'CarMetal',.008,1)); 
    # боковая защита
    for y in(.55,.82): A.append(box((s*1.20,y,3.25),(.03,.10,2.9),'CarMetal',.008,1))
    for z in(2.0,3.2,4.5): A.append(box((s*1.16,.86,z),(.04,.72,.07),'CarBlack'))
    # задние фонари
    A.append(box((s*.92,.72,ZR+.06),(.50,.17,.08),'CarBlack',.012,2)); A.append(box((s*1.02,.72,ZR+.016),(.24,.13,.012),'CarTailLight',.004,1)); A.append(box((s*.80,.72,ZR+.016),(.16,.13,.012),'pOrange',.004,1)); A.append(box((s*1.12,.42,ZR+.35),(.28,.40,.012),'CarBlack',.004,1))
    for z in np.linspace(ZR+1.2,ZF-.8,6): A.append(box((s*1.262,1.16,z),(.012,.05,.10),'pOrange',.004,1))
A.append(box((0,.50,ZR+.10),(2.40,.13,.10),'CarMetal',.012,2)); A.append(box((0,.72,ZR+.05),(.54,.125,.02),'CarBlack',.004,1)); A.append(box((0,.72,ZR+.036),(.52,.112,.006),'pPlate'))
for zz in(-1.31,0,1.31): A.append(lathe([(-.86,.07),(.86,.07)],14,'CarBlack',c=(0,.515,zz)))
A.append(box((0,1.155,KP),(1.15,.03,1.5),'CarMetal',.004,1)); A.append(lathe([(-.10,.0),(-.10,.045),(0,.045)],16,'CarMetal',axis='y',c=(0,1.14,KP)))
LG=[box((s*.62,.36,KP-2.35),(.09,.55,.09),'CarMetal',.006,1) for s in(1,-1)]+[box((s*.62,.06,KP-2.35),(.26,.04,.26),'CarBlack',.008,1) for s in(1,-1)]
if KIND=='curt':
    Y0,Y1=1.17,4.0; H=Y1-Y0; zc=(ZF+ZR)/2; ln=ZF-ZR
    A.append(box((0,1.215,zc),(2.52,.09,ln),'CarBlack',.01,1))
    for s in(1,-1): A.append(box((s*1.262,1.21,zc),(.03,.12,ln),'CarMetal',.008,1)); A.append(box((s*1.235,3.95,zc),(.06,.13,ln),'pWhite',.012,2))
    A.append(box((0,(Y0+Y1)/2,ZF-.02),(2.52,H-.02,.05),'pWhite',.02,2))
    for s in(1,-1):
        A.append(box((s*1.235,(Y0+Y1)/2,ZF-.06),(.07,H,.12),'pWhite',.03,3)); A.append(box((s*1.235,(Y0+Y1)/2,ZR+.05),(.07,H,.10),'CarMetal',.02,2))
        for k in(0,1): A.append(box((s*(.315+.63*k),(Y0+Y1)/2,ZR+.01) if k==0 else (s*.945,(Y0+Y1)/2,ZR+.01),(.62,H-.14,.035),'pWhite',.01,1))
        for x in(.20,.78): A.append(tube([(s*x,Y0+.02,ZR-.03),(s*x,Y1-.05,ZR-.03)],.016,'CarMetal',8)); A.append(box((s*x,1.95,ZR-.045),(.05,.05,.03),'CarMetal',.008,1)); A.append(box((s*(x+.12),1.95,ZR-.05),(.28,.03,.02),'CarMetal',.006,1))
        for y in(1.35,2.1,2.9,3.7): A.append(box((s*1.21,y,ZR-.012),(.10,.09,.03),'CarMetal',.006,1))
    # крыша чуть провисает
    V=[];F=[];n=40
    for i in range(n+1):
        z=ZR+ln*i/n
        for k in range(9): x=-1.24+2.48*k/8; V.append((x,4.0+.02*(1-(x/1.24)**2)-.012*abs(math.sin(i*math.pi/4)),z))
    for i in range(n):
        for k in range(8): a=i*9+k; F.append((a,a+1,a+10,a+9))
    A.append(ob('roof',V,F,'pRoof',True))
    # шторы: складки, натяжные ремни с пряжками
    for s in(1,-1):
        V=[];F=[];nz=272;ny=10; rng=np.random.default_rng(3+s)
        ph=rng.uniform(0,6.28,5)
        for i in range(nz+1):
            z=ZR+.10+(ln-.22)*i/nz; u=i/nz
            for k in range(ny+1):
                v=k/ny; y=1.23+(3.90-1.23)*v; st=abs(((u*22)%1)-.5)*2 # у ремня ткань прижата
                x=1.262+.010*math.sin(z*9+ph[0])*(1-v)**.5+.008*math.sin(z*3.1+ph[1]+v*2)+.014*(1-st**6)*math.sin(math.pi*min(1,v*1.02))*.6+.004*math.sin(z*23+ph[2]+v*5)*(1-v); V.append((s*x,y,z))
        for i in range(nz):
            for k in range(ny): a=i*(ny+1)+k; F.append((a,a+1,a+ny+2,a+ny+1))
        A.append(ob('cur',V,F,'pCurt',True))
        for i in range(23):
            z=ZR+.10+(ln-.22)*i/22; z=min(max(z,ZR+.2),ZF-.2); A.append(box((s*1.274,1.50,z),(.006,.52,.045),'CarBlack')); A.append(box((s*1.282,1.40,z),(.016,.11,.055),'CarMetal',.004,1)); A.append(box((s*1.276,1.235,z),(.014,.05,.03),'CarMetal'))
else: # контейнеровоз: поперечины и замки
    for z in(ZF-.75,ZF-6.6,ZF-6.9,ZF-12.75):
        A.append(box((0,1.13,z),(2.44,.14,.16),'CarBlack',.01,1))
        for s in(1,-1): A.append(box((s*1.14,1.22,z),(.14,.05,.14),'CarMetal',.008,1))
SCR=[['box',(0,1.245,ZF-6.75),12.2,0,0,0]]
# ---------- выгрузка
buf=[]; n0=0
def put(a):
    global n0
    a=np.ascontiguousarray(a); b=a.astype('<f4' if a.dtype.kind=='f' else '<i4').ravel(); buf.append(b.tobytes()); r=[n0,len(b)]; n0+=len(b); return r
J={'parts':[],'pv':{},'scr':SCR}; FARP=[];FARN=[];FARC=[];FART=[];fo=0
COLF={'pWhite':(.72,.73,.74),'pCurt':(.06,.12,.22),'pRoof':(.7,.72,.74),'CarPaint':(.55,.02,.02),'CarGlass':(.015,.02,.025),'CarMetal':(.45,.46,.48),'CarRim':(.5,.51,.53),'CarLens':(.9,.9,.9),'CarDRL':(.95,.95,1),'CarTailLight':(.5,.01,.01),'pPlate':(.8,.8,.8),'CarAmbient':(.9,.5,.1),'pOrange':(.8,.3,.02)}
def emit(g,objs,pv,far=True):
    global fo
    by={}
    for o in objs:
        me=o.data; me.calc_loop_triangles(); 
        try: cn=np.array([c.vector for c in me.corner_normals])
        except Exception: cn=None
        v=np.array([p.co for p in me.vertices]); T=me.loop_triangles; tv=np.array([t.vertices for t in T]); tl=np.array([t.loops for t in T]); mi=np.array([t.material_index for t in T])
        if len(tv)==0: continue
        G=np.stack([v[:,0],v[:,2],-v[:,1]],1); N=np.stack([cn[:,0],cn[:,2],-cn[:,1]],1)
        for k in np.unique(mi):
            mt=me.materials[min(k,len(me.materials)-1)].name; s=mi==k; by.setdefault(mt,[[],[]]); by[mt][0].append(G[tv[s]].reshape(-1,3)); by[mt][1].append(N[tl[s]].reshape(-1,3))
    for mt,(P,N) in by.items():
        P=np.vstack(P).astype('f4')-np.array(pv,'f4'); N=np.vstack(N).astype('f4'); n=np.linalg.norm(N,axis=1,keepdims=True); N=N/np.maximum(n,1e-6)
        ax=np.argmax(abs(N),1); W=P+np.array(pv,'f4'); U=np.where((ax==0)[:,None],W[:,[2,1]],np.where((ax==1)[:,None],W[:,[0,2]],W[:,[0,1]]))*np.array([1,-1])*1.6
        if mt=='pPlate':
            fz=P[:,2]>0; lo=np.where(fz[:,None],P[fz].min(0) if fz.any() else 0,P[~fz].min(0) if (~fz).any() else 0); hi=np.where(fz[:,None],P[fz].max(0) if fz.any() else 1,P[~fz].max(0) if (~fz).any() else 1); U=(P[:,:2]-lo[:,:2])/(hi[:,:2]-lo[:,:2]); U[:,1]=1-U[:,1]; U[:,0]=np.where(fz,U[:,0],1-U[:,0])
        if mt=='pTyre' : r=np.hypot(P[:,1],P[:,2]); a=np.arctan2(P[:,2],P[:,1]); U=np.stack([a*1.5,r*4],1)
        key=np.round(np.hstack([P,N*.5,U]),4); uq,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); t=inv.reshape(-1,3); t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
        J['parts'].append({'g':g,'m':mt,'p':put(P[ix]),'n':put(N[ix]),'u':put(U[ix].astype('f4')),'i':put(t[:,::-1].astype('i4').copy())}); print(g,mt,len(t))
        if far:
            Q=P[ix]+np.array(pv,'f4'); c=COLF.get(mt,(.03,.03,.035)); FARP.append(Q); FARN.append(N[ix]); FARC.append(np.tile(np.array([*c,1],'f4'),(len(Q),1))); FART.append(t+fo); fo+=len(Q)
    J['pv'][g]=[float(q) for q in pv]

emit('Body',A,(0,0,0)); emit('Legs',LG,(0,0,0),False)
for k,zz in enumerate((-1.31,0,1.31)):
    for s in(1,-1):
        Lw=wheel(s,0)
        for o in Lw: o.data.transform(Matrix.Translation(B(s*wX,.515,zz)))
        emit('TW%d'%(k*2+(0 if s>0 else 1)),Lw,(s*wX,.515,zz))
P=np.vstack(FARP);N=np.vstack(FARN);C=np.vstack(FARC);T=np.vstack(FART); print('всего треугольников',len(T))
# дальняя модель: упрощаем по цветам
fp,fn,fc,ft=[],[],[],[];o=0
ck=np.round(C[T[:,0]],3); uq,inv=np.unique(ck,axis=0,return_inverse=True)
ext_=np.ones(len(T),bool)
for k,c in enumerate(uq):
    t=T[inv==k]; u,iv=np.unique(np.round(P[t.ravel()],3),axis=0,return_inverse=True); q=iv.reshape(-1,3); q=q[(q[:,0]!=q[:,1])&(q[:,1]!=q[:,2])&(q[:,0]!=q[:,2])]
    tgt=max(60,int(len(q)*.10)); sp_,st=fs.simplify(u.astype('f4'),q.astype('i4'),target_count=min(tgt,len(q)-1)) if len(q)>80 else (u.astype('f4'),q)
    a=sp_[st].reshape(-1,3); n=np.cross(a[1::3]-a[0::3],a[2::3]-a[0::3]); n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); fp.append(a);fn.append(np.repeat(n,3,0));fc.append(np.tile(c,(len(a),1)));ft.append(np.arange(len(a)).reshape(-1,3)+o);o+=len(a)
P,N,C,T=map(np.vstack,(fp,fn,fc,ft)); print('дальняя',len(T)); J['far']={'p':put(P.astype('f4')),'n':put(N.astype('f4')),'c':put(C.astype('f4')),'i':put(T[:,::-1].astype('i4').copy())}
u,iv=np.unique(np.round(P,2),axis=0,return_inverse=True); q=iv.reshape(-1,3); q=q[(q[:,0]!=q[:,1])&(q[:,1]!=q[:,2])&(q[:,0]!=q[:,2])]; sp_,st=fs.simplify(u.astype('f4'),q.astype('i4'),target_count=1800); print('тень',len(st)); J['shade']={'p':put(sp_.astype('f4')),'n':put(np.tile(np.array([0,1,0],'f4'),(len(sp_),1))),'c':put(np.ones((len(sp_),4),'f4')),'i':put(st[:,::-1].astype('i4').copy())}
open(KIND+'.bin','wb').write(b''.join(buf)); json.dump(J,open(KIND+'.json','w')); print('готово',sum(len(b) for b in buf)//1024,'КБ')
