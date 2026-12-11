"""Deterministic constructive generator: every puzzle has a witness solution."""
import json, random
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
THEMES=[('drawer',['spoon','fork','knife','whisk','bowl','cup']),('fridge',['juice','milk','jar','fruit','cheese','box']),('closet',['shirt','towel','shoe','hat','bag','box'])]
HARD_LAYOUTS=[[[0,0,2,2],[0,2,2,1],[2,0,1,2],[3,0,1,2],[2,2,1,1],[3,2,1,1]],[[0,0,2,2],[2,0,3,1],[2,1,1,3],[3,1,2,2],[3,3,2,1],[0,2,2,1],[0,3,2,1]],[[0,0,2,2],[2,0,3,1],[2,1,1,2],[3,1,2,2],[0,2,2,1],[0,3,1,1],[1,3,2,1],[3,3,2,1]]]
def hard_stage(level, room, stage, kinds):
    rects=HARD_LAYOUTS[stage-1]
    zones=[['.']*level['w'] for _ in range(level['h'])]
    items=[]; solution=[]
    for i in range(len(rects)):
        x,y,w,h=rects[(i+room)%len(rects)]
        if room==1: x=level['w']-x-w
        if room==2: y=level['h']-y-h
        zone='A' if (i+stage+room)%2==0 else 'B'
        rot=w!=h and (i+stage+room)%3!=0
        for yy in range(y,y+h):
            for xx in range(x,x+w):
                if stage!=2 or (xx+yy+i)%3!=0: zones[yy][xx]=zone
        items.append(dict(kind=kinds[(i+stage)%6],w=h if rot else w,h=w if rot else h,zone=zone,color=i%6))
        solution.append(dict(id=i,x=x,y=y,rot=rot))
    level.update(zones=[''.join(row) for row in zones],items=items,solution=solution)
    return level

def generate():
    levels=[]
    for room,(theme,kinds) in enumerate(THEMES):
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
    return [hard_stage(l,(l['id']-1)//4,(l['id']-1)%4,THEMES[(l['id']-1)//4][1]) if (l['id']-1)%4 else l for l in levels]
if __name__=='__main__':
    (ROOT/'data/levels.json').write_text(json.dumps(generate(),indent=2)+'\n')
