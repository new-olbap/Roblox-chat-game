"""Modélise tous les éléments de la fête foraine dans Blender.
Usage : python3 modeles.py            -> FeteForaine.blend + FeteForaine_modeles.fbx
        python3 modeles.py apercus    -> ajoute les images dans ../apercus
        python3 modeles.py film roue  -> images de l'aperçu animé dans ../jeu/sortie/film_roue (après lune run ../jeu/filmer.luau)
Repère : celui de Roblox (Y en haut, -Z devant), en studs. Un objet par couleur : <Modele>__<Couleur>,
suffixe N = néon, Var = couleur choisie à la pose."""
import bpy, bmesh, json, math, os, random, sys
from math import pi, sin, cos, tan
from mathutils import Matrix, Vector as V
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = f"{ICI}/../jeu/sortie"
POSES = json.load(open(f"{ICI}/poses.json"))
CC = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))  # Roblox -> Blender
COUL = dict(Rose="FF2F92",Jaune="FFE14D",Cyan="21D4FD",Violet="8B5CFF",Blanc="FFFFFF",Sombre="241C50",Nuit="3A3370",Chemin="544A96",
            Dalle="6A5DB8",Metal="5A5480",Bois="B9703F",Dore="E9B44C",Creme="FFE9C7",Noir="17122E",Disque="463C6E",Coeur="FFFFFF")
NEONS = ["RoseN","JauneN","CyanN","VioletN"]
random.seed(4)
def T(x=0,y=0,z=0): return Matrix.Translation((x,y,z))
def RX(a): return Matrix.Rotation(a,4,'X')
def RY(a): return Matrix.Rotation(a,4,'Y')
def RZ(a): return Matrix.Rotation(a,4,'Z')
def E(x,y=None,z=None): return Matrix.Diagonal((x,x if y is None else y,x if z is None else z,1))
I = Matrix()

class Modele:
    def __init__(s): s.b = {}
    def bm(s,k): return s.b.setdefault(k,bmesh.new())
    def ajoute(s,k,verts,faces,M=I):
        b=s.bm(k); vs=[b.verts.new(M@V(v)) for v in verts]
        for f in faces:
            try: b.faces.new([vs[i] for i in f])
            except ValueError: pass
    def fusion(s,k,src,M=I):
        me=bpy.data.meshes.new("t"); src.to_mesh(me); src.free(); me.transform(M)
        if M.determinant()<0: me.flip_normals()
        s.bm(k).from_mesh(me); bpy.data.meshes.remove(me)
    def boite(s,k,w,h,d,M=I,r=.12,seg=2):
        b=bmesh.new(); bmesh.ops.create_cube(b,size=1); bmesh.ops.transform(b,matrix=E(w,h,d),verts=b.verts)
        r=min(r,min(w,h,d)*.45)
        if r>0: bmesh.ops.bevel(b,geom=b.edges[:],offset=r,segments=seg,profile=.5,affect='EDGES')
        s.fusion(k,b,M)
    def boule(s,k,r,M=I,u=14,v=9):
        b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=u,v_segments=v,radius=r); s.fusion(k,b,M)
    def tour(s,k,prof,M=I,seg=24,a0=0,a1=2*pi):
        """Révolution d'un profil [(rayon, y)] autour de Y. k peut être une liste de couleurs alternées."""
        ks=k if isinstance(k,list) else [k]; plein=abs(a1-a0-2*pi)<1e-6
        for j in range(seg):
            a,b=a0+(a1-a0)*j/seg,a0+(a1-a0)*(j+1)/seg; vs=[];fs=[]
            for r,y in prof: vs+=[(r*sin(a),y,r*cos(a)),(r*sin(b),y,r*cos(b))]
            for i in range(len(prof)-1):
                q=[2*i,2*i+1,2*i+3,2*i+2]
                if prof[i][0]<1e-5: q=[2*i,2*i+3,2*i+2]
                elif prof[i+1][0]<1e-5: q=[2*i,2*i+1,2*i+2]
                fs.append(q)
            s.ajoute(ks[j%len(ks)],vs,fs,M)
    def cyl(s,k,r,h,M=I,seg=20,r2=None,c=.08):
        r2=r if r2 is None else r2; c=min(c,h*.4,r*.4,max(r2,.01)*.4)
        s.tour(k,[(0,-h/2),(r-c,-h/2),(r,-h/2+c),(r2,h/2-c),(r2-c,h/2),(0,h/2)],M,seg)
    def tube(s,k,pts,r,M=I,seg=8,ferme=False):
        pts=[V(p) for p in pts]; n=len(pts); vs=[];fs=[]
        rr=r if isinstance(r,list) else [r]*n; haut=None
        for i,p in enumerate(pts):
            t=(pts[(i+1)%n]-pts[i-1]) if ferme else pts[min(i+1,n-1)]-pts[max(i-1,0)]
            t.normalize()
            if haut is None: haut=t.orthogonal().normalized()
            haut=(haut-t*haut.dot(t)).normalized(); w=t.cross(haut)
            vs+=[p+(haut*cos(2*pi*j/seg)+w*sin(2*pi*j/seg))*rr[i] for j in range(seg)]
        for i in range(n if ferme else n-1):
            for j in range(seg):
                a,b=i*seg+j,i*seg+(j+1)%seg; c=((i+1)%n)*seg; fs.append([a,b,c+(j+1)%seg,c+j])
        if not ferme: fs+=[list(range(seg))[::-1],[(n-1)*seg+j for j in range(seg)]]
        s.ajoute(k,vs,fs,M)
    def anneau(s,k,R,r,M=I,n=48,seg=8): s.tube(k,[(R*cos(2*pi*i/n),R*sin(2*pi*i/n),0) for i in range(n)],r,M,seg,True)
    def extr(s,k,poly,d,M=I):
        n=len(poly); vs=[(x,y,-d/2) for x,y in poly]+[(x,y,d/2) for x,y in poly]
        s.ajoute(k,vs,[list(range(n))[::-1],list(range(n,2*n))]+[[i,(i+1)%n,n+(i+1)%n,n+i] for i in range(n)],M)
    def etoile(s,k,R,d,M=I,n=5,q=.48):
        p=[((R if i%2==0 else R*q)*sin(i*pi/n),(R if i%2==0 else R*q)*cos(i*pi/n)) for i in range(2*n)]
        c=[(0,0,-d),(0,0,d)]; vs=[(x,y,0) for x,y in p]+c; m=2*n
        s.ajoute(k,vs,[[(i+1)%m,i,m] for i in range(m)]+[[i,(i+1)%m,m+1] for i in range(m)],M)
    def texte(s,k,t,h,d,M=I,larg=None):
        cu=bpy.data.curves.new("t",'FONT'); cu.body=t; cu.font=POLICE; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.size=h
        cu.extrude=d/2; cu.space_character=1.08; cu.resolution_u=3
        o=bpy.data.objects.new("t",cu); bpy.context.collection.objects.link(o); bpy.context.view_layer.update()
        me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); w=o.dimensions.x
        f=min(1,larg/w) if larg else 1
        me.transform(M@RY(pi)@E(f)); s.bm(k).from_mesh(me)   # le texte regarde vers -Z
        bpy.data.objects.remove(o); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me)
    def argile(s,k,formes,M=I,grain=.13,tris=2600):
        """Forme organique : boules (centre, rayon, échelle) et boudins (points, rayons) fondus ensemble."""
        m=Modele()
        for f in formes:
            if isinstance(f[0],list): m.tube("x",f[0],f[1],seg=12); [m.boule("x",f[1][i],T(*f[0][i])) for i in (0,-1)]
            else: m.boule("x",f[1],T(*f[0])@E(*(f[2] if len(f)>2 else (1,1,1))),20,14)
        me=bpy.data.meshes.new("a"); m.b["x"].to_mesh(me); o=bpy.data.objects.new("a",me); bpy.context.collection.objects.link(o)
        r=o.modifiers.new("r",'REMESH'); r.mode='VOXEL'; r.voxel_size=grain
        l=o.modifiers.new("l",'SMOOTH'); l.iterations=5; l.factor=.5
        bpy.context.view_layer.update(); e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); n=sum(len(p.vertices)-2 for p in e.data.polygons)
        if n>tris: d=o.modifiers.new("d",'DECIMATE'); d.ratio=tris/n
        bpy.context.view_layer.update(); r2=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); r2.transform(M); s.bm(k).from_mesh(r2)
        bpy.data.objects.remove(o)
    def guirlande(s,a,b,fl,n,r=.36,fil="Sombre"):
        a,b=V(a),V(b); p=lambda t:a.lerp(b,t)-V((0,sin(t*pi)*fl,0))
        s.tube(fil,[p(i/(n*2)) for i in range(n*2+1)],.07,seg=5)
        for i in range(1,n): s.ampoule(NEONS[i%4],r,T(*p(i/n)))
    def ampoule(s,k,r,M=I):
        s.cyl("Sombre",r*.45,r*.7,M@T(0,-r*.2,0),8); s.tour(k,[(0,-r*2.5),(r*.6,-r*2.3),(r,-r*1.55),(r*.8,-r*.8),(r*.4,-r*.4)],M,10)
    def auvent(s,w,y,z0,z1,k,M=I,chute=2.4):
        """Toile rayée bombée avec festons. z0 = devant."""
        n=max(4,round(w/2.6)); n+=1-n%2; l=w/n; m=7
        f=lambda t:(z0+(z1-z0)*t, y-chute*(1-t)**1.7)
        for i in range(n):
            c=k if i%2==0 else "Blanc"; x0=-w/2+i*l
            vs=[];fs=[]
            for j in range(m+1):
                z,h=f(j/m)
                for x,e in ((x0,0),(x0+l/2,.22),(x0+l,0)): vs+=[(x,h+e,z),(x,h+e-.22,z)]
            for j in range(m):
                a,b=j*6,j*6+6
                fs+=[[a,a+2,b+2,b],[a+2,a+4,b+4,b+2],[a+3,a+1,b+1,b+3],[a+5,a+3,b+3,b+5],[a+1,a,b,b+1],[a+4,a+5,b+5,b+4]]
            fs+=[[2,0,1,3],[4,2,3,5],[m*6,m*6+2,m*6+3,m*6+1],[m*6+2,m*6+4,m*6+5,m*6+3]]
            s.ajoute(c,vs,[q[::-1] for q in fs],M)
            z,h=f(0); fe=[(x0,.1),(x0+l,.1)]+[(x0+l/2+l/2*cos(a*pi/8),-.75-l*.38*sin(a*pi/8)) for a in range(9)]
            s.extr(c,[(X,Y) for X,Y in fe][::-1],.2,M@T(0,h,z))
            s.ampoule("JauneN",.27,M@T(x0+l/2,h-.2,z+.9))
    def enseigne(s,t,w,h,k,cadre,M=I):
        s.boite("Sombre",w,h,.8,M,.4,3)
        R=min(h*.32,1.6); X,Y=w/2,h/2; pts=[]
        for cx,cy,a0 in ((X-R,Y-R,0),(-X+R,Y-R,pi/2),(-X+R,-Y+R,pi),(X-R,-Y+R,1.5*pi)): pts+=[(cx+R*cos(a0+i*pi/10),cy+R*sin(a0+i*pi/10),-.5) for i in range(6)]
        s.tube(cadre,pts,.2,M,6,True); s.texte(k,t,h*.62,.35,M@T(0,-h*.02,-.55),w-2.6)

