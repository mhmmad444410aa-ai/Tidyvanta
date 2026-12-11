"""Verified CC0 geometry, pinned to exact upstream Git blobs.

Only individual self-contained GLBs are downloaded. Preserve upstream mesh data,
apply an art-directed PBR palette and orient standing utensils onto the board.
Fail the build on missing or modified source assets; never silently substitute.
"""
import hashlib
import json
import math
import struct
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REV = "2b944200d24c8a7caf698257a3047619d3ab9268"
BASE = "https://raw.githubusercontent.com/M3-org/base-meshes/" + REV
LICENSE = "https://github.com/M3-org/base-meshes/blob/" + REV + "/LICENSE"
# kind: upstream name, exact git blob SHA1, sRGB color, metallic, roughness
MODELS = {
    "spoon": ("spoon", "a36da3808a797a56706d46c588ae9005cb23f89c", "73858c", .10, .78),
    "fork": ("fork", "cb52e58f27614674e029eb0af1303325e0ac5e90", "788a90", .10, .78),
    "knife": ("butter_knife", "d2dd31fecf42b262df52b91afe3f66fcec3a55f5", "7e8d94", .10, .80),
    "whisk": ("balloon_whisk", "c5ae7b90d8144b27eacd91313e3635ab6d01ec45", "687e86", .08, .77),
    "bowl": ("bowl_01", "a86c3defbe2d2ea07e1323f11c5c36829f389b51", "86b5a0", .0, .39),
    "cup": ("coffee_cup", "9c91e6b29ad8244029da09778717598be58f17fe", "e3c18b", .0, .40),
    "juice": ("drink_carton_01", "c0bc14fd659d029b9c9b32abf2ae6d83e6517fae", "edb56b", .0, .60),
    "milk": ("drink_carton_01", "c0bc14fd659d029b9c9b32abf2ae6d83e6517fae", "d4e4ed", .0, .68),
    "jar": ("glass_jar_01", "e7b1d62105af506b97c3ddec4ea5a40c3190b9c7", "cda16b", .05, .35),
    "fruit": ("apple", "04d7f5b978dc96c038f4ce7b64a3eca17d6e5453", "c25d4c", .0, .40),
    "box": ("cardboard_box_01", "54b9d062d94b4b2ae17a5fb00dabe1f2c8c7be99", "c6a67c", .0, .75),
    "shoe": ("chunky_loafer", "bed493069fbd6fee916f6f376d9e322c717d0301", "735b4f", .0, .55),
}
FLAT = {"spoon", "fork", "knife", "whisk"}

def linear(color):
    s = [int(color[i:i+2],16)/255 for i in (0,2,4)]
    return [v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in s]

def rewrite(blob, kind, color, metallic, roughness):
    if len(blob)<28 or len(blob)>2_000_000:
        raise ValueError("unexpected GLB size")
    magic, version, length = struct.unpack_from("<4sII",blob,0)
    if (magic,version,length)!=(b"glTF",2,len(blob)):
        raise ValueError("bad GLB header")
    n, typ = struct.unpack_from("<I4s",blob,12)
    if typ!=b"JSON" or 20+n>len(blob):
        raise ValueError("bad GLB JSON")
    doc=json.loads(blob[20:20+n])
    rest=blob[20+n:]
    if not rest or rest[4:8]!=b"BIN\x00":
        raise ValueError("missing GLB binary")
    if any("uri" in b for b in doc.get("buffers",[])+doc.get("images",[])):
        raise ValueError("external GLB dependencies")
    if not doc.get("meshes"):
        raise ValueError("no mesh")
    # Preserve normals, UVs, indices and original node transforms.
    doc["materials"]=[{"name":"Tidyvanta curated finish","doubleSided":True,
        "pbrMetallicRoughness":{"baseColorFactor":[*linear(color),1],
        "metallicFactor":metallic,"roughnessFactor":roughness}}]
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            primitive["material"]=0
            if "NORMAL" not in primitive["attributes"]:
                raise ValueError("missing mesh normals")
    if kind in FLAT:
        scene=doc["scenes"][doc.get("scene",0)]
        root=len(doc["nodes"])
        doc["nodes"].append({"name":"Lay flat","rotation":[math.sqrt(.5),0,0,math.sqrt(.5)],"children":scene["nodes"]})
        scene["nodes"]=[root]
    if kind in {"juice","milk","jar"}:
        from packaging_art import decorate
        doc,rest=decorate(doc,rest,kind)
    if kind in {"milk","juice"}:
        # Short, broad milk carton and a narrower orange juice carton.
        scene=doc["scenes"][doc.get("scene",0)]
        node=len(doc["nodes"])
        scale=[1.48,.82,1.48] if kind=="milk" else [1.13,.94,1.13]
        doc["nodes"].append({"name":"Packaging proportions","scale":scale,"children":scene["nodes"]})
        scene["nodes"]=[node]
    doc["asset"]["generator"]="Tidyvanta curated CC0 geometry; original source recorded"
    raw=json.dumps(doc,separators=(",",":")).encode()
    raw+=b" "*((-len(raw))%4)
    return struct.pack("<4sII",b"glTF",2,20+len(raw)+len(rest))+struct.pack("<I4s",len(raw),b"JSON")+raw+rest

def one(root, item):
    kind,(name,expected,color,metal,rough)=item
    source=f"{BASE}/models/{name}/{name}.glb"
    out=root/"assets"/"external_curated"/(kind+".glb")
    temp=out.with_suffix(".download")
    subprocess.run(["curl","-fsSL","--retry","3","--connect-timeout","15","--max-time","90",source,"-o",str(temp)],check=True)
    try:
        blob=temp.read_bytes()
        git=hashlib.sha1(b"blob "+str(len(blob)).encode()+b"\x00"+blob).hexdigest()
        if git!=expected:
            raise ValueError(f"{kind}: upstream Git blob hash mismatch")
        changed=rewrite(blob,kind,color,metal,rough)
        out.write_bytes(changed)
    finally:
        temp.unlink(missing_ok=True)
    print("Curated external GLB:",kind,name,len(blob),"bytes",flush=True)
    return kind,{"path":"res://"+out.relative_to(root).as_posix(),
        "creator":"The Base Mesh (M3-org glTF conversion)","license":"CC0-1.0",
        "license_url":LICENSE,"source":source,"upstream_revision":REV,
        "source_git_blob_sha1":expected,"source_sha256":hashlib.sha256(blob).hexdigest(),
        "sha256":hashlib.sha256(changed).hexdigest(),"bytes":len(changed),
        "changes":"PBR finish; flat orientation for cutlery; original packaging texture where applicable"}

def apply(root):
    root=Path(root)
    (root/"assets"/"external_curated").mkdir(parents=True,exist_ok=True)
    with ThreadPoolExecutor(max_workers=4) as pool:
        overrides=dict(pool.map(lambda item:one(root,item),MODELS.items()))
    from import_remaining_models import install
    overrides.update(install(root))
    manifest=root/"data"/"model_manifest.json"
    provenance=root/"data"/"model_provenance.json"
    current=json.loads(manifest.read_text())
    current.update({k:v["path"] for k,v in overrides.items()})
    manifest.write_text(json.dumps(current,indent=2)+"\n")
    report=json.loads(provenance.read_text())
    report["curated_external_overrides"]=overrides
    report["effective_models"]={k:{"path":v,"source":"curated CC0 external" if k in overrides else "retained existing mapping"} for k,v in current.items()}
    provenance.write_text(json.dumps(report,indent=2)+"\n")
    print("Curated external models installed:",len(overrides),"/17",flush=True)
    return overrides
