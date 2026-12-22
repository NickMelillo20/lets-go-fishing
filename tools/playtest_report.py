"""Aggregate playtest bot runs into out/playtests/report/.

Usage:
    lune run tools/playtest_bot.luau all 1 8          # one or more runs first (any personas, any seeds)
    python tools/playtest_report.py [root=out/playtests]

Reads every out/playtests/<persona>/seed<N>/events.csv and summary.json (tools/playtest_bot.luau) and writes:
    report.md                     tables: mean, median, p10, p90 per persona and overall
    stats.json                    the same numbers, machine-readable
    coins_over_time.png           coins in hand (log), small multiples: each persona vs the others in gray
    reach_over_time.png           Reach (m, log), same layout
    region_over_time.png          deepest unlocked region, same layout
    purchases_per_10min.png       heatmap persona x 10-minute bucket (median over seeds)
    wait_gaps.png                 distribution of the waits between two purchases, per persona (log scale)
    time_to_region.png            heatmap persona x region, minutes to unlock (median over seeds)
Needs matplotlib (python -m pip install matplotlib).
"""

import csv
import json
import statistics
import sys
from collections import defaultdict
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("out/playtests")
OUT = ROOT / "report"
BLUE, GRAY, INK, INK2 = "#257de0", "#c8c8c8", "#191919", "#666666"
REGIONS = 16
CHECKPOINTS = ["5", "10", "15", "30", "45", "60", "90", "120", "180", "240", "360", "480"]
plt.rcParams.update(
    {
        "font.size": 9,
        "axes.edgecolor": INK2,
        "axes.labelcolor": INK,
        "xtick.color": INK2,
        "ytick.color": INK2,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.grid": True,
        "grid.color": "#eeeeee",
        "grid.linewidth": 0.6,
    }
)


def pct(values, q):
    v = sorted(values)
    if not v:
        return None
    k = (len(v) - 1) * q
    lo, hi = int(k), min(int(k) + 1, len(v) - 1)
    return v[lo] + (v[hi] - v[lo]) * (k - lo)


def agg(values):
    v = [x for x in values if x is not None]
    if not v:
        return None
    return {
        "n": len(v),
        "mean": statistics.fmean(v),
        "median": statistics.median(v),
        "p10": pct(v, 0.1),
        "p90": pct(v, 0.9),
    }


def clock(sec):
    if sec is None:
        return "never"
    sec = int(sec)
    return f"{sec // 3600}:{sec % 3600 // 60:02d}:{sec % 60:02d}"


def short(n):
    if n is None:
        return "-"
    for unit, size in (("Qi", 1e18), ("Qa", 1e15), ("T", 1e12), ("B", 1e9), ("M", 1e6), ("K", 1e3)):
        if abs(n) >= size:
            return f"{n / size:.3g}{unit}"
    return f"{n:.0f}"