def cercle(n,r,dec=0): return [((i+dec)/n*2*pi,r*sin((i+dec)/n*2*pi),r*cos((i+dec)/n*2*pi)) for i in range(n)]
def courbe(p0,p1,p2,n=8): return [tuple(V(p0)*(1-t)**2+V(p1)*2*t*(1-t)+V(p2)*t*t) for t in [i/n for i in range(n+1)]]
F={}
def modele(f): F[f.__name__]=f; return f

@modele
def Place(m):
    m.tour("Chemin",[(42,0),(42,.12),(41.6,.2),(0,.2)],seg=64)
    def dalles(r0,r1,n,ks,dec):
        for i in range(n):
            a0,a1=(i+dec)/n*2*pi,(i+1+dec)/n*2*pi; g=.14; e=max(2,int(70/n)); pts=[]
            a=[a0+g/r0+(a1-a0-2*g/r0)*j/e for j in range(e+1)]; b=[a0+g/r1+(a1-a0-2*g/r1)*j/e for j in range(e+1)]
            p=[(r0*sin(x),r0*cos(x)) for x in a]+[(r1*sin(x),r1*cos(x)) for x in b[::-1]]; q=len(p)
            c=V((sum(x for x,_ in p)/q,sum(z for _,z in p)/q)); hi=[tuple(c+(V(x)-c)*.965) for x in p]
            m.ajoute(ks[i%len(ks)],[(x,.18,z) for x,z in p]+[(x,.3,z) for x,z in hi],[[k,(k+1)%q,q+(k+1)%q,q+k] for k in range(q)]+[list(range(q,2*q))])
    dalles(6,11,12,["Violet","Dalle"],0); dalles(11.2,16,20,["Dalle"],.5); dalles(16.2,21.4,28,["Dalle"],0)
    dalles(24,30,32,["Dalle","Violet"],0); dalles(30.2,36,40,["Dalle"],.5); dalles(36.2,41.2,48,["Dalle"],0)
    m.tour("RoseN",[(22.2,.2),(22.2,.34),(23.2,.34),(23.2,.2)],seg=64)
    for cx,cz,w,d in ((0,-56,14,28),(-52,-14,28,12),(52,-14,34,12),(0,52,14,20)):
        nx,nz=round(w/4.6),round(d/4.6)
        for i in range(nx):
            for j in range(nz): m.boite("Violet" if (i+j)%5==0 else "Dalle",w/nx-.25,.3,d/nz-.25,T(cx-w/2+(i+.5)*w/nx,.12,cz-d/2+(j+.5)*d/nz),.1,1)
@modele
def PorteVoix(m):
    m.tour(["Rose","Blanc"],[(4.5,0),(4.5,.9),(4.1,1.3)],seg=24); m.tour("Dore",[(4.6,.95),(4.7,1.15),(4.5,1.35),(3.4,1.5),(3.1,2.1),(1.4,2.7),(.9,3.6),(.7,4.2)],seg=32)
    m.tour("JauneN",[(3.45,1.5),(3.6,1.62),(3.4,1.75)],seg=32)
    m.tour("Blanc",[(.6,4),(.55,9.4)],seg=20); m.tour("Dore",[(.6,5.6),(.95,5.8),(.95,6.1),(.6,6.3)],seg=20); m.tour("Violet",[(.6,9),(1.3,9.4),(1.5,10.4),(1.3,11.4),(.5,11.9)],seg=24)
    m.tube("RoseN",[(.72*sin(i*.55),4.3+i*.1,.72*cos(i*.55)) for i in range(48)],.12,seg=6)
    for i in range(4):
        M=RY(i*pi/2+pi/4)@T(0,10.4,0)@RX(-pi/2+.18)
        m.tour("Rose" if i%2 else "Violet",[(.45,.9),(.55,2),(.8,3),(1.35,3.9),(2.2,4.5),(2.1,4.5),(1.2,3.8),(.6,2.8),(0,2.6)],M,28); m.tour("JauneN",[(2.2,4.35),(2.36,4.5),(2.2,4.66),(2.04,4.5)],M,28); m.boule("Dore",.42,M@T(0,3.4,0))
    m.etoile("JauneN",1.6,.5,T(0,13.3,0))
@modele
def Banc(m):
    for i in range(4): m.boite("Var",9,.3,.56,T(0,1.95+(.04 if i in(0,3) else 0),-1.05+i*.66),.12)
    for i in range(3): m.boite("Var",9,.62,.28,T(0,2.75+i*.74,1.35+i*.13)@RX(.17),.12)
    for x in (-3.9,3.9):
        m.tube("Dore",[(x,0,-1.1),(x,.5,-1.15),(x,1.2,-.95),(x,1.75,-1.1)],.17); m.tube("Dore",[(x,0,1.5),(x,.7,1.2),(x,1.7,1.15),(x,3,1.45),(x,4.5,1.75)],.17); m.tube("Dore",[(x,1.75,-1.1),(x,1.7,0),(x,1.72,1.15)],.15)
        m.tube("Dore",[(x,1.7,-1.1),(x,2.7,-1.25),(x,3.1,-.8),(x,3.05,.3),(x,3,1.4)],.15); m.boule("Dore",.26,T(x,4.65,1.77)); m.boule("Dore",.24,T(x,.12,-1.1)); m.boule("Dore",.24,T(x,.12,1.5))
