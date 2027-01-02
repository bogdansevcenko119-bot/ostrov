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
# ---------- кабина
KEY=[(.30,3.16,1.17,.30),(.36,3.22,1.205,.29),(.46,3.265,1.235,.28),(.75,3.29,1.245,.27),(1.10,3.30,1.25,.26),(1.50,3.29,1.25,.25),(1.86,3.25,1.25,.25),(2.3,3.16,1.248,.25),(2.95,2.99,1.24,.25),(3.10,2.91,1.235,.26),(3.28,2.74,1.225,.29),(3.45,2.50,1.205,.32),(3.60,2.20,1.175,.35),(3.71,1.88,1.13,.38),(3.77,1.58,1.06,.40)]
ky=np.array(KEY)
def prof(y): # гладкая кривая через узлы
    from numpy import interp
    o=[]
    for k in(1,2,3):
        xs=ky[:,0]; ys=ky[:,k]; d=np.gradient(ys,xs); i=min(len(xs)-2,max(0,int(np.searchsorted(xs,y))-1)); h=xs[i+1]-xs[i]; t=(y-xs[i])/h; o.append((2*t**3-3*t**2+1)*ys[i]+(t**3-2*t**2+t)*h*d[i]+(-2*t**3+3*t**2)*ys[i+1]+(t**3-t**2)*h*d[i+1])
    return o
ZB=1.02; BOW=.085
def ring(y,inset=0.0):
    zf,hw,r=prof(y); P=[]; zb=ZB
    for z in np.linspace(zb,zf-r,26)[:-1]: P.append((hw,z))
    for a in np.linspace(0,math.pi/2,12): # угол: суперэллипс мягче круга
        e=.86; cx=hw-r+r*math.copysign(abs(math.cos(a))**e,1); cz=zf-r-BOW*((hw-r)/hw)**2+(r)*math.sin(a)**e; P.append((cx,cz))
    for x in np.linspace(hw-r,-(hw-r),25)[1:-1]: P.append((x,zf-BOW*(x/hw)**2))
    Q=[(-x,z) for x,z in P[:37]][::-1]; P+=Q
    return [(x,y,z) for x,z in P]
YS=sorted(set([.30,.33,.36,.41,.46]+list(np.round(np.arange(.54,3.1,.08),3))+list(np.round(np.arange(3.1,3.771,.045),3))+[3.77]))
def skin():
    V=[];F=[];n=None
    for y in YS: R=ring(y); n=len(R); V+=R
    for j in range(len(YS)-1):
        for i in range(n): a=j*n+i; b=j*n+(i+1)%n; F.append((a,b,b+n,a+n))
    top=(len(YS)-1)*n; c=len(V); zt=(ZB+prof(3.77)[0])/2; V.append((0,3.80,zt)); F+=[(top+i,top+(i+1)%n,c) for i in range(n)]
    c=len(V); V.append((0,.30,2.1)); F+=[(i,c,(i+1)%n) for i in range(n)]
    o=ob('skin',V,F,'CarPaint',True); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
S=skin(); print('кожа',len(S.data.polygons))
def shell(o,t,mat_in):
    setm(o,'CarPaint'); o.data.materials.append(M(mat_in)); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=t; md.offset=-1; md.material_offset=1; md.material_offset_rim=1; md.use_even_offset=False; return app(o)
SH=shell(dup(S),.045,'pLiner')
xz=lambda y0=0: None
front=lambda cx,cy:(lambda u,v:(cx+u,cy+v,2.2),lambda u,v:(cx+u,cy+v,3.9))
side=lambda s,cz,cy,x0=.8:(lambda u,v:(s*x0,cy+v,cz+u),lambda u,v:(s*1.5,cy+v,cz+u))
# лобовое: сужается кверху
def wsP(g): # контур лобового в (x,y)
    P=[]; b,t=1.11+g,1.04+g; y0,y1=1.93-g,2.99+g; r=.13
    C=[(b,y0),(t,y1),(-t,y1),(-b,y0)]; n=len(C)
    for i in range(n):
        p=np.array(C[i]);a=np.array(C[i-1])-p;c=np.array(C[(i+1)%n])-p;a=a/np.linalg.norm(a);c=c/np.linalg.norm(c);p0=p+a*r;p1=p+c*r
        for t_ in np.linspace(0,1,9): P.append(tuple((1-t_)**2*p0+2*t_*(1-t_)*p+t_**2*p1))
    return P
