# Coin prices as a spreadsheet you can edit.
#   python tools/gold_sheet.py export   docs/GOLD_PRICES.csv -> docs/GOLD_PRICES.xlsx (run `lune run tools/gold_sheet.luau` first)
#   python tools/gold_sheet.py import [file.xlsx]   the yellow Price column (docs/GOLD_PRICES.xlsx) -> src/shared/Config/Economy.luau
#   python tools/gold_sheet.py check    self-test of the price reader
# Only the Price column is read back: 25000, 25,000, 25k and 1.5QA all work. Any problem stops the import and writes nothing.
# The number of rows per item must stay the same (add or remove levels in Economy.luau itself).
import csv
import os
import re
import sys
from decimal import Decimal

from openpyxl import Workbook, load_workbook
from openpyxl.styles import Font, PatternFill

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CSV, XLSX = os.path.join(ROOT, "docs", "GOLD_PRICES.csv"), os.path.join(ROOT, "docs", "GOLD_PRICES.xlsx")
LUAU = os.path.join(ROOT, "src", "shared", "Config", "Economy.luau")
PRICE = 5  # column E


def export():
    wb = Workbook()
    ws = wb.active
    ws.title = "Gold prices"
    for r, row in enumerate(csv.reader(open(CSV, encoding="utf-8")), 1):
        row[4] = int(row[4]) if r > 1 else "Price (EDIT THIS)"
        row[2:4] = [int(v) if r > 1 else v for v in row[2:4]]
        ws.append(row)
        ws.cell(r, PRICE).fill = PatternFill("solid", start_color="FFF2A8")
        ws.cell(r, PRICE).number_format = "#,##0"
    for c in ws[1]:
        c.font = Font(bold=True)
    for col, width in zip("ABCDEFG", (30, 26, 11, 9, 34, 14, 36)):
        ws.column_dimensions[col].width = width
    ws.freeze_panes = "A2"
    wb.save(XLSX)
    print("wrote", XLSX)


SUFFIX = {"": 1, "K": 10**3, "M": 10**6, "B": 10**9, "T": 10**12, "QA": 10**15, "QI": 10**18, "SX": 10**21}
NUMBER = re.compile(r"(\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:\.\d+)?(?:E[+-]?\d+)?)\s*(K|M|B|T|QA|QI|SX|)")


def number(v):
    """What was typed -> exact whole coins (Decimal: a float is wrong above 2^53). None = not readable."""
    m = NUMBER.fullmatch(str(v).strip().upper())
    n = m and Decimal(m[1].replace(",", "")) * SUFFIX[m[2]]
    return int(n) if m and n == int(n) else None