@modele
def Table(m):
    m.tour("Var",[(2.1,0),(2.1,.2),(1.2,.45),(.42,.8),(.38,2.7),(1,2.95)],seg=20)
    m.tour(["Var","Blanc"],[(0,3.62),(1.95,3.62),(2.35,3.55),(2.45,3.3),(2.3,3.05),(0,2.95)][::-1],seg=16)
    for a,x,z in cercle(4,4.4): m.tour("Metal",[(.85,0),(.85,.14),(.24,.32),(.22,.75)],T(x,0,z),14); m.tour("Var",[(0,.7),(1,.72),(1.2,.9),(1.15,1.12),(.8,1.22),(0,1.24)],T(x,0,z),18); m.tour("Dore",[(1.18,.78),(1.27,.88),(1.2,.98)],T(x,0,z),18)
    m.tour("Rose",[(.32,3.62),(.45,4.55)],T(.8,0,.4),12); m.tour("Blanc",[(.45,4.5),(.52,4.6),(0,4.62)],T(.8,0,.4),12); m.tube("Rose",[(.8,4.5,.4),(.9,5.2,.5),(1.15,5.4,.55)],.07,seg=6)
@modele
def Lampadaire(m):
    m.tour("Violet",[(1.5,0),(1.5,.5),(1.1,.8),(1,1.7),(.6,2.2),(.42,3),(.3,14.8)],seg=16)
    for y,r in ((.55,1.55),(2.1,.75),(8,.5),(14.4,.52)): m.tour("Dore",[(r-.14,y-.18),(r,y),(r-.14,y+.18)],seg=16)
    m.tour("Dore",[(.3,14.6),(.9,15.1),(1,15.4),(.5,15.6)],seg=16); m.boule("VarN",1.25,T(0,16.7,0),18,12); m.tour("Violet",[(1.1,17.4),(1.3,17.5),(.5,18.3),(.18,18.7),(0,19.3)],seg=16)
    for s in (-1,1):
        m.tube("Dore",[(0,11,0)]+courbe((s*.2,11.2,0),(s*2.6,11.4,0),(s*2.5,13,0))+courbe((s*2.5,13,0),(s*2.3,13.9,0),(s*1.5,13.4,0),5),.14,seg=6); m.tour("Violet",[(.75,-.1),(.3,.35),(0,.4)],T(s*2.35,11.6,0),12); m.boule("VarN",.5,T(s*2.35,11.35,0),12,8)
@modele
def Guirlande(m): m.guirlande((0,-.2,15.31),(0,-.2,-15.31),4,11,.42)
@modele
def Cloture(m):
    m.tour("Violet",[(.75,0),(.75,.4),(.4,.7),(.34,5.4),(.6,5.7),(.3,6.1)],seg=8); m.boule("VarN",.55,T(0,6.6,0),8,6)
    m.tube("RoseN",[(i*1.3,4.9-sin(i*pi/8)*.7,0) for i in range(9)],.13,seg=4); m.tube("Blanc",[(0,1.6,0),(10.4,1.6,0)],.13,seg=4)
    for i in range(1,8): m.tube("Blanc",[(i*1.3,.2,0),(i*1.3,3.4-sin(i*pi/8)*.8,0)],[.1,.13],seg=4); m.boule("Dore",.2,T(i*1.3,3.5-sin(i*pi/8)*.8,0),5,4)
@modele
def Arche(m):
    for s in (-1,1):
        M=T(s*15,0,0); m.tour(["Violet","Rose"],[(3.1,0),(3.1,1.6),(2.7,2)],M,16); m.tour("Dore",[(3.2,1.7),(3.3,1.95),(2.4,2.4),(1.7,2.8)],M,24); m.tour("Blanc",[(1.5,2.6),(1.35,20.5)],M,24)
        for p in (0,pi): m.tube("RoseN",[(1.56*sin(p+i*.32),3+i*.24,1.56*cos(p+i*.32)) for i in range(73)],.2,M,6)
        m.tour("Dore",[(1.4,20),(2.2,20.7),(2.4,21.2),(1.6,21.7)],M,24); m.boule("JauneN",1.9,T(s*15,23.4,0),20,14); m.tour("Dore",[(.6,25),(.8,25.3),(.2,25.8),(0,26.6)],M,12)
    for R,k,r in ((15.6,"Violet",.7),(17.2,"CyanN",.28),(14.2,"RoseN",.28)):
        m.tube(k,[(R*cos(a*pi/28),20.6+R*.5*sin(a*pi/28),0) for a in range(29)],r)
    for i in range(1,18): a=i*pi/18; m.boule(NEONS[i%3],.42,T(15.6*cos(a),20.6+7.8*sin(a),-.8),8,6); m.boule(NEONS[i%3],.42,T(15.6*cos(a),20.6+7.8*sin(a),.8),8,6)
    m.etoile("JauneN",3.2,.9,T(0,30.6,0)); m.boite("Sombre",27,6,1.6,T(0,21,0),.7,3)
    for r in (0,pi): m.enseigne("FÊTE FORAINE",27,6,"JauneN","RoseN",RY(r)@T(0,21,-.6))
@modele
def RoueTourne(m):
    for d in (-5,5):
        m.anneau("Rose",34,.55,T(0,0,d),72); m.anneau("RoseN",34.7,.24,T(0,0,d*1.06),72,6); m.anneau("VioletN",24,.34,T(0,0,d),60,6); m.anneau("Blanc",32,.24,T(0,0,d),60,6)
        for i in range(24):
            a=i*pi/12; u=lambda r,b=a:(r*cos(b),r*sin(b),d); m.tube("Blanc" if i%2 else "Cyan",[u(2.4),u(34)],.26,seg=6)
            m.tube("Blanc",[u(32),u(34,a+pi/24)],.16,seg=5); m.tube("Blanc",[u(34,a+pi/24),u(32,a+pi/12)],.16,seg=5)
        s=1 if d>0 else -1; M=T(0,0,d)@RX(s*pi/2)
        m.tour(["Rose","Blanc"],[(6.4,-.1),(6.2,.5),(3.2,1.1)],M,24); m.tour("Dore",[(6.5,-.2),(6.7,.1),(6.4,.4)],M,32); m.tour("JauneN",[(3.3,1),(3.1,1.4),(1.6,1.9),(0,2)],M,24)
        for a,x,y in cercle(12,5): m.boule("JauneN",.34,T(x,y,d+s*.75),8,6)
    for i in range(12): a=i*pi/6; m.tube("Violet",[(29*cos(a),29*sin(a),-5),(29*cos(a),29*sin(a),5)],.22,seg=6)
    m.cyl("Dore",1.7,16,RX(pi/2),20)
@modele
def AmpoulesRoue(m):
    """Un rayon d'ampoules, posé 24 fois : le jeu les allume en vague."""
    for d in (-5,5):
        for r,t,z,u,v in ((34,1.1,1.16,10,7),(24,.7,1.1,8,6),(14,.55,1.06,8,6)): m.boule("VarN",t,T(r,0,d*z),u,v)
