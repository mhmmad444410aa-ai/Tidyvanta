"""Create original stylized 3D GLB assets without third-party dependencies."""
import math, struct, json, hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'original'
TAU=math.tau
class Model:
    def __init__(self): self.parts=[]
    def add(self,verts,faces,color):
        # Flat normals keep the stylized low-poly folds and seams readable.
        pos=[]; normals=[]
        for a,b,c in faces:
            p,q,r=verts[a],verts[b],verts[c]
            u=[q[i]-p[i] for i in range(3)]; v=[r[i]-p[i] for i in range(3)]
            n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
            length=math.sqrt(sum(x*x for x in n))
            if length<1e-9: continue
            for point in (p,q,r): pos.extend(point); normals.extend(x/length for x in n)
        if pos: self.parts.append((pos,normals,color))
    def loft(self,rings,color,n=24):
        # ring=(center x,y,z, radius x,z); order bottom to top.
        verts=[(x+rx*math.cos(TAU*j/n),y,z+rz*math.sin(TAU*j/n)) for x,y,z,rx,rz in rings for j in range(n)]
        faces=[]
        for k in range(len(rings)-1):
            for j in range(n):
                a=k*n+j;b=k*n+(j+1)%n;c=b+n;d=a+n
                faces.extend([(a,d,c),(a,c,b)])
        for j in range(1,n-1):
            faces.append((0,j,j+1));o=(len(rings)-1)*n;faces.append((o,o+j+1,o+j))
        self.add(verts,faces,color)
    def rounded(self,x,y,z,w,h,d,color,r=.07):
        # Rounded rectangle cross-section with beveled top and bottom.
        n=20
        verts=[]; faces=[]
        radius=min(r,w/2,d/2,h/2)
        for yy,shrink in [(y, radius*.40),(y+radius*.6,0),(y+h-radius*.6,0),(y+h,radius*.40)]:
            for j in range(n):
                angle=TAU*j/n;cx=math.cos(angle);sz=math.sin(angle)
                xx=(w/2-radius)* (1 if cx>=0 else -1)+(radius-shrink)*cx
                zz=(d/2-radius)* (1 if sz>=0 else -1)+(radius-shrink)*sz
                verts.append((x+xx,yy,z+zz))
        for k in range(3):
            for j in range(n):
                a=k*n+j;b=k*n+(j+1)%n
                faces.extend([(a,a+n,b+n),(a,b+n,b)])
        for j in range(1,n-1):
            faces.extend([(0,j,j+1),(3*n,3*n+j+1,3*n+j)])
        self.add(verts,faces,color)
    def tube(self,points,r,color,n=10):
        verts=[]; faces=[]
        for i,p in enumerate(points):
            a=points[max(0,i-1)];b=points[min(len(points)-1,i+1)]
            t=[b[j]-a[j] for j in range(3)]
            le=math.sqrt(sum(x*x for x in t));t=[x/le for x in t]
            ref=(0,0,1) if abs(t[2])<.9 else (0,1,0)
            u=(t[1]*ref[2]-t[2]*ref[1],t[2]*ref[0]-t[0]*ref[2],t[0]*ref[1]-t[1]*ref[0])
            le=math.sqrt(sum(x*x for x in u));u=[x/le for x in u]
            v=(t[1]*u[2]-t[2]*u[1],t[2]*u[0]-t[0]*u[2],t[0]*u[1]-t[1]*u[0])
            for j in range(n):
                ang=TAU*j/n
                verts.append(tuple(p[k]+r*(u[k]*math.cos(ang)+v[k]*math.sin(ang)) for k in range(3)))
        for i in range(len(points)-1):
            for j in range(n):
                a=i*n+j;b=i*n+(j+1)%n
                faces.extend([(a,b,a+n),(b,b+n,a+n)])
        self.add(verts,faces,color)
    def write(self,path):
        data=bytearray();views=[];acc=[];mats=[];prims=[]
        def accessor(values,limits=False):
            off=len(data);data.extend(struct.pack('<'+'f'*len(values),*values))
            views.append({'buffer':0,'byteOffset':off,'byteLength':len(data)-off,'target':34962})
            item={'bufferView':len(views)-1,'componentType':5126,'count':len(values)//3,'type':'VEC3'}
            if limits:
                item.update(min=[min(values[i::3]) for i in range(3)],max=[max(values[i::3]) for i in range(3)])
            acc.append(item);return len(acc)-1
        for p,n,c in self.parts:
            mats.append({'doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[*c,1],'metallicFactor':0,'roughnessFactor':.78}})
            prims.append({'attributes':{'POSITION':accessor(p,True),'NORMAL':accessor(n)},'material':len(mats)-1,'mode':4})
        doc={'asset':{'version':'2.0','generator':'Tidyvanta original geometry'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0}],'meshes':[{'primitives':prims}],'materials':mats,'buffers':[{'byteLength':len(data)}],'bufferViews':views,'accessors':acc}
        js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
        data.extend(b'\0'*((-len(data))%4))
        path.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(data))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data)
