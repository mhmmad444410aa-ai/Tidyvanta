"""Report actual packaged bytes and largest members without guessing."""
import argparse, json, os, zipfile
from collections import defaultdict
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("apk")
p.add_argument("output")
p.add_argument("--limit-mb",type=int)
p.add_argument("--target-min-mb",type=int)
a=p.parse_args()
groups=defaultdict(int)
with zipfile.ZipFile(a.apk) as z:
    entries=z.infolist()
    for x in entries:
        groups["/".join(x.filename.split("/")[:2]) if x.filename.startswith("lib/") else x.filename.split("/")[0]]+=x.compress_size
    largest=[{"path":x.filename,"compressed_bytes":x.compress_size,"uncompressed_bytes":x.file_size} for x in sorted(entries,key=lambda x:x.compress_size,reverse=True)[:25]]
size=os.path.getsize(a.apk)
report={"apk":Path(a.apk).name,"bytes":size,"decimal_mb":round(size/1000000,2),"compressed_groups":dict(sorted(groups.items(),key=lambda t:t[1],reverse=True)),"largest_entries":largest}
Path(a.output).write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))
if a.target_min_mb is not None and size<a.target_min_mb*1000000:
    print("::warning::APK is below the target size; verify visual evidence; never pad.")
if a.limit_mb is not None and size>a.limit_mb*1000000:
    raise SystemExit("APK exceeds release size budget")