@modele
def RoueSupport(m):
    for d in (-1,1):
        for s in (-1,1):
            a,b=V((0,43,d*8.2)),V((s*20,0,d*11)); m.tube("Cyan",[a,a.lerp(b,.5),b],[.95,1.15,1.4],seg=12); m.tube("CyanN",[a+V((0,0,d*1.1)),b+V((0,1,d*1.5))],.18,seg=6); m.tour("Violet",[(3,0),(3,1),(2.2,1.6),(1.4,2.2)],T(*b),18); m.tour("Dore",[(3.05,.9),(3.15,1.1),(2.9,1.3)],T(*b),18)
            for t in (.3,.5,.7,.88): p=a.lerp(b,t); m.boule("JauneN",.45,T(p.x,p.y,p.z+d*1.25),8,6)
        for t in (.45,.78): m.tube("Cyan",[tuple(V((0,43,d*8.2)).lerp(V((s*20,0,d*11)),t)) for s in (-1,1)],.6)
        m.tour("Dore",[(2.6,-1.2),(2.8,0),(2.4,1.2),(0,1.5)],T(0,43,d*8.4)@RX(d*pi/2),24)
    m.boite("Violet",26,1,12,T(0,.52,22),.3,3); m.boite("Dalle",24.8,.2,10.8,T(0,1.02,22),.08); m.boite("CyanN",26.2,.24,.24,T(0,.75,28),.08,1)
    m.boite("Violet",12,.34,1.2,T(0,.17,28.7),.1)
    for s in (-1,1):
        for z in (17,22,27): m.tour("Blanc",[(.3,1),(.24,4.3)],T(s*12.4,0,z),10); m.boule("RoseN",.42,T(s*12.4,4.6,z),10,7)
        m.tube("Dore",[(s*12.4,4,17),(s*12.4,3.6,19.5),(s*12.4,4,22),(s*12.4,3.6,24.5),(s*12.4,4,27)],.15)
@modele
def Cabine(m):
    m.tube("Dore",[(0,0,-5.4),(0,0,5.4)],.34,seg=10)
    for z in (-3.7,3.7): m.tube("Blanc",courbe((0,0,z),(4.4,-.6,z*.9),(3.7,-5,z*.72),8),.18,seg=6); m.tube("Blanc",courbe((0,0,z),(-4.4,-.6,z*.9),(-3.7,-5,z*.72),8),.18,seg=6)
    m.tour(["Var","Var","Blanc"],[(3.2,-7),(4,-6.4),(4.55,-5.2),(4.75,-4),(4.8,-3.4)],seg=24); m.tour("Var",[(4.5,-3.5),(4.2,-5),(3.7,-6.1),(0,-6.15)][::-1],E(1,1,1),24)
    m.tour("Dore",[(4.55,-3.6),(4.95,-3.55),(5,-3.3),(4.8,-3.15),(4.5,-3.2)],seg=28); m.tour("VarN",[(4.62,-5.1),(4.76,-4.95),(4.72,-4.75)],seg=28); m.tour("Dore",[(0,-7.8),(.5,-7.5),(.8,-7.1),(3.25,-6.95)],seg=20)
    m.tour(["Var","Blanc"],[(5.3,-.9),(4.6,-.1),(3,.7),(1.2,1.25),(0,1.45)],seg=24); m.tour(["Var","Blanc"],[(0,1.2),(3,.45),(5.2,-1.05),(5.3,-.9)],seg=24); m.tour("Dore",[(5.25,-1.1),(5.45,-.95),(5.25,-.75)],seg=24); m.boule("JauneN",.5,T(0,1.85,0))
    for a,x,z in cercle(12,5.3): m.boule("JauneN",.24,T(x,-1.3,z),8,6)
    for s in (-1,1): m.boite("Creme",1.9,.55,5.4,T(s*2.55,-5.25,0),.22,3); m.boite("Creme",.5,1.7,5.2,T(s*3.6,-4.2,0)@RZ(-s*.12),.2,3)
@modele
def CarrouselBase(m):
    m.tour(["Rose","Rose","Blanc"],[(22,0),(22,.9),(21.4,1.35)],seg=48); m.tour("Dore",[(21.4,1.3),(21.7,1.5),(21.2,1.68),(0,1.62)],seg=64); m.tour("CyanN",[(22,.42),(22.2,.56),(22,.7)],seg=64)
    m.boite("Violet",10,1,16,T(26.2,.52,0),.3,3); m.boite("Dalle",9,.2,14.8,T(26.2,1.02,0),.08)
    for s in (-1,1): m.tour("Dore",[(.4,1),(.3,4.4)],T(25.5,0,s*7.2),10); m.boule("JauneN",.5,T(25.5,4.8,s*7.2),10,7)
@modele
def CarrouselTourne(m):
    m.tour(["Bois","Creme"],[(20.6,1.7),(20.6,2.1),(0,2.1)],seg=48); m.tour("Dore",[(20.6,1.75),(20.9,1.95),(20.6,2.15)],seg=64)
    m.tour(["Violet","Cyan"],[(4.4,2),(4.4,16.8)],seg=16); m.tour("Dore",[(4.4,2),(5.1,2.2),(5.1,2.9),(4.4,3.3)],seg=32); m.tour("Dore",[(4.4,15),(5.2,15.6),(5.6,16.6),(4.4,17)],seg=32)
    for a,x,z in cercle(8,4.55,.5):
        M=T(x,0,z)@RY(a); m.boite("Dore",2.5,6.6,.3,M@T(0,9,0),.14); m.boite("Blanc",2,6,.36,M@T(0,9,.05),.12); m.etoile("JauneN",.8,.3,M@T(0,13.6,.1)); [m.boule("JauneN",.17,M@T(u*1.14,6.2+v*1.1,.2),6,5) for u in (-1,1) for v in range(6)]
    prof=[(21,18),(17,19.8),(12.5,22.2),(8,25.2),(4,28.2),(1.4,29.6)]; m.tour(["Rose","Blanc"],prof,seg=32); m.tour("Creme",[(1.4,29),(4,27.8),(12.5,21.8),(21,17.6)],seg=32)
    m.tour("Dore",[(20.9,17.7),(21.4,18),(21.2,18.4),(20.7,18.3)],seg=64); m.tour("Dore",[(1.7,29.3),(2.1,29.8),(1,30.4),(.6,31.6),(1.2,32.2),(.5,33)],seg=20); m.boule("JauneN",1.1,T(0,33.8,0)); m.tube("Dore",[(0,34.8,0),(0,38,0)],.12,seg=6); m.extr("Rose",[(0,0),(3,-.9),(0,-1.8)][::-1],.12,T(0,38,0))
    n=32
    for i in range(n):
        a=(i+.5)/n*2*pi; l=2*21*tan(pi/n); M=RY(a)@T(0,17.9,21.05)
        m.extr("Cyan" if i%2 else "Jaune",[(-l/2,.1),(l/2,.1)][::-1]+[(-l/2+l*k/8,-1.4-1.1*sin(pi*k/8)) for k in range(9)],.25,M); m.boule("Dore",.22,M@T(0,-2.6,0),7,5)
        m.boule("JauneN" if i%2 else "RoseN",.34,RY(i/n*2*pi)@T(0,18.2,21.5),8,6)
    for i in range(8):
        a=i*pi/4+pi/8; m.tube("JauneN",[(r*sin(a),y+.28,r*cos(a)) for r,y in prof[:-1]],.13,seg=5)
