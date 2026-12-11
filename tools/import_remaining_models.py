"""Five allowlisted external CC0 models; versioned publisher URLs.
Do not flatten their existing multi-material finishes or embedded textures.
The source SHA-256 is recorded at import; initial hashes are not pre-verified.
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
def download(root,item):
    kind,(url,page,creator,tri_hint)=item
    out=root/"assets"/"external_curated"/(kind+".glb")
    temp=out.with_suffix(".download")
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
        out.write_bytes(b)
        digest=hashlib.sha256(b).hexdigest()
        print("New external model:",kind,"triangles:",count,"SHA256:",digest,flush=True)
        return kind,{"path":"res://"+out.relative_to(root).as_posix(),"source":url,"asset_page":page,"creator":creator,"license":"CC0-1.0","sha256":digest,"source_sha256":digest,"bytes":len(b),"triangles":count,"changes":"original embedded materials retained"}
    finally:temp.unlink(missing_ok=True)
def install(root):
    with ThreadPoolExecutor(max_workers=3) as pool:
        return dict(pool.map(lambda x:download(root,x),MODELS.items()))