def poly_round(C,r,n=8):
    P=[]; k=len(C)
    for i in range(k):
        p=np.array(C[i],float);a=np.array(C[i-1],float)-p;c=np.array(C[(i+1)%k],float)-p;rr=r[i] if isinstance(r,(list,tuple)) else r;a=a/np.linalg.norm(a)*rr;c=c/np.linalg.norm(c)*rr
        for t_ in np.linspace(0,1,n+1): P.append(tuple((1-t_)**2*(p+a)+2*t_*(1-t_)*p+t_**2*(p+c)))
    return P
f0=lambda u,v:(u,v,2.55); f1=lambda u,v:(u,v,3.9)
thin=shell(dup(S),.012,'CarGlass')
WS=boo(dup(thin),prism(wsP(-.006),f0,f1),'INTERSECT'); setm(WS,'CarGlass')
FR=boo(dup(thin),prism(wsP(.03),f0,f1),'INTERSECT'); FR=boo(FR,prism(wsP(-.05),f0,f1)); setm(FR,'CarBlack')
for o in(WS,FR):
    for v in o.data.vertices: v.co.y+=.012 if o is WS else .006 # стекло утоплено
SH=boo(SH,prism(wsP(.0),f0,f1))
# боковое окно и дверь (z,y)
WIN=[(1.50,2.06),(2.86,1.86),(2.93,2.00),(2.80,2.92),(1.50,2.92)]
WR=[.09,.07,.07,.10,.10]
DOOR=[(1.36,1.03),(2.98,1.03),(3.00,1.75),(2.90,3.03),(1.36,3.03)]
DR=[.07,.10,.12,.14,.07]
def off(P,g): # раздуть контур
    P=np.array(P); c=P.mean(0); n=len(P); o=[]
    for i in range(n): a=P[i-1];b=P[(i+1)%n]; t=b-a; t/=np.linalg.norm(t); m=np.array([t[1],-t[0]]); m*=np.sign(np.dot(m,P[i]-c)) or 1; o.append(tuple(P[i]+m*g))
    return o
win=poly_round(WIN,WR); door=poly_round(DOOR,DR)
def sp(P,s,x0=.75,x1=1.5,mat='CarBlack'): return prism(P,lambda u,v:(s*x0,v,u),lambda u,v:(s*x1,v,u),mat)
parts={'Body':[], 'DoorFL':[], 'DoorFR':[], 'SteeringWheel':[]}
ARCH=(1.9,.52,.68)
for s,nm in((1,'DoorFL'),(-1,'DoorFR')):
    gl=boo(dup(thin),sp(off(win,-.004),s),'INTERSECT'); setm(gl,'CarGlass')
    for v in gl.data.vertices: v.co.x-=s*.014
    rub=boo(dup(thin),sp(off(win,.022),s),'INTERSECT'); rub=boo(rub,sp(off(win,-.012),s)); setm(rub,'CarBlack')
    for v in rub.data.vertices: v.co.x+=s*.003
    D=boo(dup(SH),sp(door,s),'INTERSECT'); D=boo(D,sp(win,s)); parts[nm]+=[D,gl,rub]; SH=boo(SH,sp(off(door,.006),s))
    a=prism([(ARCH[0]+ARCH[2]*math.cos(t),ARCH[1]+ARCH[2]*math.sin(t)) for t in np.linspace(0,2*math.pi,49)[:-1]],lambda u,v:(s*.62,v,u),lambda u,v:(s*1.5,v,u)); SH=boo(SH,a)
    # ниша ступенек
    SH=boo(SH,sp(poly_round([(2.66,.40),(3.00,.40),(3.00,.98),(2.66,.98)],.035),s,1.0))
    for y in(.44,.66,.88): parts['Body'].append(box((s*1.12,y,2.83),(.24,.03,.33),'CarMetal',.006,1))
    parts['Body'].append(box((s*.99,.69,2.83),(.02,.62,.36),'CarBlack'))
    # кромка арки
    parts['Body'].append(arc([(s*1.235,.672),(s*1.262,.680),(s*1.262,.718),(s*1.235,.73)],-.16,math.pi+.16,48,'CarPlast',(0,ARCH[1],ARCH[0])))
    parts['Body'].append(arc([(s*.64,.70),(s*1.24,.70)],-.16,math.pi+.16,40,'CarBlack',(0,ARCH[1],ARCH[0]),False))