@modele
def Cheval(m):
    m.argile("Var",[([(0,.1,1.5),(0,.05,.2),(0,.25,-1.2)],[1.08,.92,1.02]),([(0,.6,-1.5),(0,1.9,-2.1),(0,3,-2.5)],[.85,.62,.52]),([(0,3.1,-2.5),(0,2.75,-3.3),(0,2.35,-4)],[.6,.46,.36]),
        ([(.55,-.3,-1.5),(.62,-1.3,-2.5),(.62,-2.1,-1.9)],[.45,.3,.25]),([(-.55,-.3,-1.5),(-.62,-1.5,-1.9),(-.62,-2.6,-1.6)],[.45,.3,.25]),([(.6,-.3,1.7),(.66,-1.2,2.3),(.66,-2.2,2.9)],[.55,.33,.26]),([(-.6,-.3,1.7),(-.66,-1.4,1.7),(-.66,-2.5,2.2)],[.55,.33,.26]),
        ([(.32,3.5,-2.35),(.38,3.95,-2.4)],[.2,.1]),([(-.32,3.5,-2.35),(-.38,3.95,-2.4)],[.2,.1])],grain=.11,tris=2000)
    for x,y,z in ((.62,-2.35,-1.85),(-.62,-2.85,-1.55),(.66,-2.4,3.0),(-.66,-2.75,2.3)): m.cyl("Dore",.34,.45,T(x,y,z),10,.28)
    for i in range(8): t=i/7; m.argile("Creme",[((0,3.75-t*2.7,-2.15+t*.95+.25*sin(t*3)),.42-.06*t,(.55,1,1))],grain=.12,tris=60)
    m.tube("Creme",[(0,.7,2.3),(0,1,3),(.1,.4,3.6),(.15,-.7,3.7),(.1,-1.6,3.4)],[.22,.42,.48,.36,.08],seg=8)
    m.tour("Violet",[(1.12,-.75),(1.2,0),(1.12,.75)],T(0,.1,.35)@RX(pi/2),20)
    m.argile("Rose",[((0,1.12,.45),.72,(1.05,.42,1.15)),((0,1.5,1.25),.5,(1.2,.8,.4)),((0,1.4,-.35),.32,(1,.8,.5))],grain=.1,tris=500)
    m.tube("Dore",[(.5,2.55,-3.25),(.55,3.1,-2.7),(.55,3.6,-2.4),(0,3.85,-2.3),(-.55,3.6,-2.4),(-.55,3.1,-2.7),(-.5,2.55,-3.25)],.08,seg=5); m.tube("Dore",[(.42,2.4,-3.7),(.62,1.9,-2),(.4,1.7,-.6)],.06,seg=5); m.tube("Dore",[(-.42,2.4,-3.7),(-.62,1.9,-2),(-.4,1.7,-.6)],.06,seg=5)
    for s in (-1,1): m.boule("Noir",.13,T(s*.45,3.12,-2.95),8,6); m.etoile("JauneN",.38,.16,T(s*1.22,.1,.35)@RY(pi/2))
    m.tube("Dore",[(.24*sin(i*1.4),-3.6+i*.38,-.9+.24*cos(i*1.4)) for i in range(41)],.13,seg=4); m.cyl("Dore",.17,15.8,T(0,4.2,-.9),8)
def comptoir(m,w,k,y=3.4,d=2.4):
    m.boite(k,w,y-.3,d,T(0,(y-.3)/2,0),.2); n=round(w/2.4)
    for i in range(n): m.boite("Blanc" if i%2 else k,w/n-.2,y-1,.3,T(-w/2+(i+.5)*w/n,(y-.3)/2,-d/2-.05),.12)
    m.boite("Creme",w+1.2,.45,d+1.3,T(0,y+.12,0),.2,3); m.boite("JauneN",w+.6,.2,.2,T(0,y-.3,-d/2-.3),.08,1); m.boite("Dore",w+.4,.45,d+.5,T(0,.22,0),.15)
@modele
def StandTir(m):
    w=44; m.boite("Bois",w,.9,20,T(0,.45,8),.2); [m.boite("Creme" if i%2 else "Bois",w-1,.12,1.8,T(0,.92,1.5+i*1.9),.05,1) for i in range(8)]
    for i in range(22): m.boite("Violet" if i%2 else "Nuit",1.96,17.2,.8,T(-w/2+1+i*2,9,18),.14)
    for s in (-1,1):
        for i in range(9): m.boite("Rose" if i%2 else "Blanc",.8,17,2,T(s*w/2,8.8,.6+i*2.05),.14)
        m.tour("Dore",[(1,0),(1,1),(.6,1.5)],T(s*w/2,0,-5),16); m.tour("Blanc",[(.55,1.2),(.5,16.6)],T(s*w/2,0,-5),16); m.tube("RoseN",[(s*w/2+.6*sin(i*.42),1.6+i*.2,-5+.6*cos(i*.42)) for i in range(74)],.12,seg=5); m.boule("JauneN",.8,T(s*w/2,17.3,-5))
    comptoir(m,w,"Cyan"); m.auvent(w+3,20.6,-7.4,18,"Rose",chute=3.6)
    m.enseigne("STAND DE TIR",30,6.4,"CyanN","JauneN",T(0,24.6,-6)); [m.tube("Dore",[(x,18,-4.8),(x,22,-5.6)],.3) for x in (-11,11)]
    for s in (-1,1): m.etoile("RoseN",2.6,.7,T(s*18.4,24.4,-6)); m.tube("Dore",[(s*18.4,18.4,-5),(s*18.4,22.3,-5.9)],.24)
    for i in range(4):
        x=(i-1.5)*11
        for y in (5.6,9.8): m.boite("Bois",9.8,.4,1.6,T(x,y-1.85,16.2),.15); m.boite("JauneN",9.6,.14,.14,T(x,y-1.75,15.35),.05,1)
        if i<3:
            m.extr("Nuit",[(-3,.9),(11,.9),(11,7.6),(4,6.4),(-1,4.2),(-3,3.6)],.5,T(x+5.5,0,0)@Matrix(((0,0,1,0),(0,1,0,0),(1,0,0,0),(0,0,0,1)))) ; m.tube("RoseN",[(x+5.5,3.8,-3),(x+5.5,4.4,-1),(x+5.5,6.6,4),(x+5.5,7.8,11)],.13,seg=5)
    m.boite("Dore",42,.24,.24,T(0,16.9,16.4),.08,1)
@modele
def Cible(m):
    M=RX(-pi/2); m.tour("Disque",[(0,-.3),(1.3,-.3),(1.45,-.15),(1.45,.12),(1.3,.3),(1.16,.3),(1.08,.18),(.8,.18),(.72,.3),(0,.3)],M,28); m.tour("Coeur",[(.55,.28),(.5,.42),(0,.48)],M,20)
@modele
def Pistolet(m):
    m.boite("Blanc",.85,.8,2,T(0,.1,.6),.25,3); m.cyl("Var",.42,2,T(0,.25,-1.1)@RX(pi/2),14,.36); m.tour("VarN",[(.3,0),(.62,.1),(.62,.4),(.3,.5)],T(0,.25,-2.1)@RX(-pi/2),16); m.boule("CyanN",.44,T(0,.72,.5)@E(.8,.8,1.3))
    for z in (-1.5,-1,-.5): m.anneau("VarN",.44,.08,T(0,.25,z),16,5)
    m.boite("Var",.6,1.5,.75,T(0,-.75,1.15)@RX(-.3),.22,3); m.anneau("Dore",.36,.08,T(0,-.42,.3)@RY(pi/2),14,5)
@modele
def Peluche(m):
    m.argile("Var",[((0,-.1,0),1.02,(1,1.05,.9)),((0,1.45,-.05),.86,(1.06,.95,.95)),((.66,2.1,0),.32),((-.66,2.1,0),.32),([(.8,.4,-.2),(1.2,-.15,-.7)],[.34,.32]),([(-.8,.4,-.2),(-1.2,-.15,-.7)],[.34,.32]),([(.5,-.8,-.4),(.66,-.95,-1.1)],[.42,.42]),([(-.5,-.8,-.4),(-.66,-.95,-1.1)],[.42,.42])],grain=.09,tris=1700)
    m.boule("Creme",.62,T(0,-.1,-.5)@E(1,1.1,.75)); m.boule("Creme",.36,T(0,1.25,-.74)@E(1.1,.8,.75)); m.boule("Noir",.13,T(0,1.4,-1.02),8,6)
    for s in (-1,1): m.boule("Noir",.12,T(s*.32,1.66,-.8),8,6); m.boule("Creme",.19,T(s*.67,2.12,-.24),8,6); m.boule("Creme",.26,T(s*.68,-.95,-1.46)@E(1,1,.4),10,6)
    m.argile("Rose",[((.36,.75,-.72),.26,(1.2,.8,.5)),((-.36,.75,-.72),.26,(1.2,.8,.5)),((0,.75,-.78),.14)],grain=.07,tris=200)
