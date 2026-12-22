# Fish incomes as a spreadsheet you can edit.
#   python tools/income_sheet.py export          src/shared/Config/Species.luau -> docs/FISH_INCOME.xlsx
#   python tools/income_sheet.py import [xlsx]   the yellow Income column -> Species.luau (25k, 1.5M, 1Qa ... work)
# Fish are matched by id (column C), so rows may be sorted. A fish with a missing row keeps its income.
import os
import re
import sys

from openpyxl import Workbook, load_workbook
from openpyxl.styles import Font, PatternFill

from gold_sheet import ROOT, literal, number, stop

XLSX = os.path.join(ROOT, "docs", "FISH_INCOME.xlsx")
LUAU = os.path.join(ROOT, "src", "shared", "Config", "Species.luau")
# a region comment, or one species up to its income
ENTRY = re.compile(r'^\t-- (?P<region>.+?)\r?$|^\t\tid = "(?P<id>\w+)",\s+name = "(?P<name>[^"]+)",\s+rarity = "(?P<rarity>\w+)",\s+baseIncome = (?P<income>[\d.e+]+)', re.M)


def fish(src):
    region, out = None, []
    for m in ENTRY.finditer(src):
        if m["region"]:
            region = m["region"]
        else:
            out.append((region, m))
    assert len(out) == len(re.findall(r"^\t\tbaseIncome = ", src, re.M)), "a species was not read"
    return out


def read():
    return open(LUAU, encoding="utf-8", newline="").read()


def export():
    wb = Workbook()
    ws = wb.active
    ws.title = "Fish income"
    ws.append(["Region", "Fish", "Id (do not change)", "Rarity", "Income per second (EDIT THIS)", "Shiny (x3)", "Prismatic (x10)"])
    for r, (region, m) in enumerate(fish(read()), 2):
        ws.append([region, m["name"], m["id"], m["rarity"], number(m["income"]), f"=E{r}*3", f"=E{r}*10"])
        for c in "EFG":
            ws[f"{c}{r}"].number_format = "#,##0"
    for c in ws["E"]:
        c.fill = PatternFill("solid", start_color="FFF2A8")
    for c in ws[1]:
        c.font = Font(bold=True)
    for col, width in zip("ABCDEFG", (22, 24, 24, 12, 32, 20, 20)):
        ws.column_dimensions[col].width = width
    ws.freeze_panes = "A2"
    ws.auto_filter.ref = ws.dimensions
    wb.save(XLSX)
    print("wrote", ws.max_row - 1, "fish to", XLSX)


def imp():
    src = read()
    all_fish = fish(src)
    known = {m["id"] for _, m in all_fish}
    new, problems = {}, []
    path = sys.argv[2] if len(sys.argv) > 2 else XLSX
    for r, row in enumerate(load_workbook(path, data_only=True).active.iter_rows(min_row=2, max_col=5, values_only=True), 2):
        if not any(v is not None for v in row):
            continue
        _, name, fid, _, income = row
        n = None if income is None else number(income)
        if fid not in known or fid in new:
            problems.append(f"row {r}, {name}: the id {fid!r} is " + ("there twice" if fid in new else "not a fish in the game"))
        elif not n:
            problems.append(f"row {r}, {name}: the income must be a whole number above 0, not {income!r}")
        new[fid] = n
    if problems:
        stop(problems)
    # warnings only: the incomes are the user's call
    for (ra, a), (rb, b) in zip(all_fish, all_fish[1:]):
        x, y = (new.get(m["id"]) or number(m["income"]) for m in (a, b))
        if ra == rb and y <= x:
            print(f"note: {ra}: {b['name']} ({b['rarity']}, {y:,}) earns no more than {a['name']} ({a['rarity']}, {x:,})")
    changed = 0
    for _, m in reversed(all_fish):
        n = new.get(m["id"])
        if n and n != number(m["income"]):
            s, e = m.span("income")
            src = src[:s] + literal(m["income"], n) + src[e:]
            changed += 1
            print(f"{m['name']}: {number(m['income']):,} -> {n:,}")
    open(LUAU, "w", encoding="utf-8", newline="").write(src)
    print(changed, "incomes changed")


{"export": export, "import": imp}[sys.argv[1]]()