# решётки и фары
def fr(P,z0=2.9): return prism(P,lambda u,v:(u,v,z0),lambda u,v:(u,v,3.9))
UP=poly_round([(-.93,1.17),(.93,1.17),(.99,1.72),(-.99,1.72)],[.07,.07,.10,.10]); LO=poly_round([(-.74,.55),(.74,.55),(.80,.94),(-.80,.94)],.07)
SH=boo(SH,fr(UP)); SH=boo(SH,fr(LO))
for s in(1,-1):
    HL=poly_round([(s*.88,.60),(s*1.5,.60),(s*1.5,.97),(s*.93,.97)],.05); SH=boo(SH,fr(HL,2.55)); ln=boo(dup(thin),fr(off(HL,-.004),2.5),'INTERSECT'); setm(ln,'CarGlass'); parts['Body'].append(ln)
    hb=boo(dup(S),fr(HL,2.5),'INTERSECT'); hb.data.transform(Matrix.Translation(B(-s*.05,0,-.075))); setm(hb,'CarPiano'); parts['Body'].append(hb) # чаша фары
    for k,(x,z) in enumerate(((.98,3.13),(1.09,3.045))): parts['Body'].append(lathe([(-.05,.0),(-.02,.045),(.0,.062),(.012,.066)],24,'CarLens',axis='z',c=(s*x,.80,z))); parts['Body'].append(lathe([(-.02,.068),(.02,.068),(.02,.076),(-.02,.076)],24,'CarMetal',axis='z',c=(s*x,.80,z),closed=True))
    dr=[(s*(.915+.285*t),.655,3.215-.02*t-.20*t**2.4) for t in np.linspace(0,1,14)]; parts['Body'].append(tube(dr,.011,'CarDRL')); parts['Body'].append(tube([(s*.935,.93,3.205),(s*.915,.655,3.215)],.011,'CarDRL'))
mid=lambda x,z:z-BOW*(x/1.25)**2
def slat(y,w,h,d,mat,z=3.285,ang=.0): # планка по изгибу морды
    V=[];F=[];n=21; X=np.linspace(-w,w,n); pr=[(-d/2,-h/2),(d/2-.012,-h/2),(d/2,-h/2+.012),(d/2,h/2-.012),(d/2-.012,h/2),(-d/2,h/2)]
    for x in X:
        for a,b in pr: V.append((x,y+b+a*ang,mid(x,z)+a))
    k=len(pr)
    for i in range(n-1):
        for j in range(k): F.append((i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j))
    F+= [tuple(range(k)),tuple(range((n-1)*k,n*k))[::-1]]; return ob('sl',V,F,mat)
for i,y in enumerate((1.245,1.345,1.445,1.545,1.645)): parts['Body'].append(slat(y,.93+.011*i,.042,.055,'CarPiano' if i%2==0 else 'CarBlack',3.262,-.25)); 
parts['Body'].append(slat(1.225,.925,.010,.064,'CarMetal',3.272))
for i,y in enumerate((.62,.70,.78,.86)): parts['Body'].append(slat(y,.75+.01*i,.026,.05,'CarBlack',3.235,-.2))
for(w,y0,y1,z) in((1.0,1.15,1.75,3.14),(.83,.5,.97,3.12)): parts['Body'].append(prism([(-w,y0),(w,y0),(w,y1),(-w,y1)],lambda u,v,z=z:(u,v,z-.02),lambda u,v,z=z:(u,v,z),'CarGrille'))
parts['Body'].append(text('ONYX',.19,(0,1.815,mid(0,3.262)),'CarMetal',.012))
parts['Body']+= [slat(.335,1.0,.05,.10,'CarPlast',3.20)]
# номер
parts['Body'].append(box((0,.475,3.262),(.54,.125,.02),'CarBlack',.004,1)); parts['Body'].append(box((0,.475,3.274),(.52,.112,.006),'pPlate'))
# козырёк
V=[];F=[];n=25
for i,x in enumerate(np.linspace(-1.12,1.12,n)):
    zz=3.02-BOW*(x/1.24)**2-max(0,abs(x)-.95)*.55
    for(dz,y) in((.02,3.06),(.15,2.93),(.155,2.915),(.03,3.02)): V.append((x,y,zz+dz))