@modele
def StandLots(m):
    w=24
    for i in range(12): m.boite("Violet" if i%2 else "Nuit",1.96,15.6,.8,T(-w/2+1+i*2,8,11),.14)
    for s in (-1,1):
        for i in range(6): m.boite("Cyan" if i%2 else "Blanc",.8,15.4,2,T(s*w/2,7.9,.4+i*2.05),.14)
        m.tour("Dore",[(.9,0),(.9,1),(.55,1.4)],T(s*w/2,0,-3),16); m.tour("Blanc",[(.5,1.2),(.45,14.4)],T(s*w/2,0,-3),16); m.boule("RoseN",.7,T(s*w/2,15,-3))
    m.boite("Bois",w,.6,12,T(0,.3,5.5),.15); comptoir(m,w,"Rose",3.4,3); m.auvent(w+3,18.4,-5,11,"Cyan",chute=3.2)
    m.enseigne("LOTS À GAGNER",22,5.2,"JauneN","RoseN",T(0,21.4,-4)); [m.tube("Dore",[(x,15.8,-3),(x,19,-3.6)],.26) for x in (-8,8)]
    for i in range(4):
        x=-8+i*5.3; m.tour("Violet",[(1.7,.5),(1.7,1),(1.1,1.4),(.8,3.8),(1.5,4.5)],T(x,0,3.4),20); m.tour("Creme",[(1.5,4.4),(1.85,4.6),(1.85,4.9),(1.6,5),(0,5)],T(x,0,3.4),24); m.tour("CyanN",[(1.86,4.65),(1.98,4.75),(1.86,4.86)],T(x,0,3.4),24)
@modele
def Oreilles(m):
    m.tube("Sombre",[(.8*cos(a*pi/12),-.35+.55*sin(a*pi/12),0) for a in range(13)],.08,seg=8)
    for s in (-1,1):
        M=T(s*.48,.36,0)@RZ(-s*.32); p=[(-.32,-.15),(.32,-.15),(.24,.2),(.05,.56),(-.05,.56),(-.24,.2)]; m.extr("Sombre",p,.16,M); m.extr("RoseN",[(x*.6,y*.6+.03) for x,y in p],.22,M); m.tube("RoseN",[(x,y,0) for x,y in p],.035,M,5,True)
@modele
def Couronne(m):
    m.tour("Dore",[(.6,-.12),(.66,-.1),(.67,.08),(.62,.1),(.56,.08),(.56,-.1),(.6,-.12)],seg=32)
    for i in range(8):
        a=i*pi/4; M=RY(a)@T(0,0,-.62); m.extr("Dore",[(-.24,.05),(.24,.05),(0,.55 if i%2==0 else .38)],.07,M); m.boule("RoseN",.085,M@T(0,.6 if i%2==0 else .43,0),8,6); m.boule("CyanN",.055,M@T(0,0,-.06),7,5)
@modele
def Halo(m): m.anneau("CyanN",.75,.09,RX(pi/2),40,8); m.anneau("Blanc",.58,.025,RX(pi/2),32,5); [m.etoile("JauneN",.13,.05,T(x,0,z)@RY(a)) for a,x,z in cercle(6,.75)]
@modele
def Ailes(m):
    m.boite("Sombre",.5,1.1,.22,I,.1)
    for s in (-1,1):
        for k in range(5):
            l=2.5-k*.32; a=.35+k*.33; dx,dy=sin(a),cos(a); b=V((s*(.22+k*.05),.35-k*.2,.1+k*.02)); q=V((dy*s,-dx,0))
            pts=[b+V((s*dx*l*t,dy*l*t-.35*t*t,.1*t))  for t in [i/6 for i in range(7)]]; m.tube("CyanN" if k%2==0 else "VioletN",pts,[.07,.15,.19,.2,.17,.11,.03],seg=6)
@modele
def EcranDebat(m):
    for s in (-1,1): m.tour("Violet",[(2.4,0),(2.4,.7),(1.2,1.3),(.9,8)],T(s*17,0,.4),18); m.tour("Dore",[(2.45,.6),(2.55,.8),(2.2,1)],T(s*17,0,.4),18); m.boule("JauneN",1.3,T(s*20.4,25.4,0)); m.tour("Rose",[(1,6.6),(1,25)],T(s*20.4,0,.2),16); m.tour("Dore",[(1,6.4),(1.4,6),(0,5.2)][::-1],T(s*20.4,0,.2),16)
    m.boite("Nuit",41,18,1,T(0,16,.9),.4); m.tube("RoseN",[(-20,7.2,-.6),(20,7.2,-.6)],.3); m.tube("Rose",[(-20,7,0),(20,7,0)],.8)
    m.tube("Rose",[(20*cos(a*pi/24),24.7+3.4*sin(a*pi/24),0) for a in range(25)],.8); m.tube("CyanN",[(20*cos(a*pi/24),25.4+3.8*sin(a*pi/24),-.6) for a in range(25)],.24,seg=6)
    for i in range(1,16): a=i*pi/16; m.boule("JauneN",.42,T(20*cos(a),24.7+3.4*sin(a),-.85),8,6)
    m.extr("Violet",[(-19,24.4)]+[(20*cos(a*pi/24),24.7+3.4*sin(a*pi/24)) for a in range(23,0,-1)]+[(19,24.4)],.7,T(0,0,.2))
    for s,k in ((1,"RoseN"),(-1,"CyanN")):
        p=[(.0,1.1)]+[((2.1+.0)*cos(t),1.5*sin(t)) for t in [i*2*pi/20 for i in range(20)]]; m.extr(k,p[1:],.5,T(s*2.4,26.3,-1)); m.extr(k,[(s*.3,-1.2),(s*1.3,-1),(s*1.4,-2.2)][::-1 if s>0 else 1],.5,T(s*2.4,26.3,-1)); [m.boule("Sombre",.24,T(s*2.4+j*.8,26.3,-1.3),8,6) for j in (-1,0,1)]
@modele
def Buvette(m):
    w=14; comptoir(m,w,"Var",3.6,2.4)
    for i in range(7): m.boite("Var" if i%2 else "Blanc",1.96,10.6,.6,T(-6+i*2,5.4,8),.12)
    for s in (-1,1):
        m.boite("Var",.7,5,7.4,T(s*7,2.5,4.2),.2); m.tour("Dore",[(.5,0),(.5,.6),(.32,1)],T(s*7,0,-1.4),12); m.tour("Blanc",[(.3,.8),(.26,10.6)],T(s*7,0,-1.4),12); m.tour("Blanc",[(.3,5),(.26,11)],T(s*7,0,7.6),12); m.boule("VarN",.5,T(s*7,11.2,-1.4),10,7)
    m.boite("Bois",w,.4,8,T(0,.2,4),.1); m.boite("Bois",11,.3,1.6,T(0,6.4,7),.12); m.auvent(w+2.4,13,-3.4,8.6,"Var",chute=2.2); [m.tube("Dore",[(x,11.4,-1.6),(x,13.4,-2.8)],.18) for x in (-4.5,4.5)]
    for i in range(6): m.tour("VarN" if i%2 else "JauneN",[(.4,6.55),(.42,7.7),(.18,8.1),(.18,8.5)],T(-4.4+i*1.75,0,7),10)
for i,(t,k) in enumerate((("BARBE À PAPA","RoseN"),("POP-CORN","JauneN"),("CRÊPES","CyanN"),("GAUFRES","VioletN"))):
    F[f"Enseigne{i+1}"]=lambda m,t=t,k=k:m.enseigne(t,14,3.2,k,"JauneN" if k!="JauneN" else "RoseN",I)
@modele
def Barbapapa(m): m.tour("Creme",[(.08,-.1),(.3,1.5)],seg=10); m.argile("Var",[((0,2.1,0),.72),((.42,2.45,.1),.52),((-.42,2.4,-.1),.55),((.05,2.85,.1),.55),((.2,2,-.42),.5),((-.2,2.1,.42),.5)],grain=.1,tris=700)
@modele
def Popcorn(m):
    m.tour(["Rose","Blanc"],[(.6,0),(.85,1.7)],seg=16); m.tour("Creme",[(.85,1.55),(0,1.7)],seg=12)
    for i in range(26): a,r=random.random()*6.3,random.random()**.5*.75; m.boule("Creme" if i%3 else "Jaune",.2+random.random()*.09,T(r*cos(a),1.75+(.75-r)*.8+random.random()*.12,r*sin(a)),6,5)
