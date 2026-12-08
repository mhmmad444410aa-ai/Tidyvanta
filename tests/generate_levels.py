"""Deterministic constructive generator: every puzzle has a witness solution."""
import json, random
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
THEMES=[('drawer',['spoon','fork','knife','whisk','bowl','cup']),('fridge',['juice','milk','jar','fruit','cheese','box']),('closet',['shirt','towel','shoe','hat','bag','box'])]
def generate():
    levels=[]
    for theme,kinds in THEMES:
        for stage in range(4):
            rng=random.Random(7123+len(levels)); w=4+stage//2; h=3+stage//2
            split=w//2
            zones=['A'*split+'B'*(w-split) for _ in range(h)] if stage%2 else ['.'*w for _ in range(h)]
            occupied=set(); items=[]; solution=[]
            for i in range(4+stage):
                candidates=[]
                for ww,hh in [(2,1),(1,2),(1,1),(2,2)]:
                    for y in range(h-hh+1):
                        for x in range(w-ww+1):
                            cells={(xx,yy) for yy in range(y,y+hh) for xx in range(x,x+ww)}
                            z={zones[yy][xx] for xx,yy in cells}
                            if len(z)==1 and not occupied&cells: candidates.append((x,y,ww,hh,cells,z.pop()))
                if not candidates: break
                pool=[c for c in candidates if c[2]*c[3] <= max(1,(w*h-len(occupied)-(3+stage-i)))]
                if not pool: break
                x,y,ww,hh,cells,z=rng.choice(pool); occupied|=cells
                rot=bool(rng.getrandbits(1)) and ww!=hh
                items.append(dict(kind=kinds[i%len(kinds)],w=hh if rot else ww,h=ww if rot else hh,zone=z,color=i%6))
                solution.append(dict(id=i,x=x,y=y,rot=rot))
            levels.append(dict(id=len(levels)+1,theme=theme,w=w,h=h,zones=zones,items=items,solution=solution))
    return levels
if __name__=='__main__':
    (ROOT/'data/levels.json').write_text(json.dumps(generate(),indent=2)+'\n')