for i in range(n-1):
    for j in range(4): F.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
F+=[(0,1,2,3),tuple(range((n-1)*4,n*4))[::-1]]; parts['Body'].append(ob('vis',V,F,'CarPiano'))
for x in(-.84,-.42,0,.42,.84): parts['Body'].append(box((x,3.165,mid(x,2.90)),(.10,.03,.05),'CarAmbient',.008,1))
# зеркала
for s,nm in((1,'DoorFL'),(-1,'DoorFR')):
    L=parts[nm]; L.append(tube([(s*1.235,2.93,2.92),(s*1.36,2.96,3.02),(s*1.46,2.90,3.06),(s*1.47,2.70,3.06)],.022,'CarBlack',8)); L.append(tube([(s*1.24,2.02,2.92),(s*1.36,2.00,3.02),(s*1.46,2.06,3.06),(s*1.47,2.2,3.06)],.022,'CarBlack',8))
    L.append(box((s*1.475,2.62,3.07),(.25,.48,.16),'CarPaint',.05,4)); L.append(box((s*1.475,2.24,3.07),(.25,.24,.16),'CarBlack',.045,4)); L.append(box((s*1.47,2.62,2.987),(.205,.42,.006),'CarMirror',.0)); L.append(box((s*1.47,2.24,2.987),(.205,.19,.006),'CarMirror',.0))
    # ручка, обшивка двери, подлокотник
    L.append(box((s*1.262,1.66,1.53),(.03,.045,.22),'CarBlack',.012,2)); L.append(box((s*1.17,1.50,2.15),(.07,.86,1.40),'CarDoorCard',.02,2)); L.append(box((s*1.12,1.70,2.12),(.10,.07,.62),'CarLeather',.025,3)); L.append(box((s*1.13,1.20,2.15),(.07,.16,1.1),'CarPlast',.02,2)); L.append(box((s*1.10,1.82,2.45),(.03,.03,.16),'CarMetal',.01,2))
parts['DoorFL'].append(text('480',.085,(0,0,0),'CarMetal',.006)); t=parts['DoorFL'][-1]; t.data.transform(Matrix.Rotation(math.pi/2,4,'Z')); t.data.transform(Matrix.Translation(B(1.251,1.22,1.62)))
# ---------- салон
A=parts['Body']
A.append(box((0,1.20,2.05),(2.36,.06,2.02),'CarCarpet')); A.append(box((0,1.30,1.75),(.62,.22,1.35),'CarCarpet',.06,3))
# панель приборов: профиль вдоль x, середина ближе к лобовому, края обнимают водителя
def dash():
    V=[];F=[];n=41; X=np.linspace(-1.16,1.16,n)
    for x in X:
        w=.10*math.exp(-((x-.10)/.17)**2)+.06*(1/(1+math.exp(-(x-.98)/.05)))+.03*math.exp(-((x+.95)/.16)**2); zb=2.66-w; hump=.19*math.exp(-((x-.55)/.30)**4)
        pr=[(1.24,zb+.30),(1.42,zb+.16),(1.60,zb+.05),(1.72,zb+.0),(1.80+hump*.7,zb+.03),(1.845+hump,zb+.10),(1.86+hump*.9,zb+.18),(1.865+hump*.3,zb+.32),(1.88,min(3.10-abs(x)**3*.10,zb+.60)),(1.5,min(3.12-abs(x)**3*.10,zb+.60)),(1.24,min(3.12-abs(x)**3*.10,zb+.60))]
        V+=[(x,a,b) for a,b in pr]
    k=11
    for i in range(n-1):
        for j in range(k-1): F.append((i*k+j,(i+1)*k+j,(i+1)*k+j+1,i*k+j+1))
    o=ob('dash',V,F,'pDash',True); return o
