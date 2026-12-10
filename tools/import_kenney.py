"""Import a small allowlist from the official Kenney CC0 archives.
No arbitrary archive extraction or unrelated assets. Record exact provenance.
"""
import hashlib, io, json, re, struct, subprocess, tempfile, zipfile
from pathlib import Path, PurePosixPath
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'kenney'
# Public CC0 mirror release with published archive SHA-256 values.
PACKS={
 'furniture':('https://github.com/WaviestSun/atelier-packs/releases/download/packs-2/kenney_furniture-kit.zip','e67652d0932cee41683f74711c03d3e192a2af9979ef8e6b237711f5482d46b0'),
 'food':('https://github.com/WaviestSun/atelier-packs/releases/download/packs-2/kenney_food-kit.zip','cdad90853682499b94c9fda2f87678b24bfd8f3264e0ed323f6b6a27fd7c6f6f')
}
WANTED={
 'spoon':('food',['utensilspoon','spoon']),
 'fork':('food',['utensilfork','fork']),
 'knife':('food',['utensilknife','knife']),
 'whisk':('food',['whisk']),
 'bowl':('food',['bowl','bowlround','dishbowl']),
 'cup':('food',['cup','mug','cupcoffee','glass']),
 'juice':('food',['cartonsmall','sodabottle']),
 'milk':('food',['carton']),
 'jar':('food',['honey','peanutbutter']),
 'fruit':('food',['apple','applegreen','applered','orange','pear','banana']),
 'cheese':('food',['cheese','cheesewedge']),
 'box':('furniture',['box','cardboardbox','boxclosed','boxsmall','cardboardboxclosed']),
 'fridge':('furniture',['kitchenfridge','fridge','refrigerator']),
 'cabinet':('furniture',['kitchencabinetdrawer','kitchencabinet','kitchencabinetlower','cabinet','dresser','kitchencabinetcorner','kitchencabinetdouble']),
 'wardrobe':('furniture',['bookcasecloseddoors','bookcaseclosedwide','cabinetbed']),
 'plant':('furniture',['pottedplant','plant','plantpot']),
 'lamp':('furniture',['lamptable','lamp','lampfloor']),
 'books':('furniture',['books','bookstack','book','bookcase','bookshelf']),
 'shirt':('furniture',['shirt','clothes','clothingshirt']),
 'towel':('furniture',['towel','towels']),
 'shoe':('furniture',['shoe','shoes']),
 'hat':('furniture',['hat']),
 'bag':('furniture',['bag','backpack','suitcase']),
}
def norm(x): return re.sub('[^a-z0-9]','',x.lower())
def inside(name):
    p=PurePosixPath(name)
    if p.is_absolute() or '..' in p.parts or '\\' in name: raise ValueError(name)
    return p
def choose(models, aliases):
    for a in aliases:
        exact=[n for n in models if norm(PurePosixPath(n).stem)==a]
        if exact: return sorted(exact,key=lambda n:(not n.lower().endswith('.glb'),len(n),n))[0]
    for a in aliases:
        if len(a)<4: continue
        hits=[n for n in models if norm(PurePosixPath(n).stem).startswith(a) and not any(x in norm(PurePosixPath(n).stem) for x in ('beer','wine','alcohol','cocktail'))]
        if hits: return sorted(hits,key=lambda n:(not n.lower().endswith('.glb'),len(n),n))[0]
    return None
