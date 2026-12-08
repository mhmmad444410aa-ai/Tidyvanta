import json, unittest
from pathlib import Path
from generate_levels import generate
ROOT=Path(__file__).resolve().parents[1]
class Levels(unittest.TestCase):
    def test_content(self):
        data=json.loads((ROOT/'data/levels.json').read_text())
        self.assertEqual(data,generate())
        self.assertEqual(len(data),12)
        self.assertEqual({x['theme'] for x in data},{'drawer','fridge','closet'})
        for level in data:
            with self.subTest(level=level['id']):
                self.assertGreaterEqual(len(level['items']),4)
                self.assertEqual(len(level['items']),len(level['solution']))
                cells=set()
                self.assertEqual({p['id'] for p in level['solution']},set(range(len(level['items']))))
                for p in level['solution']:
                    item=level['items'][p['id']]; w,h=item['w'],item['h']
                    if p['rot']: w,h=h,w
                    for x in range(p['x'],p['x']+w):
                        for y in range(p['y'],p['y']+h):
                            self.assertTrue(0<=x<level['w'] and 0<=y<level['h'])
                            self.assertNotIn((x,y),cells); cells.add((x,y))
                            self.assertIn(level['zones'][y][x],['.',item['zone']])
    def test_unique(self):
        levels=generate()
        self.assertEqual(len({json.dumps([l['zones'],l['items']],sort_keys=True) for l in levels}),12)
if __name__=='__main__': unittest.main()
