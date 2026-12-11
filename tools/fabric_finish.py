"""Subtle original woven normal detail over licensed external fabric textures.
Keeps the source geometry, albedo images and material assignments intact.
"""
import math, json, struct, zlib
def weave_png():
    w=h=256
    rows=[]
    for y in range(h):
        row=bytearray()
        for x in range(w):
            a=math.tau*x/8
            b=math.tau*y/8
            dx=.13*math.cos(a)*(.75+.25*math.cos(b))
            dy=.13*math.cos(b)*(.75-.25*math.cos(a))
            dz=math.sqrt(max(0,1-dx*dx-dy*dy))
            row.extend(round((v*.5+.5)*255) for v in (dx,dy,dz))
        rows.append(b"\0"+row)
    def chunk(t,d):return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
    return b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",w,h,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(b"".join(rows),9))+chunk(b"IEND",b"")
def refine(blob,kind):
    if kind not in {"shirt","towel","bag","cheese"}:return blob,0
    n=struct.unpack_from("<I",blob,12)[0]
    doc=json.loads(blob[20:20+n])
    tail=blob[20+n:]
    size,typ=struct.unpack_from("<I4s",tail,0)
    if typ!=b"BIN\0" or size+8!=len(tail):raise ValueError("unsupported GLB chunks")
    data=bytearray(tail[8:])
    targets={"shirt":(.56,.70,.78),"towel":(.76,.58,.46),"bag":(.80,.78,.67),"cheese":(.88,.76,.56)}
    eligible={}
    for mesh in doc.get("meshes",[]):
        for p in mesh["primitives"]:
            if "material" not in p:continue
            m=p["material"]
            eligible[m]=eligible.get(m,True) and "TEXCOORD_0" in p["attributes"]
    normal_index=None
    additions=0
    for i,m in enumerate(doc.get("materials",[])):
        pbr=m.setdefault("pbrMetallicRoughness",{})
        color=pbr.get("baseColorFactor",[1,1,1,1])
        # Modulate rather than replace the original albedo image.
        tint=targets[kind]
        pbr["baseColorFactor"]=[max(0,min(1,color[j]*tint[j])) for j in range(3)]+[color[3]]
        pbr["metallicFactor"]=0
        pbr["roughnessFactor"]=.86 if kind!="cheese" else .78
        if kind=="cheese" or not eligible.get(i,False) or "normalTexture" in m:continue
        if normal_index is None:
            data.extend(b"\0"*((-len(data))%4))
            image=weave_png()
            doc.setdefault("bufferViews",[]).append({"buffer":0,"byteOffset":len(data),"byteLength":len(image)})
            data.extend(image)
            doc.setdefault("images",[]).append({"bufferView":len(doc["bufferViews"])-1,"mimeType":"image/png","name":"Tidyvanta original woven detail"})
            doc.setdefault("samplers",[]).append({"magFilter":9729,"minFilter":9987,"wrapS":10497,"wrapT":10497})
            doc.setdefault("textures",[]).append({"source":len(doc["images"])-1,"sampler":len(doc["samplers"])-1})
            normal_index=len(doc["textures"])-1
            additions=1
        m["normalTexture"]={"index":normal_index,"texCoord":0,"scale":.28}
    doc["buffers"][0]["byteLength"]=len(data)
    data.extend(b"\0"*((-len(data))%4))
    raw=json.dumps(doc,separators=(",",":")).encode()
    raw+=b" "*((-len(raw))%4)
    return struct.pack("<4sII",b"glTF",2,28+len(raw)+len(data))+struct.pack("<I4s",len(raw),b"JSON")+raw+struct.pack("<I4s",len(data),b"BIN\0")+data,additions