def main():
    OUT.mkdir(parents=True,exist_ok=True)
    manifest={}; report={'license':'CC0-1.0','creator':'Kenney','packs':{},'models':{},'missing':[]}
    for pack,(url,expected) in PACKS.items():
        with tempfile.TemporaryDirectory() as td:
            archive=Path(td)/'pack.zip'
            subprocess.run(['curl','-fL','--retry','3','--connect-timeout','20','--max-time','180',url,'-o',str(archive)],check=True)
            payload=archive.read_bytes()
        actual=hashlib.sha256(payload).hexdigest()
        if actual!=expected: raise RuntimeError(f'Archive checksum mismatch: {pack}: {actual}')
        report['packs'][pack]={'url':url,'sha256':actual,'source':'https://kenney.nl/assets/'+pack+'-kit'}
        with zipfile.ZipFile(io.BytesIO(payload)) as z:
            names=[n for n in z.namelist() if not n.endswith('/')]
            models=[n for n in names if n.lower().endswith(('.glb','.gltf')) and not n.startswith('__MACOSX/')]
            print(pack,'model candidates:',len(models),flush=True)
            print('Available model names:', sorted({PurePosixPath(n).stem for n in models}),flush=True)
            if not models: raise RuntimeError('No GLTF or GLB models in '+pack)
            for kind,(p,aliases) in WANTED.items():
                if p!=pack: continue
                chosen=choose(models,aliases)
                if not chosen:
                    report['missing'].append(kind)
                    continue
                original=inside(chosen)
                base=OUT/pack
                dest=base/Path(*original.parts)
                dest.parent.mkdir(parents=True,exist_ok=True)
                data=z.read(chosen)
                dest.write_bytes(data)
                # GLB files can reference external images too, despite their binary container.
                if dest.suffix.lower()=='.gltf':
                    doc=json.loads(data)
                else:
                    if data[:4]!=b'glTF' or len(data)<20:
                        raise ValueError('Invalid GLB: '+chosen)
                    chunk_len,chunk_type=struct.unpack_from('<I4s',data,12)
                    if chunk_type!=b'JSON' or 20+chunk_len>len(data):
                        raise ValueError('Invalid GLB JSON: '+chosen)
                    doc=json.loads(data[20:20+chunk_len])
                for record in doc.get('buffers',[])+doc.get('images',[]):
                    uri=record.get('uri','')
                    if not uri or uri.startswith('data:'): continue
                    from urllib.parse import unquote
                    decoded=unquote(uri)
                    if ':' in decoded or decoded.startswith('/'):
                        raise ValueError('Unsupported external URI: '+uri)
                    dependency=inside(str(original.parent/PurePosixPath(decoded)))
                    target=base/Path(*dependency.parts)
                    target.parent.mkdir(parents=True,exist_ok=True)
                    key=str(dependency)
                    if key not in names:
                        candidates=[n for n in names if n.casefold()==key.casefold()]
                        if not candidates:
                            candidates=[n for n in names if PurePosixPath(n).name.casefold()==dependency.name.casefold()]
                        if not candidates:
                            raise RuntimeError('Missing external asset: '+key)
                        blobs={hashlib.sha256(z.read(n)).hexdigest() for n in candidates}
                        if len(blobs)!=1:
                            raise RuntimeError('Ambiguous external asset: '+key)
                        key=sorted(candidates)[0]
                    target.write_bytes(z.read(key))
                    print('Dependency:',key,'->',dependency,flush=True)
                path='res://'+dest.relative_to(ROOT).as_posix()
                manifest[kind]=path
                report['models'][kind]={'archive_file':chosen,'path':path,'sha256':hashlib.sha256(data).hexdigest()}
                print(kind,'->',chosen,flush=True)
    from create_original_models import create
    originals=create()
    report['original_models']=originals
    for kind, info in originals.items():
        if kind not in manifest:
            manifest[kind]=info['path']
    report['missing']=[k for k in WANTED if k not in manifest]
    if report['missing']:
        raise RuntimeError('Missing required models: '+str(report['missing']))
    (ROOT/'data'/'model_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    (ROOT/'data'/'model_provenance.json').write_text(json.dumps(report,indent=2)+'\n')
    print('Imported',len(manifest),'model mappings; missing:',report['missing'],flush=True)
    if len(manifest)<7 or not any(k in manifest for k in ('fridge','cabinet','wardrobe')) or not any(k in manifest for k in ('fruit','milk','juice','cheese')):
        raise RuntimeError('Insufficient licensed external asset coverage')
if __name__=='__main__': main()
