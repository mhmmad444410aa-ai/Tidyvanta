"""Download allowlisted CC0 materials during build, never at game runtime.

Each stage uses its own surface. 2K albedo, 1K normals, 1K roughness where available.
Downloads are verified against the official API hashes. Unavailable sets have a
local reference-art fallback, and missing sets are recorded rather than concealed.
"""
import hashlib, json, subprocess
from pathlib import Path
from urllib.parse import urlparse
from concurrent.futures import ThreadPoolExecutor
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'premium'/'materials'
OUT.mkdir(parents=True,exist_ok=True)
ASSETS=['wood_table','wood_table_001','wood_floor','wooden_floor_01',
        'interior_tiles','floor_tiles_08','long_white_tiles','tiled_floor_001',
        'fabric_pattern_07','fabric_pattern_05','terlenka','book_pattern']
MAPS={'diffuse':(('Diffuse','diffuse','diff','BaseColor','Base Color','albedo','Color'),'2k'),
      'normal':(('nor_gl','Normal (GL)','normal_gl'),'1k'),
      'rough':(('Rough','roughness','rough'),'1k')}
UA='Tidyvanta-Android-asset-build/0.5.0'
def fetch(url,dest):
    subprocess.run(['curl','-fsSL','--retry','2','--connect-timeout','12','--max-time','100','-A',UA,url,'-o',str(dest)],check=True)
def one(entry):
    i,slug=entry; folder=OUT/slug; folder.mkdir(parents=True,exist_ok=True)
    result={}; evidence={'source':'https://polyhaven.com/a/'+slug,'license':'CC0-1.0','files':{},'errors':[]}
    try:
        api=folder/'source.json'; fetch('https://api.polyhaven.com/files/'+slug,api)
        doc=json.loads(api.read_text())
        keys={k.casefold():k for k in doc}
        for output,(aliases,res) in MAPS.items():
            try:
                key=next(keys[a.casefold()] for a in aliases if a.casefold() in keys)
                size_tree=doc[key]
                resolution,fmt=next((rk,ext) for rk in list(dict.fromkeys([res,'1k','2k'])) if rk in size_tree for ext in ['jpg','png'] if ext in size_tree[rk])
                record=size_tree[resolution][fmt]; url=record['url']
                if urlparse(url).scheme!='https' or urlparse(url).hostname not in ('dl.polyhaven.org','dl.polyhaven.com','cdn.polyhaven.com'):
                    raise ValueError('untrusted material download URL')
                dest=folder/(output+'.'+fmt)
                fetch(url,dest); b=dest.read_bytes()
                if len(b)>40_000_000 or len(b)<1000:
                    raise ValueError('invalid texture size')
                if 'size' in record and int(record['size'])!=len(b):
                    raise ValueError('size mismatch')
                if 'md5' in record and hashlib.md5(b).hexdigest()!=record['md5']:
                    raise ValueError('MD5 mismatch')
                if fmt=='jpg' and not b.startswith(b'\xff\xd8'): raise ValueError('invalid JPEG')
                if fmt=='png' and not b.startswith(b'\x89PNG\r\n\x1a\n'): raise ValueError('invalid PNG')
                result[output]='res://'+dest.relative_to(ROOT).as_posix()
                evidence['files'][output]={'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b),'resolution':resolution,'url':url}
            except Exception as ex:
                evidence['errors'].append(output+': '+str(ex))
                for ext in ('jpg','png'):
                    (folder/(output+'.'+ext)).unlink(missing_ok=True)
        api.unlink(missing_ok=True)
    except Exception as ex:
        evidence['errors'].append(str(ex))
        (folder/'source.json').unlink(missing_ok=True)
    return str(i),result,evidence
with ThreadPoolExecutor(max_workers=3) as executor:
    entries=list(executor.map(one,enumerate(ASSETS,1)))
manifest={'stages':{i:r for i,r,e in entries},'provenance':{i:e for i,r,e in entries}}
(ROOT/'data'/'premium_materials.json').write_text(json.dumps(manifest,indent=2)+'\n')
coverage=sum('diffuse' in r for _,r,_ in entries)
size=sum(x['bytes'] for _,_,e in entries for x in e['files'].values())
print('Poly Haven stage materials:',coverage,'/12; source texture bytes:',size,flush=True)
if coverage!=12:
    print('::warning::Some external surfaces unavailable. Local artwork fallback remains active; see premium_materials.json.',flush=True)