def shirt():
    m=Model();blue=(.22,.57,.72);dark=(.15,.40,.56);light=(.44,.72,.83)
    m.rounded(0,0,.06,.79,.15,.83,blue,.07)
    m.rounded(-.37,.03,-.22,.28,.13,.41,blue,.06);m.rounded(.37,.03,-.22,.28,.13,.41,blue,.06)
    m.rounded(0,.145,.13,.65,.055,.60,light,.03)
    m.tube([( .18*math.cos(math.pi*i/16),.19,-.30+.15*math.sin(math.pi*i/16)) for i in range(17)],.027,dark)
    m.rounded(.21,.20,.04,.17,.02,.16,blue,.009)
    m.tube([(-.29,.20,.36),(0,.20,.36),(.29,.20,.36)],.011,dark)
    return m
def towel():
    m=Model();c=(.76,.45,.35);edge=(.94,.68,.54)
    for j in range(3):
        m.rounded(0,j*.10,0,.77,.11,.63,c,.05)
    for z in [-.20,.20]:
        m.rounded(0,.30,z,.72,.022,.065,edge,.01)
    for j in range(7):
        m.tube([(-.32,.326,-.29+j*.09),(.32,.326,-.29+j*.09)],.005,(.79,.50,.38),6)
    return m
def shoe():
    m=Model();cream=(.92,.90,.82);navy=(.22,.40,.47);accent=(.48,.67,.69)
    m.loft([(0,0,0,.23,.47),(0,.055,0,.27,.49),(0,.11,0,.26,.48)],cream)
    m.loft([(0,.10,0,.24,.46),(0,.20,.02,.24,.42),(0,.29,.12,.20,.30),(0,.39,.19,.16,.20),(0,.43,.19,.14,.15)],navy)
    m.loft([(0,.40,.19,.13,.13),(0,.435,.19,.14,.15)],(.13,.23,.27))
    for j in range(4):
        z=-.12+j*.063;y=.286+j*.018
        m.tube([(-.12,y,z),(.11,y+.016,z+.034)],.013,cream,8)
    for x in [-.23,.23]:
        m.tube([(x,.17,-.12),(x*.93,.22,.02),(x*.85,.25,.18)],.017,accent)
    return m
def hat():
    m=Model();straw=(.81,.65,.39);ribbon=(.28,.45,.41)
    m.loft([(0,0,0,.42,.40),(0,.035,0,.47,.45),(0,.065,0,.43,.41)],straw,40)
    m.loft([(0,.05,0,.28,.27),(0,.15,0,.28,.27),(0,.34,0,.25,.24),(0,.40,0,.21,.20)],straw,32)
    m.loft([(0,.09,0,.286,.276),(0,.16,0,.286,.276)],ribbon,32)
    for yy,rr in [(.20,.273),(.27,.263),(.33,.253)]:
        m.tube([(rr*math.cos(TAU*j/40),yy,rr*.96*math.sin(TAU*j/40)) for j in range(41)],.006,(.65,.49,.28),6)
    return m
def bag():
    m=Model();body=(.42,.53,.38);dark=(.25,.35,.25);sand=(.83,.68,.48)
    m.rounded(0,0,0,.68,.62,.38,body,.12)
    m.rounded(0,.08,.20,.48,.32,.13,dark,.055)
    m.rounded(0,.34,.27,.42,.035,.018,sand,.008)
    m.tube([(-.14,.59,0),(-.12,.72,0),(0,.76,0),(.12,.72,0),(.14,.59,0)],.028,dark)
    for x in [-.20,.20]:
        m.tube([(x,.52,-.16),(x,.44,-.23),(x,.15,-.24),(x,.06,-.13)],.033,dark)
    m.rounded(0,.47,.20,.15,.08,.018,sand,.008)
    return m
def create():
    OUT.mkdir(parents=True,exist_ok=True)
    result={}
    for fn in (shirt,towel,shoe,hat,bag):
        p=OUT/(fn.__name__+'.glb');fn().write(p)
        result[fn.__name__]={'path':'res://'+p.relative_to(ROOT).as_posix(),'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'creator':'Tidyvanta original','license':'Project-owned original geometry'}
    return result
if __name__=='__main__': print(json.dumps(create(),indent=2))