d=dash(); A.append(d)
A.append(box((.57,1.945,2.625),(.50,.20,.05),'CarPiano',.02,3,rot=('x',.16))); A.append(box((-.02,1.80,2.525),(.36,.25,.04),'CarPiano',.015,3,rot=('x',.20)))
SCR=[['CarScreen',(.57,1.948,2.596),.42,.150,0.0,.16],['CarCenter',(-.02,1.803,2.500),.325,.215,.0,.20]]
for x in(-1.02,-.36,.26,.92): A.append(box((x,1.74,2.625 if abs(x)<.9 else 2.60),(.13,.075,.03),'CarBlack',.012,2)); [A.append(box((x,1.715+.017*i,2.607 if abs(x)<.9 else 2.582),(.115,.004,.012),'CarMetal')) for i in range(4)]
for i in range(6): A.append(box((-.145+.05*i,1.645,2.575),(.036,.022,.02),'CarBtn2',.004,1))
A.append(tube([(-1.10,1.80,2.66),(-.5,1.80,2.655),(-.24,1.80,2.645)],.006,'CarAmbient',6))
A.append(tube([(.62,1.50,2.70),(.62,1.80,2.44),(.62,1.965,2.30)],.05,'CarPlast',10)) # колонка
for s in(1,-1): A.append(tube([(.62,1.93,2.35),(.62+s*.19,1.96,2.33)],.011,'CarBlack',6))
for x,m in((.36,'CarBlack'),(.50,'CarBlack'),(.76,'CarBlack')): A.append(box((x,1.36,2.74),(.07,.13,.02),'CarMetal',.01,1,rot=('x',-.5)))
def seat(x,z,drv):
    L=[]; L.append(box((x,1.36,z),(.40,.22,.42),'CarPlast',.03,2)); L.append(box((x,1.56,z+.04),(.50,.17,.52),'CarLeather',.06,4)); L.append(box((x,1.625,z+.05),(.30,.07,.46),'CarBlack',.03,3))
    for s in(1,-1): L.append(box((x+s*.225,1.63,z+.03),(.085,.11,.48),'CarLeather',.04,4)); L.append(box((x+s*.235,1.98,z-.235),(.095,.58,.15),'CarLeather',.045,4,rot=('x',-.16)))
    L.append(box((x,1.98,z-.27),(.48,.68,.13),'CarLeather',.05,4,rot=('x',-.16))); L.append(box((x,1.97,z-.215),(.29,.60,.06),'CarBlack',.028,3,rot=('x',-.16))); L.append(box((x,2.41,z-.335),(.27,.19,.10),'CarLeather',.04,4,rot=('x',-.12)))
    L.append(tube([(x+(.25 if x>0 else -.25),2.28,z-.33),(x+(.20 if x>0 else -.20),2.10,z-.22),(x-(.19 if x>0 else -.19),1.68,z-.12)],.018,'CarBelt',4)); s=-1 if x>0 else 1; L.append(box((x+s*.30,1.80,z-.03),(.07,.06,.34),'CarLeather',.025,3)); return L
A+=seat(.62,1.87,1); A+=seat(-.62,1.87,0)
A.append(box((0,1.50,1.28),(2.30,.50,.44),'CarPlast',.02,2)); A.append(box((0,1.83,1.28),(2.28,.16,.46),'CarBlack',.06,4)); A.append(box((.86,1.95,1.27),(.46,.11,.34),'CarLiner',.05,4))
A.append(box((0,2.35,1.085),(2.34,.95,.02),'pLiner')); A.append(box((0,3.12,2.62),(2.1,.22,.42),'CarPlast',.05,3)); 
for x in(-.62,0,.62): A.append(box((x,3.10,2.402),(.54,.13,.012),'CarBlack',.01,1))
for s in(1,-1): A.append(box((s*.56,2.92,2.80),(.92,.02,.20),'CarLiner',.008,1))
# руль: 4 спицы, ось наклонена
RC=Vector(B(.62,1.99,2.28)); W=parts['SteeringWheel']
tor=[];R0=.215;r0=.0155
V=[];F=[]
for i in range(56):
    a=2*math.pi*i/56
    for j in range(10): b=2*math.pi*j/10; V.append(((R0+r0*math.cos(b))*math.cos(a),(R0+r0*math.cos(b))*math.sin(a),r0*math.sin(b)))