@modele
def Crepe(m): m.cyl("Blanc",1.05,.14,T(0,.07,0),20); [m.extr("Creme" if i%2 else "Dore",[(0,0)]+[(1.7*sin(t),1.7*cos(t)) for t in [-.45+j*.15 for j in range(7)]],.09,T(-.1+i*.05,.2+i*.09,.75)@RX(-pi/2)@RZ((i-1)*.3)) for i in range(3)]; m.tube("Bois",[(-.5+.25*i,.5,(-.2 if i%2 else -.7)) for i in range(5)],.06,seg=5); m.boule("Rose",.2,T(.1,.6,.1),8,6)
@modele
def Gaufre(m):
    m.cyl("Blanc",1.1,.14,T(0,.07,0),20); M=T(0,.35,0); m.boite("Bois",1.6,.22,1.3,M,.08)
    for i in range(5): m.boite("Dore",.13,.34,1.36,M@T(-.72+i*.36,.04,0),.05,1)
    for i in range(4): m.boite("Dore",1.66,.34,.13,M@T(0,.04,-.57+i*.38),.05,1)
    m.tour("Blanc",[(.5,.5),(.58,.7),(.35,.95),(.12,1.2),(0,1.4)],seg=12); m.boule("Rose",.17,T(0,1.42,0),8,6)
def immeuble(m,h,w,d,style):
    m.boite("Sombre",w,h,d,T(0,h/2,0),.6)
    m.boite("Nuit",w+1,1,d+1,T(0,h-.2,0),.3); m.boite("Nuit",w*.5,h*.16,d*.6,T(0,h+h*.07,0),.4)
    n=int(h/5.2)
    for j in range(1,n):
        for i in range(4):
            u=random.random()
            if u<.62: m.boite("JauneN" if u<.3 else "RoseN" if u<.4 else "CyanN",2.6,2.6,.4,T(-w/2+w*(i+.5)/4,j*5,d/2),0)
            else: m.boite("Nuit",2.6,2.6,.4,T(-w/2+w*(i+.5)/4,j*5,d/2),0)
    if style==0: m.tour("Metal",[(3,h+2),(3,h+6),(0,h+8)],T(-w*.28,0,0),14); m.tube("VarN",[(-w/2-.3,2,d/2+.2),(-w/2-.3,h,d/2+.2)],.3,seg=5)
    if style==1: m.tube("Metal",[(0,h,0),(0,h+16,0)],[.6,.15],seg=6); m.boule("RoseN",.9,T(0,h+16,0),10,7); [m.boite("VarN",w+1.4,.4,.4,T(0,h*k,d/2+.5),.1,1) for k in (.35,.7)]
    if style==2: m.tour("Nuit",[(w*.3,h),(w*.27,h+7),(w*.1,h+12),(0,h+20)],seg=8); m.tour("VarN",[(w*.3,h+.8),(w*.32,h+1.4),(w*.3,h+2)],seg=8); m.boule("VarN",1,T(0,h+20,0),10,7)
F["ImmeubleA"]=lambda m:immeuble(m,38,24,16,0); F["ImmeubleB"]=lambda m:immeuble(m,56,22,16,1); F["ImmeubleC"]=lambda m:immeuble(m,74,20,15,2)

# ---------------------------------------------------------------- construction
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system='NONE'
POLICE=bpy.data.fonts.load(f"{ICI}/Fredoka-Bold.ttf")
MATS={}; FILM="film" in sys.argv
def lineaire(hexa): return [((int(hexa[i:i+2],16)/255+.055)/1.055)**2.4 if int(hexa[i:i+2],16)>10 else 0 for i in (0,2,4)]+[1]
def materiau(hexa,neon):
    if (hexa,neon) in MATS: return MATS[hexa,neon]
    c=lineaire(hexa)
    x=bpy.data.materials.new(f"{hexa}{'_neon' if neon else ''}"); x.use_nodes=True; p=x.node_tree.nodes["Principled BSDF"]; x.diffuse_color=c
    p.inputs["Base Color"].default_value=c; p.inputs["Roughness"].default_value=.45
    if neon: p.inputs["Emission Color"].default_value=c; p.inputs["Emission Strength"].default_value=2.2
    MATS[hexa,neon]=x; return x
def style(k,var="FF7DBB"):
    n=k.endswith("N"); b=k[:-1] if n else k; return materiau(var if b=="Var" else COUL[b],n)
def mailler(nom,m):
    for k,b in m.b.items():
        bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4); bmesh.ops.recalc_face_normals(b,faces=b.faces) ; bmesh.ops.triangulate(b,faces=b.faces)
        me=bpy.data.meshes.new(f"{nom}__{k}"); b.to_mesh(me); b.free(); me.transform(CC); me.polygons.foreach_set("use_smooth",[True]*len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(38))
        me.materials.append(style(k)); yield k,me
GAB={}; infos={}; trop=[]
for nom in POSES["ordre"]:
    m=Modele(); F[nom](m); o=V(POSES["origines"][nom]); col=bpy.data.collections.new(nom); bpy.context.scene.collection.children.link(col); GAB[nom]=[]
    for k,me in mailler(nom,m):
        ob=bpy.data.objects.new(me.name,me); ob.location=CC@o; col.objects.link(ob); GAB[nom].append((k,me)); n=len(me.polygons); infos[me.name]=n
        if n>19500: trop.append((me.name,n))
assert not trop,trop
for k,p in (("A",(0,0,0)),("B",(100,0,0)),("C",(0,0,100))):
    b=bmesh.new(); bmesh.ops.create_cube(b,size=2); me=bpy.data.meshes.new(f"Repere__{k}"); b.to_mesh(me); b.free(); me.materials.append(materiau("FF0000",False))
    ob=bpy.data.objects.new(me.name,me); ob.location=CC@V(p); bpy.context.scene.collection.objects.link(ob)
if not FILM: bpy.ops.export_scene.fbx(filepath=f"{ICI}/FeteForaine_modeles.fbx",object_types={'MESH'},axis_forward='-Z',axis_up='Y',use_space_transform=True,bake_space_transform=True,mesh_smooth_type='OFF',add_leaf_bones=False,bake_anim=False)
if not FILM: bpy.ops.wm.save_as_mainfile(filepath=f"{ICI}/FeteForaine.blend",compress=True)
nb={}
for p in POSES["poses"]: nb[p[0]]=nb.get(p[0],0)+(p[1]!="")
par={n:sum(v for k,v in infos.items() if k.split("__")[0]==n) for n in F}
print("meshes",len(infos),"triangles uniques",sum(infos.values()),"triangles dans la carte",sum(par[n]*nb.get(n,0) for n in par)); print(sorted(((par[n]*nb.get(n,0),n,par[n]) for n in par),reverse=True)[:12])
# Boîtes de chaque pièce dans le repère Roblox, pour tester l'installateur.
boites={}
for ob in bpy.data.objects:
    if ob.type=='MESH' and "__" in ob.name:
        c=[CC.inverted()@(ob.matrix_world@v.co) for v in ob.data.vertices]; lo=[min(v[i] for v in c) for i in range(3)]; hi=[max(v[i] for v in c) for i in range(3)]; boites[ob.name]=[lo,hi]
if not FILM: json.dump(boites,open(f"{SORTIE}/boites.json","w"))

