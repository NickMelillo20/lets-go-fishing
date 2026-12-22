"""Extra plots and numbers for the playtest study, on top of tools/playtest_report.py.

Usage:
    python tools/playtest_report.py            # base report first (report.md, stats.json, 6 plots)
    python tools/playtest_study.py             # 6 study plots + study.json in out/playtests/report/
    python tools/playtest_study.py html        # REPORT.md -> REPORT.html (PNGs inlined as base64)
"""

import base64
import csv
import html
import json
import re
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

ROOT = Path("out/playtests")
OUT = ROOT / "report"
HOURS = 8
END = HOURS * 3600
REGIONS = 16
RARITIES = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret"]
# Okabe-Ito (colorblind-safe); personas 9-12 reuse colors with a dashed line
OKABE = ["#E69F00", "#56B4E9", "#009E73", "#F0E442", "#0072B2", "#D55E00", "#CC79A7", "#000000"]
INK, INK2 = "#191919", "#555555"
plt.rcParams.update(
    {
        "font.size": 9,
        "axes.edgecolor": INK2,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.grid": True,
        "grid.color": "#eeeeee",
    }
)


def style(i):
    return {"color": OKABE[i % 8], "linestyle": "-" if i < 8 else "--", "linewidth": 1.8}


def load():
    runs = []
    for summary in sorted(ROOT.glob("*/seed*/summary.json")):
        s = json.loads(summary.read_text(encoding="utf-8"))
        buys, income, catches = [], [], []
        with open(summary.parent / "events.csv", newline="", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                t, ev = int(row["t_sec"]), row["event"]
                if ev.startswith("buy_"):
                    buys.append(t)
                elif ev == "snapshot":
                    income.append((t, float(row["income_per_s"])))
                elif ev == "catch":
                    catches.append((t, row["detail"].split("|")[1].strip()))
        runs.append({"persona": s["persona"], "seed": s["seed"], "s": s, "buys": buys, "income": income, "catches": catches})
    return runs


def gaps(buys):
    """(end_time, length) of every wait between two purchases, plus the open wait at the end of the run."""
    out, prev = [], 0
    for b in buys:
        out.append((b, b - prev))
        prev = b
    out.append((END, END - prev))
    return out


def med(v):
    v = [x for x in v if x is not None]
    return statistics.median(v) if v else None


def main():
    runs = load()
    by = defaultdict(list)
    for r in runs:
        by[r["persona"]].append(r)
    personas = sorted(by, key=lambda p: -sum(str(REGIONS) in r["s"]["region_unlock_sec"] for r in by[p]) * 100
                      - med([r["s"]["checkpoints"]["480"]["region"] for r in by[p]]))
    OUT.mkdir(parents=True, exist_ok=True)
    study = {}

    # 1. median time to each region, lines
    fig, ax = plt.subplots(figsize=(10, 5.5))
    for i, p in enumerate(personas):
        xs, ys = [], []
        for k in range(2, REGIONS + 1):  # region 1 is open at 0:00
            got = [r["s"]["region_unlock_sec"].get(str(k)) for r in by[p]]
            got = [g for g in got if g is not None]
            if len(got) * 2 >= len(by[p]):  # only while at least half the seeds got there
                xs.append(k)
                ys.append(max(statistics.median(got), 1) / 3600)
        ax.plot(xs, ys, marker="o", markersize=3, label=p, **style(i))
    for target, region, txt in ((55 / 60, 8, "target R8 ~55 min"), (3.5, 12, "target R12 ~3.5 h"), (7.8, 16, "target R16 ~7.8 h")):
        ax.plot([region], [target], marker="*", markersize=14, color="#7f7f7f", zorder=5)
        ax.annotate(txt, (region, target), textcoords="offset points", xytext=(-8, 8), ha="right", color=INK2)
    ax.set_yscale("log")
    ax.set_yticks([1 / 60, 5 / 60, 0.25, 0.5, 1, 2, 4, 8], ["1 min", "5 min", "15 min", "30 min", "1 h", "2 h", "4 h", "8 h"])
    ax.set_xticks(range(2, REGIONS + 1))
    ax.set_xlabel("region (region 1 is open from the start)")
    ax.set_ylabel("time played when the region opens (log)")
    ax.set_title("Median time to open each region, by persona (line stops when fewer than half the seeds got there)", loc="left")
    ax.legend(ncol=2, fontsize=8, frameon=False, loc="upper left")
    fig.tight_layout()
    fig.savefig(OUT / "study_region_lines.png", dpi=120)
    plt.close(fig)

    # 2. longest wait per hour, box plot per persona (small multiples)
    cols, rows = 4, (len(personas) + 3) // 4
    fig, axes = plt.subplots(rows, cols, figsize=(14, 2.7 * rows), sharex=True, sharey=True, squeeze=False)
    worst_hour = {}
    for i, p in enumerate(personas):
        ax = axes[i // cols][i % cols]
        data = []
        for h in range(HOURS):
            vals = []
            for r in by[p]:
                g = [ln for end, ln in gaps(r["buys"]) if h * 3600 < end <= (h + 1) * 3600]
                vals.append(max(g) / 60 if g else 60)  # no purchase in the hour = at least 60 min
            data.append(vals)
        worst_hour[p] = [round(statistics.median(v), 1) for v in data]
        bp = ax.boxplot(data, whis=(0, 100), widths=0.6, patch_artist=True, showfliers=False)
        for b in bp["boxes"]:
            b.set(facecolor="#cfe5f5", edgecolor=INK2)
        for m in bp["medians"]:
            m.set(color="#0072B2", linewidth=2)
        ax.axhline(10, color="#D55E00", linestyle="--", linewidth=1)
        ax.set_yscale("log")
        ax.set_yticks([0.5, 1, 2, 5, 10, 20, 60], ["0.5", "1", "2", "5", "10", "20", "60"])
        ax.set_title(p, loc="left", fontsize=10)
        if i % cols == 0:
            ax.set_ylabel("longest wait (min, log)")
        if i // cols == rows - 1:
            ax.set_xticks(range(1, HOURS + 1), [f"h{h + 1}" for h in range(HOURS)])
            ax.set_xlabel("hour of play")
    for j in range(len(personas), rows * cols):
        axes[j // cols][j % cols].axis("off")
    fig.suptitle("Longest wait between two purchases in each hour (box = 20 seeds, whiskers = min-max; red line = 10 min)",
                 x=0.01, ha="left")
    fig.tight_layout()
    fig.savefig(OUT / "study_wait_by_hour.png", dpi=120)
    plt.close(fig)
    study["median_longest_wait_min_by_hour"] = worst_hour

    # 3. purchase rate over time
    bins = [(0, 10), (10, 20), (20, 30), (30, 45), (45, 60), (60, 90), (90, 120), (120, 180), (180, 240), (240, 300),
            (300, 360), (360, 420), (420, 480)]
    fig, ax = plt.subplots(figsize=(10, 5))
    rate = {}
    for i, p in enumerate(personas):
        ys = []
        for a, b in bins:
            ys.append(statistics.median([sum(a * 60 <= t < b * 60 for t in r["buys"]) for r in by[p]]) * 60 / (b - a))
        rate[p] = [round(y, 1) for y in ys]
        ax.plot([(a + b) / 2 for a, b in bins], [max(y, 0.5) for y in ys], marker="o", markersize=3, label=p, **style(i))
    ax.set_xscale("log")
    ax.set_yscale("log")
    ax.set_xticks([5, 15, 30, 60, 120, 240, 480], ["5 min", "15 min", "30 min", "1 h", "2 h", "4 h", "8 h"])
    ax.set_yticks([0.5, 1, 2, 5, 10, 20, 50, 100, 300], ["<=0.5", "1", "2", "5", "10", "20", "50", "100", "300"])
    ax.set_xlabel("time played (log; each point is a window: 10 min early, then 15, 30 and 60 min)")
    ax.set_ylabel("purchases per hour (median of seeds, log)")
    ax.set_title("Purchase rate over time", loc="left")
    ax.legend(ncol=2, fontsize=8, frameon=False)
    fig.tight_layout()
    fig.savefig(OUT / "study_purchase_rate.png", dpi=120)
    plt.close(fig)
    study["purchases_per_hour"] = {"bins_min": bins, "by_persona": rate}

    # 4. rarity share over time: best of 8 (optimal) vs random pick of 4 (casual)
    rcolors = plt.get_cmap("viridis")([i / 6 for i in range(7)])
    edges = [0, 10, 20, 30, 60, 90, 120, 180, 240, 300, 360, 420, 480]
    fig, axes = plt.subplots(1, 2, figsize=(13, 4.6), sharey=True)
    shares = {}
    for ax, p, label in ((axes[0], "optimal", "optimal: taps the best of 8 fish seen"),
                         (axes[1], "casual", "casual: taps a random one of 4 fish seen")):
        mat = []
        for a, b in zip(edges, edges[1:]):
            c = Counter(rar for r in by[p] for t, rar in r["catches"] if a * 60 <= t < b * 60)
            tot = sum(c.values()) or 1
            mat.append([c[k] / tot for k in RARITIES])
        xs = [(a + b) / 2 for a, b in zip(edges, edges[1:])]
        ax.stackplot(xs, *zip(*mat), labels=RARITIES, colors=rcolors, alpha=0.95)
        ax.set_xscale("log")
        ax.set_xticks([5, 15, 30, 60, 120, 240, 480], ["5m", "15m", "30m", "1h", "2h", "4h", "8h"])
        ax.set_xlim(xs[0], xs[-1])
        ax.set_ylim(0, 1)
        ax.set_title(label, loc="left")
        ax.set_xlabel("time played (log)")
        shares[p] = {f"{a}-{b}": dict(zip(RARITIES, [round(x, 3) for x in row])) for (a, b), row in
                     zip(zip(edges, edges[1:]), mat)}
    axes[0].set_ylabel("share of catches")
    axes[0].yaxis.set_major_formatter(matplotlib.ticker.PercentFormatter(1))
    axes[1].legend(loc="center left", bbox_to_anchor=(1.01, 0.5), frameon=False, reverse=True)
    fig.suptitle("Share of catches by rarity over time (20 seeds pooled)", x=0.01, ha="left")
    fig.tight_layout()
    fig.savefig(OUT / "study_rarity_share.png", dpi=120)
    plt.close(fig)
    study["rarity_share"] = shares

    # 5. income per second over time, log
    fig, ax = plt.subplots(figsize=(10, 5.5))
    for i, p in enumerate(personas):
        by_t = defaultdict(list)
        for r in by[p]:
            for t, v in r["income"]:
                by_t[t].append(v)
        ts = sorted(by_t)
        ax.plot([t / 3600 for t in ts], [max(statistics.median(by_t[t]), 1) for t in ts], label=p, **style(i))
    ax.set_yscale("log")
    ax.set_xlabel("hours played")
    ax.set_ylabel("income, coins per second (median of seeds, log)")
    ax.set_title("Income per second over time", loc="left")
    ax.legend(ncol=2, fontsize=8, frameon=False, loc="lower right")
    fig.tight_layout()
    fig.savefig(OUT / "study_income.png", dpi=120)
    plt.close(fig)

    # 6. heatmap: share of seeds that opened each region by 8 h
    mat = [[sum(str(k) in r["s"]["region_unlock_sec"] for r in by[p]) / len(by[p]) for k in range(1, REGIONS + 1)]
           for p in personas]
    fig, ax = plt.subplots(figsize=(11, 0.42 * len(personas) + 1.8))
    im = ax.imshow(mat, cmap="Blues", vmin=0, vmax=1, aspect="auto")
    ax.set_yticks(range(len(personas)), personas)
    ax.set_xticks(range(REGIONS), [str(k) for k in range(1, REGIONS + 1)])
    ax.grid(False)
    for i, row in enumerate(mat):
        for j, v in enumerate(row):
            ax.text(j, i, f"{v:.0%}", ha="center", va="center", fontsize=7, color="white" if v > 0.6 else INK)
    ax.set_xlabel("region")
    ax.set_title("Share of the 20 seeds that opened each region within 8 hours", loc="left")
    cb = fig.colorbar(im, ax=ax, fraction=0.025)
    cb.ax.yaxis.set_major_formatter(matplotlib.ticker.PercentFormatter(1))
    fig.tight_layout()
    fig.savefig(OUT / "study_reach_heatmap.png", dpi=120)
    plt.close(fig)

    # key numbers per persona
    table = {}
    for p in personas:
        rs = by[p]

        def unlock(k):
            got = [r["s"]["region_unlock_sec"].get(str(k)) for r in rs]
            return {"median_min": med([g / 60 for g in got if g is not None]), "share": sum(g is not None for g in got) / len(rs)}

        pre_last = []
        for r in rs:
            last = r["s"]["region_unlock_sec"].get(str(REGIONS), END)
            pre_last.append(max([ln for end, ln in gaps(r["buys"]) if end <= last] or [0]) / 60)
        early = Counter(rar for r in rs for t, rar in r["catches"] if t < 1800)
        etot = sum(early.values()) or 1
        table[p] = {
            "R5": unlock(5), "R8": unlock(8), "R12": unlock(12), "R16": unlock(16),
            "longest_wait_min": med([r["s"]["longest_gap_sec"] / 60 for r in rs]),
            "longest_wait_before_last_region_min": med(pre_last),
            "share_runs_wait_over_10min_before_last_region": sum(x > 10 for x in pre_last) / len(rs),
            "purchases": med([r["s"]["purchases_total"] for r in rs]),
            "income_8h": med([r["s"]["final"]["income_per_s"] for r in rs]),
            "final_region": med([r["s"]["final"]["region"] for r in rs]),
            "first30_mythic_plus": (early["Mythic"] + early["Secret"]) / etot,
            "first30_legendary_plus": (early["Legendary"] + early["Mythic"] + early["Secret"]) / etot,
            "first30_common": early["Common"] / etot,
            "secrets_per_run": med([sum(rar == "Secret" for _, rar in r["catches"]) for r in rs]),
            "first_secret_min": med([min([t for t, rar in r["catches"] if rar == "Secret"], default=None) and
                                     min(t for t, rar in r["catches"] if rar == "Secret") / 60 for r in rs]),
            "buys_at_first_catch_second": med([sum(t == r["buys"][0] for t in r["buys"]) if r["buys"] else 0 for r in rs]),
            "first_buy_sec": med([r["buys"][0] if r["buys"] else None for r in rs]),
            "buys_first_10min": med([sum(t < 600 for t in r["buys"]) for r in rs]),
            "casts": med([r["s"]["final"]["casts"] for r in rs]),
        }
    study["personas"] = table
    (OUT / "study.json").write_text(json.dumps(study, indent=1), encoding="utf-8")
    print(json.dumps(table, indent=0)[:200], "...")
    print(f"wrote 6 study plots and study.json to {OUT}")


def inline(s):
    s = html.escape(s, quote=False)
    s = re.sub(r"`([^`]+)`", r"<code>\1</code>", s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    return s


def to_html():
    """Minimal Markdown (headings, lists, tables, images, paragraphs) to one self-contained HTML page."""
    md = (OUT / "REPORT.md").read_text(encoding="utf-8").splitlines()
    body, i = [], 0
    while i < len(md):
        line = md[i]
        img = re.match(r"!\[(.*)\]\((.+)\)", line)
        if img:
            data = base64.b64encode((OUT / img.group(2)).read_bytes()).decode()
            body.append(f'<figure><img alt="{html.escape(img.group(1))}" src="data:image/png;base64,{data}"></figure>')
        elif line.startswith("#"):
            n = len(line) - len(line.lstrip("#"))
            body.append(f"<h{n}>{inline(line[n:].strip())}</h{n}>")
        elif line.startswith("|"):
            rows = []
            while i < len(md) and md[i].startswith("|"):
                rows.append([c.strip() for c in md[i].strip("|").split("|")])
                i += 1
            i -= 1
            head, rest = rows[0], [r for r in rows[1:] if not set("".join(r)) <= set("-: ")]
            t = "<table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in head) + "</tr></thead><tbody>"
            t += "".join("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>" for r in rest)
            body.append(t + "</tbody></table>")
        elif re.match(r"\s*(- |\d+\. )", line):
            tag = "ol" if re.match(r"\s*\d+\. ", line) else "ul"
            items = []
            while i < len(md) and re.match(r"\s*(- |\d+\. )", md[i]):
                items.append(re.sub(r"^\s*(- |\d+\. )", "", md[i]))
                i += 1
                while i < len(md) and md[i].startswith("   ") and md[i].strip():
                    items[-1] += " " + md[i].strip()
                    i += 1
            i -= 1
            body.append(f"<{tag}>" + "".join(f"<li>{inline(x)}</li>" for x in items) + f"</{tag}>")
        elif line.strip().startswith("*") and line.strip().endswith("*") and not line.strip().startswith("**"):
            body.append(f'<p class="cap">{inline(line.strip().strip("*"))}</p>')
        elif line.strip():
            body.append(f"<p>{inline(line)}</p>")
        i += 1
    css = """body{font:15px/1.5 system-ui,sans-serif;max-width:1100px;margin:2rem auto;padding:0 1rem;color:#191919}
table{border-collapse:collapse;margin:1rem 0;font-size:13px}th,td{border:1px solid #ccc;padding:4px 8px;text-align:left}
th{background:#f2f2f2}img{max-width:100%;border:1px solid #eee}figure{margin:1rem 0 0}.cap{color:#555;margin-top:.2rem}
code{background:#f4f4f4;padding:0 3px}h1,h2,h3{line-height:1.2}"""
    page = f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Lets Go Fishing playtest study</title><style>{css}</style></head><body>{"".join(body)}</body></html>'
    (OUT / "REPORT.html").write_text(page, encoding="utf-8")
    print(f"wrote {OUT / 'REPORT.html'} ({len(page) // 1024} KB)")


if __name__ == "__main__":
    to_html() if sys.argv[1:] == ["html"] else main()