for i in range(56):
    for j in range(10): F.append((i*10+j,((i+1)%56)*10+j,((i+1)%56)*10+(j+1)%10,i*10+(j+1)%10))
W.append(ob('rim',V,F,'CarLeather',True)); W.append(box((0,-.005,.012),(.19,.15,.045),'CarPlast',.03,4)); W.append(text('ONYX',.03,(0,-.005,.0),'CarMetal',.002)); W[-1].data.transform(Matrix.Rotation(math.pi,4,'Z')); W[-1].data.transform(Matrix.Translation(B(0,0,-.013)))
for a in(18,162,218,322): q=math.radians(a); W.append(tube([(.07*math.cos(q),.06*math.sin(q),.015),(.15*math.cos(q),.15*math.sin(q),.012),(.212*math.cos(q),.212*math.sin(q),0)],.014,'CarPlast',6))
for s in(1,-1): W.append(box((s*.125,.022,.004),(.055,.05,.012),'CarBtn',.008,2))
TL=.42 # наклон руля
for o in W: o.data.transform(Matrix.Rotation(-TL,4,'X')) # верх руля от водителя
# ---------- кабина сверху/сзади, рама, обвес
A.append(box((0,2.0,1.0),(2.36,2.8,.05),'CarPlast',.02,2))
for s in(1,-1):
    A.append(box((s*.43,.84,-.15),(.085,.27,5.2),'CarBlack',.008,1)); A.append(box((s*1.215,2.38,.80),(.045,2.35,.44),'CarPaint',.02,3)) # боковые обтекатели
    sk=box((s*1.19,.72,.10),(.07,.66,1.62),'CarPaint',.03,3); A.append(sk); A.append(box((s*1.19,.37,.10),(.06,.06,1.60),'CarPlast',.02,2)); A.append(box((s*1.228,.74,.10),(.008,.012,1.55),'CarBlack'))
    A.append(box((s*.98,1.07,.10),(.50,.035,1.62),'CarMetal',.006,1))
    # крылья задних колёс
    ar=prism([(-1.9+.60*math.cos(t),.52+.60*math.sin(t)) for t in np.linspace(-.1,math.pi+.1,25)]+[(-1.9+.575*math.cos(t),.52+.575*math.sin(t)) for t in np.linspace(math.pi+.1,-.1,25)],lambda u,v:(s*.60,v,u),lambda u,v:(s*1.25,v,u),'CarPlast'); A.append(ar)
    A.append(box((s*.93,.30,-2.53),(.60,.36,.012),'CarBlack',.004,1))
    A.append(box((s*.95,.80,-2.62),(.42,.15,.07),'CarBlack',.012,2)); A.append(box((s*1.04,.80,-2.66),(.20,.115,.012),'CarTailLight',.004,1)); A.append(box((s*.85,.80,-2.66),(.15,.115,.012),'pOrange',.004,1))
A.append(box((0,.80,-2.60),(1.45,.13,.08),'CarBlack',.01,1)); A.append(box((0,.63,-2.60),(.54,.125,.02),'CarBlack',.004,1)); A.append(box((0,.63,-2.612),(.52,.112,.004),'pPlate'))
for z in(-.9,-.2,.6): A.append(box((0,.84,z),(.80,.16,.10),'CarBlack',.01,1))
A.append(lathe([(-.42,0),(-.42,.33),(-.40,.35),(.40,.35),(.42,.33),(.42,0)],32,'CarMetal',axis='z',c=(-.80,.72,.12))) ; A.append(box((.82,.74,.12),(.50,.52,1.0),'CarPlast',.03,2))
# задний мост, карданный вал, подвеска
A.append(lathe([(-.86,.075),(.86,.075)],16,'CarBlack',c=(0,.52,-1.9))); A.append(lathe([(-.16,.0),(-.14,.15),(0,.20),(.14,.15),(.16,0)],20,'CarBlack',axis='z',c=(0,.52,-1.86))); A.append(lathe([(-1.85,.055),(1.2,.055)],12,'CarMetal',axis='z',c=(0,.62,0))); A.append(lathe([(-.86,.06),(.86,.06)],14,'CarBlack',c=(0,.50,1.9)))
for s in(1,-1):
    for z in(-2.25,-1.55): A.append(lathe([(.50,.09),(.55,.13),(.62,.10),(.66,.13),(.71,.09)],18,'CarBlack',axis='y',c=(s*.43,0,z)))
