"""Original embedded packaging graphics; no third-party artwork or brands.
The UV coordinates follow the actual imported mesh and its upright axis.
"""
import math, struct, zlib
W,H=256,256
GLYPHS={
 "A":["01110","10001","10001","11111","10001","10001","10001"],
 "C":["01111","10000","10000","10000","10000","10000","01111"],
 "E":["11111","10000","10000","11110","10000","10000","11111"],
 "H":["10001","10001","10001","11111","10001","10001","10001"],
 "I":["111","010","010","010","010","010","111"],
 "J":["00111","00010","00010","00010","10010","10010","01100"],
 "K":["10001","10010","10100","11000","10100","10010","10001"],
 "L":["10000","10000","10000","10000","10000","10000","11111"],
 "M":["10001","11011","10101","10101","10001","10001","10001"],
 "N":["10001","11001","10101","10011","10001","10001","10001"],
 "O":["01110","10001","10001","10001","10001","10001","01110"],
 "U":["10001","10001","10001","10001","10001","10001","01110"],
 "Y":["10001","10001","01010","00100","00100","00100","00100"],
}
def png(kind):
    palette={
        "juice":((255,232,180),(223,120,40),(99,60,25),"JUICE"),
        "milk":((239,248,246),(71,139,164),(34,83,110),"MILK"),
        "jar":((250,220,149),(159,101,39),(97,61,30),"HONEY")
    }
    base,accent,ink,word=palette[kind]
    p=bytearray(bytes(base)*(W*H))
    def pixel(x,y,c):
        if 0<=x<W and 0<=y<H:
            o=(y*W+x)*3;p[o:o+3]=bytes(c)
    def rect(x0,y0,x1,y1,c):
        for y in range(max(0,y0),min(H,y1)):
            for x in range(max(0,x0),min(W,x1)):pixel(x,y,c)
    def circle(cx,cy,r,c):
        for y in range(cy-r,cy+r+1):
            for x in range(cx-r,cx+r+1):
                if (x-cx)**2+(y-cy)**2<=r*r:pixel(x,y,c)
    # Four repeating panels on the jar and two repeating panels on a carton.
    panels=4 if kind=="jar" else 2
    panel=W//panels
    rect(0,0,W,23,accent)
    rect(0,25,W,30,ink)
    rect(0,47,W,202,(255,247,223) if kind!="milk" else (248,253,254))
    rect(0,48,W,57,accent);rect(0,192,W,201,accent)
    rect(0,218,W,256,accent)
    for i in range(panels):
        x0=i*panel;cx=x0+panel//2
        # Original graphic: fruit slice, milk droplet, honey seal.
        circle(cx,101,21 if panels==2 else 18,accent)
        circle(cx,101,15 if panels==2 else 12,base)
        if kind=="juice":
            for dx,dy in [(0,-9),(8,0),(0,9),(-8,0)]:circle(cx+dx,101+dy,2,accent)
        elif kind=="milk":
            for y in range(86,112):
                radius=max(1,9-abs(y-104)//2)
                rect(cx-radius,y,cx+radius+1,y+1,ink)
        else:
            for dx,dy in [(-5,0),(5,0),(0,-6),(0,6)]:circle(cx+dx,101+dy,3,accent)
        scale=2 if panels==2 else 1
        width=sum((len(GLYPHS[c][0])+1)*scale for c in word)-scale
        x=cx-width//2
        for ch in word:
            glyph=GLYPHS[ch]
            for yy,row in enumerate(glyph):
                for xx,v in enumerate(row):
                    if v=="1":rect(x+xx*scale,135+yy*scale,x+(xx+1)*scale,135+(yy+1)*scale,ink)
            x+=(len(glyph[0])+1)*scale
        rect(x0+10,165,x0+panel-10,168,accent)
        rect(x0+16,175,x0+panel-16,177,ink)
    def chunk(tag,data):return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
    raw=b"".join(b"\0"+p[y*W*3:(y+1)*W*3] for y in range(H))
    return b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",W,H,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b"")

def decorate(doc,rest,kind):
    size,typ=struct.unpack_from("<I4s",rest,0)
    if typ!=b"BIN\0" or size+8!=len(rest):raise ValueError("unsupported source GLB chunks")
    data=bytearray(rest[8:8+size])
    def add_view(blob,target=None):
        data.extend(b"\0"*((-len(data))%4))
        v={"buffer":0,"byteOffset":len(data),"byteLength":len(blob)}
        if target:v["target"]=target
        data.extend(blob);doc["bufferViews"].append(v);return len(doc["bufferViews"])-1
    image=add_view(png(kind))
    doc.setdefault("images",[]).append({"bufferView":image,"mimeType":"image/png","name":"Original Tidyvanta packaging"})
    doc.setdefault("samplers",[]).append({"magFilter":9729,"minFilter":9987,"wrapS":10497,"wrapT":33071})
    doc.setdefault("textures",[]).append({"source":len(doc["images"])-1,"sampler":len(doc["samplers"])-1})
    pbr=doc["materials"][0]["pbrMetallicRoughness"]
    pbr["baseColorFactor"]=[1,1,1,1]
    pbr["baseColorTexture"]={"index":len(doc["textures"])-1,"texCoord":0}
    pbr["roughnessFactor"]=.65
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            a=doc["accessors"][prim["attributes"]["POSITION"]]
            if a["componentType"]!=5126 or a["type"]!="VEC3" or "sparse" in a:raise ValueError("unexpected position layout")
            bv=doc["bufferViews"][a["bufferView"]]
            offset=bv.get("byteOffset",0)+a.get("byteOffset",0);stride=bv.get("byteStride",12)
            pts=[struct.unpack_from("<3f",data,offset+i*stride) for i in range(a["count"])]
            # The milk source mesh uses Z-up locally, with an existing node rotation to Y-up.
            points=[(x,z,-y) if kind=="milk" else (x,y,z) for x,y,z in pts]
            lo=[min(q[i] for q in points) for i in range(3)];hi=[max(q[i] for q in points) for i in range(3)]
            cx=(lo[0]+hi[0])/2;cz=(lo[2]+hi[2])/2
            uv=[]
            for x,y,z in points:
                angle=math.atan2((z-cz)/max(hi[2]-lo[2],1e-7),(x-cx)/max(hi[0]-lo[0],1e-7))
                u=(angle+math.pi)/(2*math.pi)
                v=1-(y-lo[1])/max(hi[1]-lo[1],1e-7)
                uv.extend((u,v))
            view=add_view(struct.pack("<"+"f"*len(uv),*uv),34962)
            doc["accessors"].append({"bufferView":view,"componentType":5126,"count":a["count"],"type":"VEC2"})
            prim["attributes"]["TEXCOORD_0"]=len(doc["accessors"])-1
    doc["buffers"][0]["byteLength"]=len(data)
    data.extend(b"\0"*((-len(data))%4))
    return doc,struct.pack("<I4s",len(data),b"BIN\0")+data
