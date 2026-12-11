"""Original smooth 3D cutlery and ceramic objects inspired by the approved art.
Produces small, material-rich GLB meshes with smooth normals; no network needed.
"""
import json, math, struct, hashlib
from pathlib import Path
from typing import Sequence
TAU=2*math.pi
ROOT=Path(__file__).resolve().parents[1]

def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,s):return tuple(x*s for x in a)
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):
    n=math.sqrt(sum(x*x for x in a))
    return tuple(x/n for x in a) if n>1e-10 else (0,1,0)
def rgb(h):
    v=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in v]
class Model:
    def __init__(self):self.parts=[]
    def add(self,verts,faces,color,metal=0,rough=.45):
        normals=[(0.,0.,0.) for _ in verts]; good=[]
        for a,b,c in faces:
            n=cross(sub(verts[b],verts[a]),sub(verts[c],verts[a]))
            if sum(x*x for x in n)<1e-16:continue
            good.extend((a,b,c))
            for i in (a,b,c):normals[i]=add(normals[i],n)
        if not good:raise ValueError('empty mesh')
        self.parts.append((verts,[unit(x) for x in normals],good,rgb(color),metal,rough))
    def lathe(self,profile,color,center=(0,0,0),scale=(1,1),axis='y',metal=0,rough=.45,n=48,cap=True):
        # Ring profile uses (height, radius). y-axis or rotated around x for z-axis.
        verts=[];faces=[]
        for h,r in profile:
            for j in range(n):
                ang=TAU*j/n; x=scale[0]*r*math.cos(ang); z=scale[1]*r*math.sin(ang)
                q=(x,h,z) if axis=='y' else (x,-z,h)
                verts.append(add(q,center))
        for k in range(len(profile)-1):
            for j in range(n):
                a=k*n+j;b=k*n+(j+1)%n;c=b+n;d=a+n
                faces.extend(((a,d,c),(a,c,b)))
        if cap:
            for j in range(1,n-1):
                faces.append((0,j,j+1));o=(len(profile)-1)*n;faces.append((o,o+j+1,o+j))
        self.add(verts,faces,color,metal,rough)
    def tube(self,points,radius,color,metal=0,rough=.35,n=14):
        verts=[];faces=[]
        for i,p in enumerate(points):
            t=unit(sub(points[min(i+1,len(points)-1)],points[max(i-1,0)]))
            ref=(0,0,1) if abs(t[2])<.9 else (0,1,0)
            u=unit(cross(t,ref));v=unit(cross(t,u))
            for j in range(n):
                a=TAU*j/n;verts.append(add(p,add(mul(u,radius*math.cos(a)),mul(v,radius*math.sin(a)))))
        for k in range(len(points)-1):
            for j in range(n):
                a=k*n+j;b=k*n+(j+1)%n;c=b+n;d=a+n
                faces.extend(((a,b,c),(a,c,d)))
        for j in range(1,n-1):
            faces.extend(((0,j+1,j),((len(points)-1)*n,(len(points)-1)*n+j,(len(points)-1)*n+j+1)))
        self.add(verts,faces,color,metal,rough)
    def rounded(self,center,w,h,d,color,rough=.4,metal=0,n=40):
        # Beveled superellipse, useful for broad smooth handles and lids.
        verts=[];faces=[]
        for y,k in [(0,.86),(.12,.97),(.26,1),(.74,1),(.88,.97),(1,.86)]:
            for j in range(n):
                a=TAU*j/n;c=math.cos(a);s=math.sin(a)
                x=math.copysign(abs(c)**.36,c)*w*.5*k;z=math.copysign(abs(s)**.36,s)*d*.5*k
                verts.append(add(center,(x,y*h,z)))
        for k in range(5):
            for j in range(n):
                a=k*n+j;b=k*n+(j+1)%n;c=b+n;dd=a+n;faces.extend(((a,dd,c),(a,c,b)))
        for j in range(1,n-1):faces.extend(((0,j,j+1),(5*n,5*n+j+1,5*n+j)))
        self.add(verts,faces,color,metal,rough)
    def write(self,path):
        data=bytearray();views=[];acc=[];mats=[];prims=[]
        def append(raw,target):
            data.extend(b'\0'*((-len(data))%4));o=len(data);data.extend(raw)
            views.append({'buffer':0,'byteOffset':o,'byteLength':len(raw),'target':target});return len(views)-1
        def vec(values,limits=False):
            raw=struct.pack('<'+'f'*(len(values)*3),*(v for q in values for v in q));v=append(raw,34962)
            a={'bufferView':v,'componentType':5126,'count':len(values),'type':'VEC3'}
            if limits:a.update(min=[min(q[i] for q in values) for i in range(3)],max=[max(q[i] for q in values) for i in range(3)])
            acc.append(a);return len(acc)-1
        for pos,norm,idx,col,metal,rough in self.parts:
            v=append(struct.pack('<'+'I'*len(idx),*idx),34963);acc.append({'bufferView':v,'componentType':5125,'count':len(idx),'type':'SCALAR'});ind=len(acc)-1
            mats.append({'doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[*col,1.0],'metallicFactor':metal,'roughnessFactor':rough}})
            prims.append({'attributes':{'POSITION':vec(pos,True),'NORMAL':vec(norm)},'indices':ind,'material':len(mats)-1,'mode':4})
        doc={'asset':{'version':'2.0','generator':'Tidyvanta smooth original geometry'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0}],'meshes':[{'primitives':prims}],'materials':mats,'buffers':[{'byteLength':len(data)}],'bufferViews':views,'accessors':acc}
        js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data.extend(b'\0'*((-len(data))%4))
        path.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
STEEL='9faeb3'; GOLD='cda15b'; CREAM='f2dfb6'; SAGE='91a77d'
def handle(m):
    m.lathe([(0,.25),(.035,.85),(.10,1),(.35,1),(.43,.91),(.48,.55),(.49,.10)],CREAM,center=(0,.085,.055),scale=(.074,.05),axis='z',rough=.3,n=40)
    m.lathe([(-.03,.65),(0,1),(.07,1),(.085,.72)],GOLD,center=(0,.085,.04),scale=(.078,.053),axis='z',metal=.45,rough=.25,n=36)
    m.lathe([(-.12,.35),(-.09,.75),(.04,.77),(.10,.55)],STEEL,center=(0,.085,0),scale=(.043,.028),axis='z',metal=.3,rough=.23)
def spoon():
    m=Model();handle(m)
    # Concave spoon bowl has two visible surfaces and a rolled rim.
    m.lathe([(.045,.002),(.043,.40),(.059,.72),(.093,.94),(.129,1),(.135,.985),(.120,.88),(.090,.62),(.070,.3),(.067,.002)],STEEL,center=(0,0,-.30),scale=(.147,.23),metal=.42,rough=.23,n=64)
    return m
def fork():
    m=Model();handle(m);m.rounded((0,.062,-.17),.23,.047,.18,STEEL,rough=.22,metal=.35)
    for x in [-.087,-.029,.029,.087]:
        m.tube([(x,.087,-.21),(x,.087,-.29),(x,.100,-.38),(x*.96,.113,-.465)],.018,STEEL,metal=.4,rough=.23,n=14)
    return m
def knife():
    m=Model();handle(m)
    m.lathe([(-.48,.04),(-.455,.57),(-.40,.98),(-.17,1),(-.10,.85),(-.045,.5)],STEEL,center=(.026,.086,0),scale=(.10,.022),axis='z',metal=.43,rough=.21,n=40)
    return m
def whisk():
    m=Model();handle(m)
    for k in range(6):
        a=math.pi*k/6;points=[]
        for j in range(41):
            t=TAU*j/40; r=.145*math.sin(t)
            points.append((r*math.cos(a),.19+r*math.sin(a),-.29+.24*math.cos(t)))
        m.tube(points,.0105,STEEL,metal=.42,rough=.22,n=10)
    return m
def bowl():
    m=Model()
    m.lathe([(0,.19),(.035,.20),(.05,.26),(.115,.36),(.25,.45),(.35,.47),(.37,.465)],SAGE,rough=.28,n=72)
    m.lathe([(.37,.465),(.376,.445),(.35,.423),(.24,.39),(.12,.29),(.072,.17),(.07,.001)],CREAM,rough=.25,n=72,cap=False)
    m.lathe([(.355,.461),(.37,.473),(.382,.463),(.376,.443)],CREAM,rough=.23,n=72,cap=False)
    return m
def cup():
    m=Model()
    m.lathe([(0,.235),(.025,.245),(.055,.277),(.13,.296),(.49,.307),(.55,.30),(.575,.288)],'89a17b',rough=.26,n=64)
    m.lathe([(.575,.288),(.579,.266),(.55,.253),(.13,.24),(.075,.19),(.074,.001)],CREAM,rough=.25,n=64,cap=False)
    m.lathe([(.552,.297),(.57,.304),(.583,.287),(.579,.264)],CREAM,rough=.23,n=64,cap=False)
    points=[(.292+.205*math.sin(math.pi*j/24),.46-.315*j/24,0) for j in range(25)]
    m.tube(points,.043,'89a17b',rough=.26,n=20)
    return m
def jar():
    m=Model()
    m.lathe([(0,.23),(.025,.275),(.09,.29),(.40,.29),(.49,.26),(.54,.22),(.57,.22)],'cf9b4e',rough=.19,n=64)
    # Cream paper label, fine gold bands, ribbed lid.
    m.lathe([(.16,.292),(.17,.295),(.34,.295),(.35,.292)],'f4e1b7',rough=.52,n=64,cap=False)
    for y in [.18,.32]:m.lathe([(y,.296),(y+.009,.296)],'b78b4e',rough=.4,n=64,cap=False)
    m.lathe([(.54,.231),(.555,.262),(.618,.263),(.635,.248),(.64,.22)],'cfab70',metal=.28,rough=.28,n=64)
    for j in range(24):
        a=TAU*j/24;x=.264*math.cos(a);z=.264*math.sin(a)
        m.tube([(x,.565,z),(x,.613,z)],.008,'b18a52',metal=.22,rough=.3,n=6)
    return m
MODELS=(spoon,fork,knife,whisk,bowl,cup,jar)
def generate(root):
    root=Path(root);out=root/'assets'/'original'/'premium';out.mkdir(parents=True,exist_ok=True)
    overrides={}
    for fun in MODELS:
        path=out/(fun.__name__+'.glb');fun().write(path)
        overrides[fun.__name__]={'path':'res://'+path.relative_to(root).as_posix(),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'creator':'Tidyvanta original smooth 3D geometry','license':'Project-owned original geometry'}
    manifest=root/'data'/'model_manifest.json';provenance=root/'data'/'model_provenance.json'
    if manifest.exists():
        current=json.loads(manifest.read_text());current.update({k:v['path'] for k,v in overrides.items()});manifest.write_text(json.dumps(current,indent=2)+'\n')
    if provenance.exists():
        doc=json.loads(provenance.read_text());doc['premium_visual_overrides']=overrides;provenance.write_text(json.dumps(doc,indent=2)+'\n')
    print('Generated premium original 3D meshes:',len(overrides));return overrides
if __name__=='__main__':
    generate(ROOT)
    from import_curated_models import apply
    apply(ROOT)