def shown(n):
    """n as the short column shows it: cut to 2 decimals of its suffix."""
    unit = 1000 ** ((len(str(n)) - 1) // 3)
    return n * 100 // unit * unit // 100


def read_sheet(rows, exported):
    """{where: [price]} and the problems found. exported = {(where, to level): short text} before the user edited it."""
    groups, problems, last = {}, [], {}
    for r, row in enumerate(rows, 2):
        if not any(v is not None for v in row):
            continue  # a cleared row: the row count check names the item
        item, where, _, to, price, short = row[:6]
        at = f"row {r}, {item} level {to}"
        n = None if price is None else number(price)
        if not where:
            problems.append(f"{at}: the 'Where to edit' column is empty")
            continue
        groups.setdefault(where, []).append(n)
        if n is None:
            problems.append(f"{at}: the price is " + ("blank" if price is None else f"not readable: {price!r} (type 25000 or 25K)"))
            continue
        if n <= last.get(where, 0):
            problems.append(f"{at}: the price {n:,} must be higher than the one before it ({last.get(where, 0):,})")
        last[where] = n
        was = exported.get((where, str(to).removesuffix(".0")))
        if short is not None and was is not None and number(short) != number(was):
            typed = number(short)
            if typed is None or shown(typed) != shown(n):
                problems.append(f"{at}: Price (short) was changed to {short} but Price says {n:,}. Type the new price in the yellow Price column")
    problems += [f"{w}: every row of this item is gone from the sheet" for w in {k[0]: 0 for k in exported} if w not in groups]
    return groups, problems


def stop(problems):
    sys.exit("NOTHING WAS IMPORTED. Fix this in the sheet and run import again:\n  " + "\n  ".join(problems))


def literal(old, price):
    """An unchanged price keeps its text (so a re-import changes nothing); a new one is a plain exact integer."""
    return old if Decimal(old) == price else str(price)


def same_count(where, want, got):
    if want != got:
        stop([f"{where}: the sheet has {got} rows, Economy.luau has {want} levels. Add or remove levels in Economy.luau first"])


def block(src, start_pat, after=0):
    """(start, end) of the { ... } that follows start_pat."""
    m = re.compile(start_pat, re.M).search(src, after)
    if not m:
        stop([f"{start_pat} not found in Economy.luau (was the 'Where to edit' column changed?)"])
    i = depth = m.end() - 1
    depth = 0
    while True:
        depth += {"{": 1, "}": -1}.get(src[i], 0)
        if depth == 0:
            return m.end(), i
        i += 1


def imp():
    path = sys.argv[2] if len(sys.argv) > 2 else XLSX
    exported = {(row[1], row[3]): row[5] for row in list(csv.reader(open(CSV, encoding="utf-8")))[1:]}
    rows = list(load_workbook(path, data_only=True).active.iter_rows(values_only=True))[1:]
    groups, problems = read_sheet(rows, exported)
    if problems:
        stop(problems)
    src = open(LUAU, encoding="utf-8", newline="").read()
    up0, up1 = block(src, r"^\tupgrades = \{")
    for where, prices in groups.items():
        m = re.fullmatch(r"upgrades\.(\w+)\.prices", where)
        if m:
            a, _ = block(src, r"^\t\t%s = \{" % m.group(1), up0 - 20)
            assert a < up1
            s, e = block(src, r"prices = \{", a)
            old = re.findall(r"[\d.e+]+", src[s:e])
            same_count(where, len(old), len(prices))
            it = iter(prices)
            body = re.sub(r"[\d.e+]+", lambda m: literal(m[0], next(it)), src[s:e])
        else:
            name = where.split("[")[0]  # pond / rods: one `price = N` per line, the first (free) one is not in the sheet
            s, e = block(src, r"^\t%s = \{" % name)
            old = re.findall(r"price = [\d.e+]+", src[s:e])
            same_count(where, len(old) - 1, len(prices))
            it = iter([int(old[0].split(" = ")[1])] + prices)
            body = re.sub(r"price = [\d.e+]+", lambda m: "price = " + literal(m[0].split(" = ")[1], next(it)), src[s:e])
        src = src[:s] + body + src[e:]
        up0, up1 = block(src, r"^\tupgrades = \{")
        print(where, len(prices), "prices")
    open(LUAU, "w", encoding="utf-8", newline="").write(src)


def check():
    for typed, want in {"25k": 25000, "1QA": 10**15, "10m": 10**7, "1Sx": 10**21, "1.5 Qi": 15 * 10**17, "1,000": 1000, 25: 25, 500.0: 500}.items():
        assert number(typed) == want, typed
    assert number(9.5e19) == 95 * 10**18 and number(2**53 + 1) == 2**53 + 1
    for bad in ("", "abc", "1,5M", "-5", "2.5", "10x", "#REF!"):
        assert number(bad) is None, bad
    exported = {("p", "1"): "1K", ("p", "2"): "2K"}
    problems = lambda *cells: read_sheet([("Hook", "p", i, i + 1, *c) for i, c in enumerate(cells)], exported)[1]
    assert not problems(("1k", "1K"), (2000.0, "2K"))
    assert not problems((1500, "1K"), (3000, "3k"))  # only Price edited; both edited the same way
    for cells, say in (
        [((None, "1K"), (2000, "2K")), "row 2, Hook level 1: the price is blank"],
        [((1000, "1K"), ("two", "2K")), "row 3, Hook level 2: the price is not readable"],
        [((1000, "1K"), (1000, "2K")), "must be higher"],
        [((1000, "1K"), (2000, "5K")), "Price (short) was changed to 5K"],
    ):
        found = problems(*cells)
        assert len(found) == 1 and say in found[0], found
    assert literal("1e+21", 10**21) == "1e+21" and literal("5", 95 * 10**18) == "95000000000000000000"
    print("price reader ok")


if __name__ == "__main__":
    {"export": export, "import": imp, "check": check}[sys.argv[1]]()
