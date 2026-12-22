#!/usr/bin/env python3
"""Print results/*.jsonl as a table and write RESULTS.md. Latest run per (machine, engine) wins."""
import glob, json
rows = {}
for f in sorted(glob.glob("results/*.jsonl")):
    if f.endswith("_raw.jsonl"):
        continue
    for line in open(f):
        r = json.loads(line); rows[(r["machine"], r["engine"])] = r
fmt = lambda v: "-" if v is None else f"{v:.2f}" if isinstance(v, float) else str(v)
head = "| machine | engine | decode tok/s | prefill tok/s | peak RSS GB | date | note |\n|---|---|---|---|---|---|---|\n"
body = "".join(f"| {r['machine']} | {r['engine']} | {fmt(r['decode_tps'])} | {fmt(r['prefill_tps'])} | {fmt(r['peak_rss_gb'])} | {r['date'][:10]} | {r['note']} |\n"
               for r in sorted(rows.values(), key=lambda r: (r["machine"], -(r["decode_tps"] or 0))))
open("RESULTS.md", "w").write("# Results: gpt-oss-120b, CPU only\n\n" + head + body)
print(head + body)
