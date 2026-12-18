"""Generate the independent GPLv3 starter dataset from a local ClassicDB dump."""
import gzip
import re
import sys

items = {1617:765,1618:2447,1619:2449,1620:785,1621:2450,1622:2453,
         1623:3355,1624:3356,1628:3369,2041:3357,2042:3818,2043:3358,
         2044:3819,2045:3820,2046:3821,2866:4625,142140:8831,142141:8836,
         142142:8838,142143:8839,142144:8845,142145:8846,176583:13464,
         176584:13463,176586:13465,176587:13466,176588:13467,176589:13468,
         1731:2770,1732:2771,1733:2775,1734:2776,1735:2772,2040:3858,
         2047:7911,324:10620,175404:10620}
rows=set()
with gzip.open(sys.argv[1],"rt",errors="replace") as source:
    for line in source:
        if line.startswith("INSERT INTO `gameobject` VALUES"):
            for obj,world,north,west in re.findall(r"\(\d+,(\d+),([01]),\d+,([-.\d]+),([-.\d]+),",line):
                if int(obj) in items:
                    rows.add((int(world),items[int(obj)],round(float(north)),round(float(west))))
print("""-- Classic DB Project, GPLv3. See Data/AUTHORS, COPYRIGHT.md and LICENSE.md.
-- Modified for Gold Goblin on 2026-12-18. Selected resource coordinates,
-- rounded to yards, mapped object types to item IDs and removed duplicates.
-- Source https://github.com/cmangos/classic-db/tree/9f8848e66d1abe778e21a3d2c190156613cdf63b/Full_DB
-- Rebuild with python3 scripts/starter.py ClassicDB_1_12_1_z2815.sql.gz
GoldGoblin.starter={""")
for world in (0,1):
    print("[%d]=[["%world)
    for w,item,north,west in sorted(rows):
        if w==world:
            print(item,north,west)
    print("]],")
print("}")