if FILM or "apercus" in sys.argv:
    bpy.context.scene.render.use_stamp_filename=False  # sinon le chemin du dossier est écrit dans chaque image
    S=bpy.context.scene
    for c in list(S.collection.children): c.hide_render=True
    for o in list(S.collection.objects): o.hide_render=True
    carte=bpy.data.collections.new("Carte"); S.collection.children.link(carte); cache={}
    def pose(nom,M,var):
        for k,me in GAB[nom]:
            cle=(nom,k,var if k.startswith("Var") else ""); 
            if cle not in cache: q=me.copy() if cle[2] else me; cache[cle]=q; q.materials[0]=style(k,var) if cle[2] else q.materials[0]
            o=bpy.data.objects.new(me.name,cache[cle]); o.matrix_world=CC@M@CC.inverted(); carte.objects.link(o)
    def cadre(c): return Matrix(((c[3],c[4],c[5],c[0]),(c[6],c[7],c[8],c[1]),(c[9],c[10],c[11],c[2]),(0,0,0,1)))
    for nom,ch,c,var,ech in POSES["poses"]:
        if ch: pose(nom,cadre(c)@E(ech),var.replace("#","").upper() or "FFFFFF")
    def plan(nom,w,d,M,mat,h=.1):
        b=bmesh.new(); bmesh.ops.create_cube(b,size=1); me=bpy.data.meshes.new(nom); b.to_mesh(me); b.free(); me.transform(CC@M@E(w,h,d)); me.materials.append(mat); carte.objects.link(bpy.data.objects.new(nom,me))
    plan("Sol",900,900,T(0,-.06,0),materiau("2C2760",False))
    W=bpy.data.worlds.new("Nuit"); S.world=W; W.use_nodes=True; nt=W.node_tree; bg=nt.nodes["Background"]; tc=nt.nodes.new("ShaderNodeTexCoord"); se=nt.nodes.new("ShaderNodeSeparateXYZ"); r=nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"],se.inputs[0]); nt.links.new(se.outputs[2],r.inputs[0]); nt.links.new(r.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.85
    r.color_ramp.elements[0].color=(.33,.06,.36,1); r.color_ramp.elements[1].color=(.01,.01,.06,1); r.color_ramp.elements[1].position=.55
    def lampe(x,y,z,c,w,t=6): l=bpy.data.lights.new("l",'AREA'); l.energy=w; l.color=c; l.size=t; o=bpy.data.objects.new("l",l); o.location=CC@V((x,y,z)); S.collection.objects.link(o)
    su=bpy.data.lights.new("lune",'SUN'); su.energy=1.1; su.color=(.7,.75,1); su.angle=.1; so=bpy.data.objects.new("lune",su); so.rotation_euler=(.7,.25,.5); S.collection.objects.link(so)
    for a,x,z in cercle(8,40,.5): lampe(x,16,z,(1,.7,.9),2500)
    for q in ((74,16,-20,(1,.8,.95),16000,16),(84,16,-20,(1,.85,.95),12000,12),(66,14,34,(1,.9,1),6000,10),(-84,15,-6,(1,.75,.5),14000,14),(-66,16,-22,(1,.7,.6),9000,10),(0,30,-66,(1,.5,.8),22000,20),(-38,10,-60,(1,.7,.9),2500,6),(40,10,-62,(1,.9,.5),2500,6),(-50,22,22,(.8,.8,1),9000,12)): lampe(*q)
    S.render.engine='CYCLES' if bpy.ops.preferences.addon_enable(module="cycles") else ''; S.cycles.samples=40; S.cycles.use_denoising=True; S.cycles.max_bounces=4; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Punchy'; S.view_settings.exposure=.55
    ca=bpy.data.cameras.new("c"); co=bpy.data.objects.new("c",ca); S.collection.objects.link(co); S.camera=co; ca.clip_end=2000; S.render.image_settings.file_format='JPEG'; S.render.image_settings.quality=90
    vues=dict(place=((3,15,37),(-1,17,-40),21),stand=((31,11,-22),(90,14.5,-20),22),carrousel=((-42,11,8),(-84,13,-24),24),lots=((36,9,19),(66,12.5,35),24),debat=((-37,9,20),(-66,14.5,36),20),roue=((26,14,-34),(0,34,-86),22),cheval=((-60,7.5,-10),(-70,6,-17),30),entree=((3,6,30),(0,18,62),20))
    choix=[a for a in sys.argv[2:] if a in vues] or vues; S.render.resolution_x,S.render.resolution_y=(1600,900) if "hd" in sys.argv else (800,450)
    def photo(p,q,f,fichier): ca.lens=f; co.location=CC@V(p); co.rotation_euler=(CC@V(q)-CC@V(p)).to_track_quat('-Z','Y').to_euler(); S.render.filepath=fichier; bpy.ops.render.render(write_still=True)
    if not FILM: [photo(*vues[v],f"{ICI}/../apercus/{v}.jpg") for v in choix]

if FILM:  # film <vue> [image image ...] : le mouvement vient des vrais scripts, enregistré par jeu/filmer.luau
    film=json.load(open(f"{SORTIE}/film.json")); INV=CC.inverted(); par_nom={}
    for o in carte.objects: par_nom.setdefault(o.data.name.split(".")[0],[]).append(o)
    def milieu(o):
        v=[INV@x.co for x in o.data.vertices]; return INV@o.matrix_world@CC@V([(min(c[i] for c in v)+max(c[i] for c in v))/2 for i in range(3)])
    def propre(o): o.material_slots[0].link='OBJECT'; o.material_slots[0].material=materiau("FFFFFF",True).copy(); return o.material_slots[0].material
    pistes=[]
    for p in film["pieces"]:
        o=min(par_nom[p["nom"]],key=lambda o:(milieu(o)-V(p["repos"])).length); assert (milieu(o)-V(p["repos"])).length<.05,p["nom"]
        pistes.append((o,o.matrix_world.copy(),p["cadres"],p.get("couleurs"),propre(o) if p.get("couleurs") else None))
    gens=[]
    for j in film["joueurs"]:  # silhouettes assises, aux proportions d'un avatar
        m=Modele(); m.boite("Var",2,2,1.1,T(),.32,3); m.boite("Creme",1.25,1.25,1.25,T(0,1.62,0),.42,4); m.boite("Sombre",1.36,.5,1.36,T(0,2.12,.04),.22,3)
        for s in (-1,1): m.boite("Creme",.85,1.9,.85,T(s*1.42,.1,-.35)@RX(.55),.28,3); m.boite("Sombre",.95,.95,2.1,T(s*.5,-1.2,-.75),.25,3); m.boule("Noir",.1,T(s*.27,1.7,-.62),8,6)
        m.tube("Noir",[(-.24,1.4,-.63),(-.1,1.31,-.65),(.1,1.31,-.65),(.24,1.4,-.63)],.045,seg=5)
        for k,me in mailler("Joueur",m): me.materials[0]=style(k,j["couleur"]); o=bpy.data.objects.new("j",me); carte.objects.link(o); gens.append((o,j["cadres"]))
    grains=[]
    for g in film["gerbes"]:
        m=Modele(); m.boule("Var",.5,I,8,6); me=next(mailler("Grain",m))[1]; me.materials[0]=materiau(g["couleur"],True)
        for _ in range(g["nombre"]):
            o=bpy.data.objects.new("g",me); carte.objects.link(o); d=V([random.gauss(0,1) for _ in range(3)]).normalized()
            grains.append((o,g,d*random.uniform(*g["vitesse"]),random.uniform(*g["duree"])))
    S.cycles.samples=8; S.cycles.max_bounces=3; S.render.use_persistent_data=True; S.render.resolution_x,S.render.resolution_y=960,540
    vue=sys.argv[2]; images=[int(a) for a in sys.argv[3:]] or range(film["images"])
    for i in images:
        for o,M0,c,teintes,x in pistes:
            o.matrix_world=CC@cadre(c[i])@INV@M0
            if x: p=x.node_tree.nodes["Principled BSDF"]; p.inputs["Base Color"].default_value=p.inputs["Emission Color"].default_value=lineaire(teintes[i])
        for o,c in gens: o.matrix_world=CC@cadre(c[i])@INV
        for o,g,v,vie in grains:
            a=i/film["par_seconde"]-g["quand"]; o.hide_render=not 0<=a<vie
            if not o.hide_render:
                k=g["trainee"]; p=V(g["position"])+v*(1-2**(-k*a))/(k*math.log(2))+V(g["chute"])*a*a/4  # le frein ralentit aussi la chute
                o.matrix_world=CC@T(*p)@E(.4*g["taille"]*(1-a/vie))
        s=V(film["suivi"][i]); photo(*{"roue":((26,24,8),(0,50,-86),19),"vague":((27,60,-38),(17,63,-86),24),"cabine":(s+V((12.6,-3,3.4)),s+V((0,-2.4,-.7)),28)}[vue],f"{SORTIE}/film_{vue}/{i:03d}.jpg")