# седло
pl=prism([(.48*math.cos(t),.44*math.sin(t)) for t in np.linspace(0,2*math.pi,41)[:-1]],lambda u,v:(u,1.06,-1.62+v),lambda u,v:(u,1.115,-1.62+v),'CarMetal'); pl=boo(pl,prism([(-.03,-.0),(.03,-.0),(.20,-.6),(-.20,-.6)],lambda u,v:(u,1.0,-1.62+v),lambda u,v:(u,1.2,-1.62+v))); A.append(pl)
for s in(1,-1): A.append(box((s*.38,1.0,-1.62),(.07,.14,.30),'CarBlack',.01,1))
A.append(box((0,1.0,-.95),(.84,.02,.9),'CarMetal',.004,1))
for k,(x,mt) in enumerate(((-.22,'pRed'),(0,'CarBlack'),(.22,'pBlue'))): # шланги
    P=[(x+.035*math.cos(t*2*math.pi*14),1.35+.55*abs(t-.5)*2*(1 if t<.5 else .35)+.035*math.sin(t*2*math.pi*14),.93-1.05*t) for t in np.linspace(0,1,190)]; A.append(tube(P,.007,mt,4))
A.append(box((0,1.72,.965),(.72,.16,.05),'CarBlack',.01,1))
parts['Body']+=[SH,WS,FR]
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
WH={}
for nm,x,z,rear in(('WheelFL',1.05,1.9,0),('WheelFR',-1.05,1.9,0),('WheelRL',1.075,-1.9,1),('WheelRR',-1.075,-1.9,1)): WH[nm]=(wheel(1 if x>0 else -1,rear),(x,.515,z))
# ---------- выгрузка
buf=[]; n0=0
def put(a):
    global n0
    a=np.ascontiguousarray(a); b=a.astype('<f4' if a.dtype.kind=='f' else '<i4').ravel(); buf.append(b.tobytes()); r=[n0,len(b)]; n0+=len(b); return r
J={'parts':[],'pv':{},'scr':SCR}; FARP=[];FARN=[];FARC=[];FART=[];fo=0
COLF={'CarPaint':(.55,.02,.02),'CarGlass':(.015,.02,.025),'CarMetal':(.45,.46,.48),'CarRim':(.5,.51,.53),'CarLens':(.9,.9,.9),'CarDRL':(.95,.95,1),'CarTailLight':(.5,.01,.01),'pPlate':(.8,.8,.8),'CarAmbient':(.9,.5,.1),'pOrange':(.8,.3,.02)}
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
PV={'Body':(0,0,0),'DoorFL':(1.24,1.03,2.97),'DoorFR':(-1.24,1.03,2.97),'SteeringWheel':(.62,1.99,2.28)}
for o in W: o.data.transform(Matrix.Translation(RC))
for g,L in parts.items(): emit(g,L,PV[g])
for g,(L,p) in WH.items():
    for o in L: o.data.transform(Matrix.Translation(B(*p)))
    emit(g,L,p)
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
u,iv=np.unique(np.round(P,2),axis=0,return_inverse=True); q=iv.reshape(-1,3); q=q[(q[:,0]!=q[:,1])&(q[:,1]!=q[:,2])&(q[:,0]!=q[:,2])]; sp_,st=fs.simplify(u.astype('f4'),q.astype('i4'),target_count=3500); print('тень',len(st)); J['shade']={'p':put(sp_.astype('f4')),'n':put(np.tile(np.array([0,1,0],'f4'),(len(sp_),1))),'c':put(np.ones((len(sp_),4),'f4')),'i':put(st[:,::-1].astype('i4').copy())}
open('truck.bin','wb').write(b''.join(buf)); json.dump(J,open('truck.json','w')); print('готово',sum(len(b) for b in buf)//1024,'КБ')