def load():
    runs = []
    for summary in sorted(ROOT.glob("*/seed*/summary.json")):
        d = summary.parent
        s = json.loads(summary.read_text(encoding="utf-8"))
        snaps, buys, neg = [], [], 0
        with open(d / "events.csv", newline="", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                t = int(row["t_sec"])
                if float(row["coins_after"]) < 0:
                    neg += 1
                if row["event"] == "snapshot":
                    snaps.append((t, float(row["coins_after"]), float(row["reach_m"]), int(row["region"])))
                elif row["event"].startswith("buy_"):
                    buys.append(t)
        gaps = [b - a for a, b in zip([0] + buys[:-1], buys)]
        runs.append({"persona": s["persona"], "seed": s["seed"], "s": s, "snaps": snaps, "gaps": gaps, "neg": neg})
    return runs


def series_median(runs, idx):
    """Median over seeds of a snapshot column, per minute."""
    by_t = defaultdict(list)
    for r in runs:
        for snap in r["snaps"]:
            by_t[snap[0]].append(snap[idx])
    ts = sorted(by_t)
    return [t / 60 for t in ts], [statistics.median(by_t[t]) for t in ts]


def small_multiples(by_persona, idx, title, ylabel, fname, log=False, step=False):
    personas = sorted(by_persona)
    curves = {p: series_median(by_persona[p], idx) for p in personas}
    cols = 4
    rows = (len(personas) + cols - 1) // cols
    fig, axes = plt.subplots(rows, cols, figsize=(4 * cols, 2.6 * rows), sharex=True, sharey=True, squeeze=False)
    for i, p in enumerate(personas):
        ax = axes[i // cols][i % cols]
        draw = ax.step if step else ax.plot
        for q in personas:
            if q != p:
                x, y = curves[q]
                draw(x, y, color=GRAY, linewidth=1, where="post") if step else draw(x, y, color=GRAY, linewidth=1)
        x, y = curves[p]
        draw(x, y, color=BLUE, linewidth=2, where="post") if step else draw(x, y, color=BLUE, linewidth=2)
        ax.set_title(f"{p} (n={len(by_persona[p])})", color=INK, fontsize=10, loc="left")
        if log:
            ax.set_yscale("log")
        if i % cols == 0:
            ax.set_ylabel(ylabel)
        if i // cols == rows - 1:
            ax.set_xlabel("minutes played")
    for j in range(len(personas), rows * cols):
        axes[j // cols][j % cols].axis("off")
    fig.suptitle(title + "  (blue: this persona, gray: the others; median over seeds)", x=0.01, ha="left", color=INK)
    fig.tight_layout()
    fig.savefig(OUT / fname, dpi=120)
    plt.close(fig)


def heatmap(personas, cols, matrix, title, xlabel, fname, fmtcell, xticklabels):
    fig, ax = plt.subplots(figsize=(max(8, 0.55 * len(cols) + 3), 0.45 * len(personas) + 1.6))
    vals = [v for row in matrix for v in row if v is not None]
    vmax = max(vals) if vals else 1
    masked = [[(v if v is not None else float("nan")) for v in row] for row in matrix]
    im = ax.imshow(masked, cmap="Blues", aspect="auto", vmin=0, vmax=vmax)
    ax.set_yticks(range(len(personas)), personas)
    ax.set_xticks(range(len(cols)), xticklabels)
    ax.grid(False)
    for i, row in enumerate(matrix):
        for j, v in enumerate(row):
            txt = fmtcell(v)
            if txt:
                ax.text(j, i, txt, ha="center", va="center", fontsize=7, color="white" if v is not None and v > vmax * 0.55 else INK)
    ax.set_xlabel(xlabel)
    ax.set_title(title, loc="left", color=INK)
    fig.colorbar(im, ax=ax, fraction=0.025)
    fig.tight_layout()
    fig.savefig(OUT / fname, dpi=120)
    plt.close(fig)


def main():
    runs = load()
    if not runs:
        sys.exit(f"no runs under {ROOT}; run tools/playtest_bot.luau first")
    OUT.mkdir(parents=True, exist_ok=True)
    by_persona = defaultdict(list)
    for r in runs:
        by_persona[r["persona"]].append(r)
    personas = sorted(by_persona)
    groups = [(p, by_persona[p]) for p in personas] + [("ALL", runs)]

    stats = {}
    for name, rs in groups:
        st = {"runs": len(rs)}
        st["region_unlock_sec"] = {
            str(i): agg([r["s"]["region_unlock_sec"].get(str(i)) for r in rs]) for i in range(1, REGIONS + 1)
        }
        st["region_reached_share"] = {
            str(i): sum(1 for r in rs if str(i) in r["s"]["region_unlock_sec"]) / len(rs) for i in range(1, REGIONS + 1)
        }
        st["region_complete_sec"] = {
            str(i): agg([r["s"]["region_complete_sec"].get(str(i)) for r in rs]) for i in range(1, REGIONS + 1)
        }
        st["longest_gap_sec"] = agg([r["s"]["longest_gap_sec"] for r in rs])
        st["gap_sec"] = agg([g for r in rs for g in r["gaps"]])
        st["purchases_total"] = agg([r["s"]["purchases_total"] for r in rs])
        st["casts"] = agg([r["s"]["final"]["casts"] for r in rs])
        st["unique_found"] = agg([r["s"]["final"]["unique_found"] for r in rs])
        st["checkpoints"] = {
            c: {
                k: agg([r["s"]["checkpoints"].get(c, {}).get(k) for r in rs])
                for k in ("coins", "income_per_s", "reach_m", "region", "purchases")
            }
            for c in CHECKPOINTS
        }
        rods = sorted({k for r in rs for k in r["s"]["rod_sec"]}, key=lambda k: min(r["s"]["rod_sec"].get(k, 1e18) for r in rs))
        st["rod_sec"] = {k: agg([r["s"]["rod_sec"].get(k) for r in rs]) for k in rods}
        st["funnel_sec"] = {
            k: agg([r["s"]["funnel_sec"].get(k) for r in rs]) for k in {k for r in rs for k in r["s"]["funnel_sec"]}
        }
        types = {k for r in rs for k in r["s"]["purchases_by_type"]}
        st["purchases_by_type"] = {
            k: {
                "count": agg([r["s"]["purchases_by_type"].get(k, {}).get("count", 0) for r in rs]),
                "coins": agg([r["s"]["purchases_by_type"].get(k, {}).get("coins", 0) for r in rs]),
            }
            for k in sorted(types)
        }
        st["sanity"] = {
            "negative_coin_rows": sum(r["neg"] for r in rs),
            "errors": [e for r in rs for e in r["s"]["sanity_errors"]],
        }
        stats[name] = st
    (OUT / "stats.json").write_text(json.dumps(stats, indent=1), encoding="utf-8")

    # plots
    small_multiples(by_persona, 1, "Coins in hand", "coins (log)", "coins_over_time.png", log=True)
    small_multiples(by_persona, 2, "Reach", "metres (log)", "reach_over_time.png", log=True)
    small_multiples(by_persona, 3, "Deepest unlocked region", "region", "region_over_time.png", step=True)
    buckets = max(len(r["s"]["purchases_per_10min"]) for r in runs)
    pmat = [
        [statistics.median([(r["s"]["purchases_per_10min"] + [0] * buckets)[b] for r in by_persona[p]]) for b in range(buckets)]
        for p in personas
    ]
    heatmap(
        personas,
        list(range(buckets)),
        pmat,
        "Purchases per 10 minutes (median over seeds)",
        "minute bucket start",
        "purchases_per_10min.png",
        lambda v: f"{v:g}" if v else "",
        [str(b * 10) if b % 3 == 0 else "" for b in range(buckets)],
    )
    tmat = [[(stats[p]["region_unlock_sec"][str(i)] or {}).get("median") for i in range(1, REGIONS + 1)] for p in personas]
    tmat = [[(v / 60 if v is not None else None) for v in row] for row in tmat]
    heatmap(
        personas,
        list(range(REGIONS)),
        tmat,
        "Minutes to unlock each region (median over seeds; blank = never in the run)",
        "region",
        "time_to_region.png",
        lambda v: "" if v is None else (f"{v:.0f}" if v < 100 else f"{v / 60:.1f}h"),
        [str(i) for i in range(1, REGIONS + 1)],
    )
    fig, ax = plt.subplots(figsize=(9, 0.45 * len(personas) + 1.6))
    data = [[g for r in by_persona[p] for g in r["gaps"] if g > 0] or [1] for p in personas]
    bp = ax.boxplot(data, orientation="horizontal", whis=(10, 90), widths=0.5, patch_artist=True, showfliers=True)
    for b in bp["boxes"]:
        b.set(facecolor="#cce3fd", edgecolor=INK2)
    for med in bp["medians"]:
        med.set(color=BLUE, linewidth=2)
    for fl in bp["fliers"]:
        fl.set(marker="o", markersize=3, markerfacecolor=GRAY, markeredgecolor=GRAY)
    ax.set_yticks(range(1, len(personas) + 1), personas)
    ax.set_xscale("log")
    ax.set_xlabel("seconds between two purchases (log; box = p25-p75, whiskers = p10-p90)")
    ax.set_title("Wait between purchases", loc="left", color=INK)
    fig.tight_layout()
    fig.savefig(OUT / "wait_gaps.png", dpi=120)
    plt.close(fig)

    # report.md
    def cell(a, f=clock):
        if not a:
            return "never"
        if a["n"] == 1:
            return f(a["median"])
        return f"{f(a['median'])} ({f(a['p10'])}-{f(a['p90'])})"

    L = ["# Playtest bot report", ""]
    L.append(f"{len(runs)} runs: " + ", ".join(f"{p} x{len(by_persona[p])}" for p in personas) + ".")
    L.append("Cells: median (p10-p90) over seeds when a persona has several runs. Times are h:mm:ss of play, over the runs that got there (see the share table).")
    L.append("Made by tools/playtest_report.py from tools/playtest_bot.luau runs (free-to-play, no Robux).")
    L += ["", "## Time to unlock regions", ""]
    show = [2, 3, 5, 8, 10, 12, 14, 16]
    L.append("| persona | " + " | ".join(f"R{i}" for i in show) + " |")
    L.append("|---|" + "---|" * len(show))
    for name, _ in groups:
        L.append(f"| {name} | " + " | ".join(cell(stats[name]["region_unlock_sec"][str(i)]) for i in show) + " |")
    L += ["", "Share of runs that reached each region:", ""]
    L.append("| persona | " + " | ".join(f"R{i}" for i in show) + " |")
    L.append("|---|" + "---|" * len(show))
    for name, _ in groups:
        L.append(f"| {name} | " + " | ".join(f"{stats[name]['region_reached_share'][str(i)]:.0%}" for i in show) + " |")
    L += ["", "## Waits and purchases", ""]
    L.append("| persona | longest wait | median wait | p90 wait | purchases | casts | index entries |")
    L.append("|---|---|---|---|---|---|---|")
    num = lambda v: f"{v:.0f}"  # noqa: E731
    for name, _ in groups:
        st = stats[name]
        g = st["gap_sec"] or {}
        L.append(
            f"| {name} | {cell(st['longest_gap_sec'])} | {clock(g.get('median'))} | {clock(g.get('p90'))} | "
            f"{cell(st['purchases_total'], num)} | {cell(st['casts'], num)} | {cell(st['unique_found'], num)} |"
        )
    for key, label in (("coins", "Coins in hand"), ("income_per_s", "Income per second"), ("reach_m", "Reach (m)")):
        L += ["", f"## {label} at checkpoints (minutes)", ""]
        L.append("| persona | " + " | ".join(CHECKPOINTS) + " |")
        L.append("|---|" + "---|" * len(CHECKPOINTS))
        for name, _ in groups:
            L.append(
                f"| {name} | "
                + " | ".join(short((stats[name]["checkpoints"][c][key] or {}).get("median")) for c in CHECKPOINTS)
                + " |"
            )
    L += ["", "## Time to each rod (median)", ""]
    rods = list(stats["ALL"]["rod_sec"])
    L.append("| persona | " + " | ".join(rods) + " |")
    L.append("|---|" + "---|" * len(rods))
    for name, _ in groups:
        L.append(f"| {name} | " + " | ".join(clock((stats[name]["rod_sec"].get(k) or {}).get("median")) for k in rods) + " |")
    L += ["", "## Purchases by type (median count / median coins spent)", ""]
    types = list(stats["ALL"]["purchases_by_type"])
    L.append("| persona | " + " | ".join(types) + " |")
    L.append("|---|" + "---|" * len(types))
    for name, _ in groups:
        pt = stats[name]["purchases_by_type"]
        L.append(
            f"| {name} | "
            + " | ".join(
                f"{pt[k]['count']['median']:.0f} / {short(pt[k]['coins']['median'])}" if k in pt else "-" for k in types
            )
            + " |"
        )
    L += ["", "## Onboarding funnel (median time each step was reached)", ""]
    steps = sorted(stats["ALL"]["funnel_sec"], key=lambda k: stats["ALL"]["funnel_sec"][k]["median"])
    L.append("| step | " + " | ".join(n for n, _ in groups) + " |")
    L.append("|---|" + "---|" * len(groups))
    for k in steps:
        L.append(f"| {k} | " + " | ".join(clock((stats[n]["funnel_sec"].get(k) or {}).get("median")) for n, _ in groups) + " |")
    L += ["", "## Sanity", ""]
    for name, _ in groups:
        sa = stats[name]["sanity"]
        L.append(f"- {name}: negative coin rows {sa['negative_coin_rows']}, errors {len(sa['errors'])}")
    L += ["", "## Plots", ""]
    for png in ("time_to_region", "region_over_time", "coins_over_time", "reach_over_time", "purchases_per_10min", "wait_gaps"):
        L.append(f"![{png}]({png}.png)")
    (OUT / "report.md").write_text("\n".join(L) + "\n", encoding="utf-8")
    print(f"wrote {OUT}/report.md, stats.json and 6 plots from {len(runs)} runs")


if __name__ == "__main__":
    main()
