"""Five allowlisted external CC0 models; versioned publisher URLs.
Do not flatten their existing multi-material finishes or embedded textures.
The source SHA-256 is pinned to the preceding recorded download.
"""
import hashlib,json,struct,subprocess
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
MODELS={
 "shirt":("https://cdn.3dassets.dev/assets/35435/v1/model.glb","https://3dassets.dev/assets/clothing-rail-and-wardrobe-tshirt-folded-a3a7c296","3DAssets.dev",518),
 "towel":("https://cdn.3dassets.dev/assets/35445/v1/model.glb","https://3dassets.dev/assets/clothing-rail-and-wardrobe-towel-folded-1df928cc","3DAssets.dev",384),
 "bag":("https://cdn.3dassets.dev/assets/21073/v1/model.glb","https://3dassets.dev/assets/backpacks-and-expedition-storage-frameless-daypack-e3912d27","3DAssets.dev",1100),
 "cheese":("https://cdn.3dassets.dev/assets/21755/v1/model.glb","https://3dassets.dev/assets/survival-food-and-preservation-cheese-wedge-425eeb3b","3DAssets.dev",140),
 "hat":("https://cdn.mint.gg/owned-artifacts/988b1d212a2824bec7adf604d5f1ee2b769f0fbd7c0247b03f54dc852e187df6","https://mint.gg/free-3d-models/woven-panama-hat","Mint",20000)
}
# Source SHA-256 captured from the verified previous download run 48771797216.
SOURCE_SHA256={
 "shirt":"6478fa7130ec0970cd936fad59360c61f31e6305c2a8693f03d75e08596dd3ce",
 "towel":"f9b8c24ef162558d4d06739c77b864f35caa9e1f20851d1c0cdf1d503b675322",
 "bag":"cc1d525c683af051d04b906d2a18aefee6654a8a86564ae097db919eb2025f92",
 "cheese":"dd660ff05c77f3be1f334a14df649a8b0a16a82763aeba5601997182de7cb0d9",
 "hat":"b5ab9d083ceeeddbe4a904932786370186223a869166e10f482317a341737bed",
}
def document(b,kind):
    if len(b)<28 or len(b)>32_000_000 or struct.unpack_from("<4sII",b,0)!=(b"glTF",2,len(b)):
        raise ValueError("bad GLB "+kind)
    n,typ=struct.unpack_from("<I4s",b,12)
    if typ!=b"JSON" or 20+n>len(b):raise ValueError("bad JSON chunk "+kind)
    return json.loads(b[20:20+n])
def triangles(doc):
    return sum(doc["accessors"][p.get("indices",p["attributes"]["POSITION"])]["count"]//3 for m in doc.get("meshes",[]) for p in m["primitives"] if p.get("mode",4)==4)
def download(root,item):
    kind,(url,page,creator,tri_hint)=item
    out=root/"assets"/"external_curated"/(kind+".glb")
    temp=out.with_suffix(".source.glb")
    try:
        subprocess.run(["curl","-fsSL","--retry","2","--connect-timeout","15","--max-time","100",url,"-o",str(temp)],check=True)
        b=temp.read_bytes()
        if len(b)<28 or len(b)>12_000_000 or struct.unpack_from("<4sII",b,0)!=(b"glTF",2,len(b)):
            raise ValueError("bad GLB "+kind)
        n,typ=struct.unpack_from("<I4s",b,12)
        if typ!=b"JSON" or 20+n>len(b):raise ValueError("bad JSON chunk "+kind)
        doc=json.loads(b[20:20+n])
        if any("uri" in x and not x["uri"].startswith("data:") for x in doc.get("buffers",[])+doc.get("images",[])):raise ValueError("external dependencies "+kind)
        count=sum(doc["accessors"][p.get("indices",p["attributes"]["POSITION"])]["count"]//3 for m in doc.get("meshes",[]) for p in m["primitives"] if p.get("mode",4)==4)
        if count<8 or count>60000:raise ValueError("unexpected geometry "+kind+":"+str(count))
        if not doc.get("materials"):raise ValueError("missing materials "+kind)
        digest=hashlib.sha256(b).hexdigest()
        if digest!=SOURCE_SHA256[kind]:
            raise ValueError("source SHA256 mismatch "+kind)
        quantized="KHR_mesh_quantization" in doc.get("extensionsRequired",[])+doc.get("extensionsUsed",[])
        if quantized:
            subprocess.run(["gltf-transform","dequantize",str(temp),str(out)],check=True,timeout=120)
        else:
            out.write_bytes(b)
        result=out.read_bytes()
        converted=document(result,kind)
        if "KHR_mesh_quantization" in converted.get("extensionsRequired",[])+converted.get("extensionsUsed",[]):
            raise ValueError("quantization remains "+kind)
        if triangles(converted)!=count:
            raise ValueError("triangle count changed "+kind)
        if len(converted.get("materials",[]))!=len(doc.get("materials",[])) or len(converted.get("images",[]))!=len(doc.get("images",[])):
            raise ValueError("material/image count changed "+kind)
        from fabric_finish import refine
        result,added_images=refine(result,kind)
        refined=document(result,kind)
        if triangles(refined)!=count or len(refined.get("materials",[]))!=len(doc.get("materials",[])):
            raise ValueError("fabric refinement altered geometry or material slots "+kind)
        if len(refined.get("images",[]))!=len(doc.get("images",[]))+added_images:
            raise ValueError("fabric refinement lost source images "+kind)
        out.write_bytes(result)
        print("Fabric/color refinement:",kind,"added detail images:",added_images,flush=True)
        final_hash=hashlib.sha256(result).hexdigest()
        print("New external model:",kind,"triangles:",count,"dequantized:",quantized,"SHA256:",final_hash,flush=True)
        return kind,{"path":"res://"+out.relative_to(root).as_posix(),"source":url,"asset_page":page,"creator":creator,"license":"CC0-1.0","sha256":final_hash,"source_sha256":digest,"bytes":len(result),"triangles":count,"changes":"original albedo images retained; color/roughness refinement and woven detail when UV-compatible; dequantized for Godot" if quantized else "original embedded materials retained"}
    finally:temp.unlink(missing_ok=True)
def install(root):
    with ThreadPoolExecutor(max_workers=3) as pool:
        return dict(pool.map(lambda x:download(root,x),MODELS.items()))
