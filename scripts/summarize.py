#!/usr/bin/env python3
"""Digest Markdown des résultats. Usage : ./scripts/summarize.py [A2|A3|A1] (défaut A2)"""
import glob, os, re, statistics as S, sys

ARCH = sys.argv[1] if len(sys.argv) > 1 else "A2"
RES = "results"

def hey(path):
    t = open(path, errors="replace").read()
    d = {}
    for k, pat in {"total": r"Total:\s+([\d.]+) secs", "slow": r"Slowest:\s+([\d.]+) secs",
                   "avg": r"Average:\s+([\d.]+) secs", "rps": r"Requests/sec:\s+([\d.]+)"}.items():
        m = re.search(pat, t)
        if m: d[k] = float(m.group(1))
    m = re.search(r"Total data:\s+(\d+) bytes", t)
    if m and d.get("total"): d["mbps"] = int(m.group(1)) * 8 / d["total"] / 1e6
    for p in (50, 95, 99):
        m = re.search(rf"{p}% in ([\d.]+) secs", t)
        if m: d[f"p{p}"] = float(m.group(1))
    codes = re.findall(r"\[(\d{3})\] (\d+) responses", t)
    d["ok"] = sum(int(n) for c, n in codes if c[0] == "2")
    d["n"] = sum(int(n) for _, n in codes)
    d["err"] = sum(int(n) for n in re.findall(r"^\s*\[(\d+)\]",
                   t.split("Error distribution:")[1], re.M)) if "Error distribution:" in t else 0
    d["n"] += d["err"]
    return d

def cpu(path):
    if not os.path.exists(path): return ""
    per = {}
    for name, val in re.findall(r"([A-Za-z0-9_-]+)=([\d.]+)%", open(path, errors="replace").read()):
        per.setdefault(name, []).append(float(val))
    keep = sorted(n for n in per if n.startswith(("web", "lb", "client")))
    return "  ".join(f"{n} max {max(per[n]):.1f}% méd {S.median(per[n]):.1f}%" for n in keep)

def row(label, vals, scale=1.0, nd=1):
    vv = [None if v is None else v * scale for v in vals]
    cells = " | ".join("—" if v is None else f"{v:,.{nd}f}" for v in vv)
    ok = [v for v in vv if v is not None]
    med = f"{S.median(ok):,.{nd}f}" if ok else "—"
    mm = f"{min(ok):,.{nd}f}–{max(ok):,.{nd}f}" if ok else "—"
    print(f"| {label} | {cells} | {med} | {mm} |")

def table(gs, statsf, mbps=False):
    print("| Indicateur | " + " | ".join(f"e{i+1}" for i in range(len(gs))) + " | Médiane | Min–max |")
    print("|---|" + "---|" * (len(gs) + 2))
    row("Débit (req/s)", [g.get("rps") for g in gs], nd=2)
    if mbps: row("Transfert (Mb/s)", [g.get("mbps") for g in gs], nd=0)
    for p in (50, 95, 99): row(f"p{p} (ms)", [g.get(f"p{p}") for g in gs], scale=1000)
    row("Plus lente (ms)", [g.get("slow") for g in gs], scale=1000)
    row("Réponses 200", [g.get("ok") for g in gs], nd=0)
    row("Erreurs", [g.get("err") for g in gs], nd=0)
    c = cpu(statsf)
    if c: print(f"\nCPU : {c}")
    print()

print(f"# Digest {ARCH}\n\n## Charges")
groups = {}
for f in sorted(glob.glob(f"{RES}/{ARCH}_C[0-6]_*_e*.txt")):
    m = re.match(rf"{ARCH}_(C\d)_([a-z0-9]+)_(e\d)(?:_(court|lent))?$", os.path.basename(f)[:-4])
    if not m or m.group(1) == "C4": continue
    sc, algo, e, suf = m.groups()
    groups.setdefault((sc, algo, suf or ""), {})[e] = hey(f)
for (sc, algo, suf), trials in sorted(groups.items()):
    print(f"### {sc} {algo}" + (f" ({suf})" if suf else ""))
    es = sorted(trials)
    table([trials[e] for e in es], f"{RES}/{ARCH}_{sc}_{algo}_{es[0]}_stats.txt", mbps=(sc == "C5"))

for d in sorted(glob.glob(f"{RES}/{ARCH}_C4_*_e1")):
    algo = re.match(rf"{ARCH}_C4_([a-z0-9]+)_e1", os.path.basename(d)).group(1)
    print(f"### C4 {algo} (e1)\n| c | req/s | p50 | p95 | p99 | 200 | err |\n|---|---|---|---|---|---|---|")
    for c in (10, 50, 100, 200, 400):
        p = f"{d}/c{c}.txt"
        if os.path.exists(p):
            g = hey(p)
            print(f"| {c} | {g.get('rps',0):,.2f} | {g.get('p50',0)*1e3:.1f} | {g.get('p95',0)*1e3:.1f} "
                  f"| {g.get('p99',0)*1e3:.1f} | {g.get('ok',0)} | {g.get('err',0)} |")
    c = cpu(f"{d}/c400_stats.txt")
    if c: print(f"\nCPU (c400) : {c}")
    print()

print("## Pannes")
for f in sorted(glob.glob(f"{RES}/{ARCH}_P*_*_e*_analyse.txt")):
    tag = f[:-len("_analyse.txt")]
    print(f"### {os.path.basename(tag)}\n```")
    print(open(f, errors="replace").read().strip())
    hp = tag + "_hey.txt"
    if os.path.exists(hp):
        g = hey(hp); n, err = g.get("n", 0), g.get("err", 0)
        if n: print(f"hey : {n} requêtes, {err} erreurs ({100*err/n:.2f} %)")
    for suff in ("t_stop", "t_start"):
        p = f"{tag}_{suff}.txt"
        if os.path.exists(p): print(f"{suff} = {open(p).read().strip()}")
    print("```")
    dp = tag + "_dist.txt"
    if os.path.exists(dp):
        print("Distribution pendant la panne :\n```\n" + open(dp).read().strip() + "\n```")
    print()

print("## Répartition")
for f in sorted(glob.glob(f"{RES}/{ARCH}_H3_*.txt") + glob.glob(f"{RES}/{ARCH}_dist_*.txt")):
    print(f"### {os.path.basename(f)}\n```")
    if "_hey" in f:
        g = hey(f); print(f"req/s={g.get('rps',0):,.2f}  200={g.get('ok',0)}  err={g.get('err',0)}")
    else:
        print(open(f, errors="replace").read().strip())
    print("```\n")
