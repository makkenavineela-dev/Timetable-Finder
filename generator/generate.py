"""
6th semester timetable generator (subjects and times only - no faculty, no rooms).

Uses Google OR-Tools CP-SAT. Reads generator/config.json, writes generator/output/:
    timetable.json   every class: section, day, periods, course, type   (machine readable / Neo4j import)
    timetable.csv    the same as a table
    timetables.xlsx  one sheet per section in the college layout + an all-sections sheet + the check report
    timetables.html  viewer: open it in a browser

Run:
    python generator/generate.py              build a new timetable
    python generator/generate.py --repair     keep the last timetable (output/timetable.json) and move
                                              as few classes as possible - use after changing PE slots,
                                              locks or blocked periods in config.json
    python generator/generate.py --config other.json --out other_output
"""
import argparse
import csv
import json
import sys
import time
from collections import defaultdict
from pathlib import Path

from ortools.sat.python import cp_model

HERE = Path(__file__).resolve().parent


# ---------------------------------------------------------------------------
# Problem data
# ---------------------------------------------------------------------------
class Problem:
    def __init__(self, cfg):
        self.cfg = cfg
        self.days = [d for d in cfg["days"] if d.get("working", True)]
        self.day_ids = [d["id"] for d in self.days]
        self.day_pen = {d["id"]: d.get("penalty", 0) for d in self.days}
        self.periods = cfg["periods"]
        self.pnums = [p["n"] for p in self.periods]
        self.pinfo = {p["n"]: p for p in self.periods}

        # A segment is a run of back-to-back periods; a block never leaves its segment.
        self.segment = {}
        seg, prev_end = 0, None
        for p in self.periods:
            if prev_end is not None and p["start"] != prev_end:
                seg += 1
            self.segment[p["n"]] = seg
            prev_end = p["end"]

        prefix = cfg.get("section_prefix", "")
        self.sections = []
        for cl, letters in cfg["clusters"].items():
            for i, letter in enumerate(letters, 1):
                self.sections.append({"id": f"{prefix}{letter}", "letter": letter, "cluster": cl,
                                      "cluster_code": f"{prefix}{cl}{i}"})
        self.sections.sort(key=lambda s: s["id"])
        self.section_ids = [s["id"] for s in self.sections]
        self.section_by_id = {s["id"]: s for s in self.sections}

        # Fixed common slots (PE): every section, set by hand.
        self.fixed = {}  # (day, period) -> fixed slot definition
        for fx in cfg.get("fixed_common_slots", []):
            for day, p in fx["slots"]:
                if day not in self.day_ids:
                    sys.exit(f"Fixed slot {fx['short']} uses {day}, which is not a working day.")
                if p not in self.pinfo:
                    sys.exit(f"Fixed slot {fx['short']} uses period {p}, which does not exist.")
                if (day, p) in self.fixed:
                    sys.exit(f"Two fixed slots share {day} P{p}.")
                self.fixed[(day, p)] = fx

        # Blocked periods per section
        self.blocked = defaultdict(set)  # section -> {(day, p)}
        for b in cfg.get("blocked", []):
            secs = b.get("sections", "ALL")
            secs = self.section_ids if secs == "ALL" else secs
            for s in secs:
                for p in b["periods"]:
                    self.blocked[s].add((b["day"], p))

        # Items: one per section + course + type, with how many weekly classes of what length.
        self.items = []
        for s in self.section_ids:
            for c in cfg["courses"]:
                if not c.get("schedule", True):
                    continue
                for typ, rule in cfg["ltp_rules"].items():
                    credits = c.get(typ, 0)
                    if not credits:
                        continue
                    length = rule["periods_per_class"]
                    count = credits * rule["periods_per_credit"] // length
                    self.items.append({
                        "key": (s, c["short"], typ), "section": s, "short": c["short"], "code": c["code"],
                        "name": c["name"], "type": typ, "length": length, "count": count,
                        "label": rule["label"].format(short=c["short"]),
                    })
            for a in cfg.get("activities", []):
                self.items.append({
                    "key": (s, a["short"], "A"), "section": s, "short": a["short"], "code": a["code"],
                    "name": a["label"], "type": "A", "length": a.get("length", 1), "count": a["classes"],
                    "label": a["label"],
                })
        self.item_by_key = {it["key"]: it for it in self.items}

    def block(self, p, length):
        """Periods of a block that starts at p, or None if it would cross a break or the end of day."""
        idx = self.pnums.index(p)
        cells = self.pnums[idx:idx + length]
        if len(cells) < length or len({self.segment[q] for q in cells}) > 1:
            return None
        return cells

    def starts(self, item):
        """Every (day, first period) where this item may start."""
        out = []
        for d in self.day_ids:
            for p in self.pnums:
                cells = self.block(p, item["length"])
                if cells is None:
                    continue
                if any((d, q) in self.fixed or (d, q) in self.blocked[item["section"]] for q in cells):
                    continue
                out.append((d, p))
        return out


# ---------------------------------------------------------------------------
# CP-SAT model
# ---------------------------------------------------------------------------
def build_and_solve(pb, previous=None):
    cfg, lim, w = pb.cfg, pb.cfg["limits"], pb.cfg["weights"]
    m = cp_model.CpModel()
    y = {}                                   # (item key, day, start) -> Bool
    cover = defaultdict(list)                # (section, day, period) -> [y]
    same_class = defaultdict(list)           # (short, type, day, period) -> [y]   across sections
    labs = defaultdict(list)                 # (day, period) -> [y]                   across sections
    cost = []

    for it in pb.items:
        st = pb.starts(it)
        if len(st) < it["count"]:
            sys.exit(f"{it['section']} {it['label']}: needs {it['count']} classes but only {len(st)} places are possible.")
        per_day = defaultdict(list)
        for d, p in st:
            v = m.NewBoolVar(f"{it['section']}_{it['short']}_{it['type']}_{d}_{p}")
            y[(it["key"], d, p)] = v
            per_day[d].append(v)
            cells = pb.block(p, it["length"])
            for q in cells:
                cover[(it["section"], d, q)].append(v)
                if it["type"] != "A":
                    same_class[(it["short"], it["type"], d, q)].append(v)
                if it["type"] == "P":
                    labs[(d, q)].append(v)
            # where-it-sits cost: period penalties + day penalty, for every period it uses
            c = sum(pb.pinfo[q].get("penalty", 0) + pb.day_pen[d] for q in cells)
            if c:
                cost.append(c * v)
        m.Add(sum(v for (k, _, _), v in y.items() if k == it["key"]) == it["count"])
        for d, vs in per_day.items():
            m.Add(sum(vs) <= lim.get("max_same_class_per_day", 1))

    # Locks: classes placed by hand
    for lk in cfg.get("locks", []):
        key = (lk["section"], lk["course"], lk["type"])
        if key not in pb.item_by_key:
            sys.exit(f"Lock {lk}: section {lk['section']} has no {lk['course']} {lk['type']} class.")
        v = y.get((key, lk["day"], lk["period"]))
        if v is None:
            sys.exit(f"Lock {lk}: that class cannot start at {lk['day']} P{lk['period']} (break, PE slot or blocked).")
        m.Add(v == 1)

    # Section occupancy: one class per period. o = 1 when the section is busy (fixed slots count).
    occ = {}
    for s in pb.section_ids:
        for d in pb.day_ids:
            for q in pb.pnums:
                o = m.NewBoolVar(f"o_{s}_{d}_{q}")
                if (d, q) in pb.fixed:
                    m.Add(o == 1)
                else:
                    m.Add(sum(cover[(s, d, q)]) == o)
                occ[(s, d, q)] = o

    # Across sections: same course class in one period (teacher-availability proxy) and labs at once.
    caps = lim["max_sections_same_class_per_period"]
    for (short, typ, d, q), vs in same_class.items():
        if typ in caps and len(vs) > caps[typ]:
            m.Add(sum(vs) <= caps[typ])
    for (d, q), vs in labs.items():
        if len(vs) > lim["max_sections_in_labs_per_period"]:
            m.Add(sum(vs) <= lim["max_sections_in_labs_per_period"])

    # Per section and day: load limit, gaps, single-class days, heavy days, same course twice.
    for s in pb.section_ids:
        for d in pb.day_ids:
            os_ = [occ[(s, d, q)] for q in pb.pnums]
            load = sum(os_)
            m.Add(load <= lim["max_periods_per_day"])
            n = len(os_)
            for i in range(1, n - 1):
                before, after = m.NewBoolVar(""), m.NewBoolVar("")
                m.AddMaxEquality(before, os_[:i])
                m.AddMaxEquality(after, os_[i + 1:])
                gap = m.NewBoolVar(f"gap_{s}_{d}_{i}")
                m.Add(gap >= before + after - 1 - os_[i])
                cost.append(w["gap_period"] * gap)
            single = m.NewBoolVar("")
            m.Add(load == 1).OnlyEnforceIf(single)
            m.Add(load != 1).OnlyEnforceIf(single.Not())
            cost.append(w["single_class_day"] * single)
            over = m.NewIntVar(0, len(pb.pnums), "")
            m.Add(over >= load - w["day_load_target"])
            cost.append(w["day_load_above"] * over)
            for c in cfg["courses"]:
                vs = [v for (k, dd, _), v in y.items() if dd == d and k[0] == s and k[1] == c["short"]]
                if len(vs) > 1:
                    extra = m.NewIntVar(0, len(vs), "")
                    m.Add(extra >= sum(vs) - 1)
                    cost.append(w["same_course_twice_a_day"] * extra)

    # Repair mode: every class not where it was last time costs extra.
    if previous:
        kept = {(tuple(c["key"]), c["day"], c["periods"][0]) for c in previous}
        for k, v in y.items():
            if k not in kept:
                cost.append(w["changed_class_in_repair"] * v)

    m.Minimize(sum(cost))
    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = lim["time_limit_seconds"]
    solver.parameters.num_workers = lim["workers"]
    t0 = time.time()
    status = solver.Solve(m)
    info = {
        "status": solver.StatusName(status),
        "objective": solver.ObjectiveValue() if status in (cp_model.OPTIMAL, cp_model.FEASIBLE) else None,
        "best_bound": solver.BestObjectiveBound() if status in (cp_model.OPTIMAL, cp_model.FEASIBLE) else None,
        "seconds": round(time.time() - t0, 1),
        "variables": len(y),
    }
    if status not in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        return None, info

    classes = []
    for (key, d, p), v in y.items():
        if solver.Value(v):
            classes.append(make_class(pb, pb.item_by_key[key], d, p))
    for (d, p), fx in pb.fixed.items():
        for s in pb.section_ids:
            classes.append({
                "key": [s, fx["short"], "E"], "section": s, "cluster": pb.section_by_id[s]["cluster"],
                "day": d, "periods": [p], "start": pb.pinfo[p]["start"], "end": pb.pinfo[p]["end"],
                "code": fx["code"], "short": fx["short"], "name": fx["name"], "type": "E",
                "label": fx["label"], "fixed": True,
            })
    order = {d: i for i, d in enumerate(pb.day_ids)}
    classes.sort(key=lambda c: (c["section"], order[c["day"]], c["periods"][0]))
    return classes, info


def make_class(pb, it, d, p):
    cells = pb.block(p, it["length"])
    locked = any(lk["section"] == it["section"] and lk["course"] == it["short"] and lk["type"] == it["type"]
                 and lk["day"] == d and lk["period"] == p for lk in pb.cfg.get("locks", []))
    return {
        "key": list(it["key"]), "section": it["section"], "cluster": pb.section_by_id[it["section"]]["cluster"],
        "day": d, "periods": cells, "start": pb.pinfo[cells[0]]["start"], "end": pb.pinfo[cells[-1]]["end"],
        "code": it["code"], "short": it["short"], "name": it["name"], "type": it["type"],
        "label": it["label"], "fixed": False, "locked": locked,
    }


# ---------------------------------------------------------------------------
# Independent check of the result (does not trust the model)
# ---------------------------------------------------------------------------
def validate(pb, classes):
    lim = pb.cfg["limits"]
    checks = []

    def check(name, problems):
        checks.append({"rule": name, "ok": not problems, "problems": problems[:20], "count": len(problems)})

    cnt = defaultdict(int)
    for c in classes:
        if not c["fixed"]:
            cnt[tuple(c["key"])] += 1
    check("Every course gets its weekly L-T-P classes",
          [f"{it['section']} {it['label']}: {cnt[it['key']]} of {it['count']}" for it in pb.items
           if cnt[it["key"]] != it["count"]])

    busy = defaultdict(list)
    for c in classes:
        for q in c["periods"]:
            busy[(c["section"], c["day"], q)].append(c["label"])
    check("A section has at most one class per period",
          [f"{s} {d} P{q}: {', '.join(v)}" for (s, d, q), v in busy.items() if len(v) > 1])

    check("Fixed PE slots are the same for every section and nothing else is there",
          [f"{s} {d} P{p}" for (d, p), fx in pb.fixed.items() for s in pb.section_ids
           if busy.get((s, d, p)) != [fx["label"]]])

    check("2-period classes are back to back and never cross tea or lunch",
          [f"{c['section']} {c['label']} {c['day']} {c['periods']}" for c in classes
           if pb.block(c["periods"][0], len(c["periods"])) != c["periods"]])

    check("Only working days and allowed periods",
          [f"{c['section']} {c['label']} {c['day']} P{q}" for c in classes for q in c["periods"]
           if c["day"] not in pb.day_ids or (c["day"], q) in pb.blocked[c["section"]]])

    per_day = defaultdict(int)
    for c in classes:
        if not c["fixed"]:
            per_day[(tuple(c["key"]), c["day"])] += 1
    check(f"At most {lim.get('max_same_class_per_day', 1)} class of the same course and type per day",
          [f"{k[0]} {k[1]}-{k[2]} {d}: {n}" for (k, d), n in per_day.items()
           if n > lim.get("max_same_class_per_day", 1)])

    load = defaultdict(int)
    for (s, d, q) in busy:
        load[(s, d)] += 1
    check(f"At most {lim['max_periods_per_day']} periods a day per section",
          [f"{s} {d}: {n}" for (s, d), n in load.items() if n > lim["max_periods_per_day"]])

    same = defaultdict(list)
    labs = defaultdict(list)
    for c in classes:
        if c["fixed"] or c["type"] == "A":
            continue
        for q in c["periods"]:
            same[(c["short"], c["type"], c["day"], q)].append(c["section"])
            if c["type"] == "P":
                labs[(c["day"], q)].append(c["section"])
    caps = lim["max_sections_same_class_per_period"]
    check("Same course class in one period: within the per-period limit",
          [f"{sh}-{t} {d} P{q}: {len(v)} sections" for (sh, t, d, q), v in same.items()
           if t in caps and len(v) > caps[t]])
    check(f"At most {lim['max_sections_in_labs_per_period']} sections in labs at once",
          [f"{d} P{q}: {len(v)} sections" for (d, q), v in labs.items()
           if len(v) > lim["max_sections_in_labs_per_period"]])

    lock_problems = []
    for lk in pb.cfg.get("locks", []):
        if not any(c["section"] == lk["section"] and c["short"] == lk["course"] and c["type"] == lk["type"]
                   and c["day"] == lk["day"] and c["periods"][0] == lk["period"] for c in classes):
            lock_problems.append(str(lk))
    check("Locked (hand-placed) classes are where you put them", lock_problems)

    # quality numbers (soft rules)
    gaps = 0
    for s in pb.section_ids:
        for d in pb.day_ids:
            used = [q for q in pb.pnums if (s, d, q) in busy]
            if used:
                gaps += sum(1 for q in pb.pnums if used[0] < q < used[-1] and (s, d, q) not in busy)
    stats = {
        "sections": len(pb.section_ids),
        "classes": len(classes),
        "free_periods_between_classes": gaps,
        "periods_on_saturday": sum(1 for (s, d, q) in busy if d == "SAT"),
        "periods_before_11_15": sum(1 for (s, d, q) in busy if q in (1, 2, 3)),
        "periods_after_16_45": sum(1 for (s, d, q) in busy if q == pb.pnums[-1]),
        "max_sections_in_labs_at_once": max((len(v) for v in labs.values()), default=0),
    }
    return checks, stats


# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------
def write_outputs(pb, classes, info, checks, stats, out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    meta = {
        "semester": pb.cfg["semester"],
        "generated": time.strftime("%Y-%m-%d %H:%M"),
        "solver": info, "stats": stats,
        "days": pb.days, "periods": pb.periods, "breaks": pb.cfg.get("breaks", []),
        "sections": pb.sections, "clusters": pb.cfg["clusters"],
        "courses": pb.cfg["courses"], "fixed_common_slots": pb.cfg.get("fixed_common_slots", []),
        "activities": pb.cfg.get("activities", []), "checks": checks,
    }
    data = {"meta": meta, "classes": classes}
    (out_dir / "timetable.json").write_text(json.dumps(data, indent=1), encoding="utf-8")

    with open(out_dir / "timetable.csv", "w", newline="", encoding="utf-8") as f:
        wr = csv.writer(f)
        wr.writerow(["section", "cluster", "day", "first_period", "periods", "start", "end",
                     "course_code", "short", "type", "label", "fixed", "locked"])
        for c in classes:
            wr.writerow([c["section"], c["cluster"], c["day"], c["periods"][0], len(c["periods"]),
                         c["start"], c["end"], c["code"], c["short"], c["type"], c["label"],
                         c["fixed"], c.get("locked", False)])

    write_excel(pb, classes, meta, out_dir / "timetables.xlsx")
    template = (HERE / "viewer_template.html").read_text(encoding="utf-8")
    html = template.replace("/*__DATA__*/null", json.dumps(data))
    (out_dir / "timetables.html").write_text(html, encoding="utf-8")


def grid_columns(pb):
    """Excel / viewer columns: periods with TEA and LUNCH columns in between."""
    cols = []
    breaks = {b["after"]: b for b in pb.cfg.get("breaks", [])}
    for p in pb.periods:
        cols.append(("P", p["n"], f"{p['start']}-{p['end']}"))
        if p["n"] in breaks:
            b = breaks[p["n"]]
            cols.append(("B", b["label"], f"{b['start']}-{b['end']}"))
    return cols


def write_excel(pb, classes, meta, path):
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
    from openpyxl.utils import get_column_letter

    fills = {"L": "DCEBFA", "T": "E4F4DD", "P": "FDE9D2", "E": "EDE1F7", "A": "F2F2F2"}
    thin = Side(style="thin", color="999999")
    border = Border(left=thin, right=thin, top=thin, bottom=thin)
    center = Alignment(horizontal="center", vertical="center", wrap_text=True)
    bold = Font(bold=True)
    head_fill = PatternFill("solid", fgColor="1F3864")
    head_font = Font(bold=True, color="FFFFFF")
    cols = grid_columns(pb)
    col_of = {c[1]: i + 2 for i, c in enumerate(cols) if c[0] == "P"}

    wb = Workbook()
    ws = wb.active
    ws.title = "Report"
    ws["A1"] = f"{pb.cfg['semester']}th semester timetable - generated {meta['generated']}"
    ws["A1"].font = Font(bold=True, size=14)
    r = 3
    for k, v in meta["solver"].items():
        ws.cell(r, 1, k).font = bold
        ws.cell(r, 2, str(v))
        r += 1
    r += 1
    for k, v in meta["stats"].items():
        ws.cell(r, 1, k.replace("_", " ")).font = bold
        ws.cell(r, 2, v)
        r += 1
    r += 1
    ws.cell(r, 1, "Rule").font = bold
    ws.cell(r, 2, "Result").font = bold
    ws.cell(r, 3, "Problems").font = bold
    r += 1
    for ch in meta["checks"]:
        ws.cell(r, 1, ch["rule"])
        cell = ws.cell(r, 2, "OK" if ch["ok"] else f"FAIL ({ch['count']})")
        cell.font = Font(bold=True, color="2E7D32" if ch["ok"] else "C62828")
        ws.cell(r, 3, "; ".join(ch["problems"]))
        r += 1
    r += 1
    ws.cell(r, 1, "Clusters").font = bold
    r += 1
    for cl, letters in pb.cfg["clusters"].items():
        ws.cell(r, 1, f"Cluster {cl}")
        ws.cell(r, 2, ", ".join(f"{pb.cfg['section_prefix']}{x}" for x in letters))
        r += 1
    ws.column_dimensions["A"].width = 70
    ws.column_dimensions["B"].width = 30
    ws.column_dimensions["C"].width = 80

    by_section = defaultdict(list)
    for c in classes:
        by_section[c["section"]].append(c)

    # one compact sheet: every section, every day
    ov = wb.create_sheet("All sections")
    ov.cell(1, 1, "Section").font = bold
    ov.cell(1, 2, "Cluster").font = bold
    ov.cell(1, 3, "Day").font = bold
    for i, (kind, name, times) in enumerate(cols):
        c = ov.cell(1, i + 4, f"P{name}\n{times}" if kind == "P" else name)
        c.font, c.alignment = bold, center
    rr = 2
    for s in pb.sections:
        for d in pb.day_ids:
            ov.cell(rr, 1, s["id"])
            ov.cell(rr, 2, s["cluster"])
            ov.cell(rr, 3, d)
            for c in by_section[s["id"]]:
                if c["day"] != d:
                    continue
                for q in c["periods"]:
                    cell = ov.cell(rr, col_of[q] + 2, c["label"] if not c["fixed"] else c["short"])
                    cell.fill = PatternFill("solid", fgColor=fills[c["type"]])
                    cell.alignment = center
            for i, (kind, _, _) in enumerate(cols):
                if kind == "B":
                    ov.cell(rr, i + 4).fill = PatternFill("solid", fgColor="EEEEEE")
            rr += 1
    ov.freeze_panes = "D2"
    ov.row_dimensions[1].height = 30
    for i in range(len(cols)):
        ov.column_dimensions[get_column_letter(i + 4)].width = 11

    # one sheet per section, laid out like the printed timetable
    for s in pb.sections:
        sh = wb.create_sheet(s["id"])
        sh.cell(1, 1, f"CLASS: {s['cluster_code']} [{s['id']}]   Cluster {s['cluster']}").font = Font(bold=True, size=13)
        sh.cell(2, 1, "Day").font = head_font
        sh.cell(2, 1).fill = head_fill
        for i, (kind, name, times) in enumerate(cols):
            c = sh.cell(2, i + 2, times if kind == "P" else f"{name}\n{times}")
            c.font, c.fill, c.alignment, c.border = head_font, head_fill, center, border
        for j, d in enumerate(pb.days):
            row = j + 3
            c = sh.cell(row, 1, d["id"])
            c.font, c.alignment, c.border = bold, center, border
            sh.row_dimensions[row].height = 42
            for i, (kind, _, _) in enumerate(cols):
                cell = sh.cell(row, i + 2)
                cell.border = border
                if kind == "B":
                    cell.fill = PatternFill("solid", fgColor="EEEEEE")
            for cl in by_section[s["id"]]:
                if cl["day"] != d["id"]:
                    continue
                c0, c1 = col_of[cl["periods"][0]], col_of[cl["periods"][-1]]
                text = cl["label"] + ("  (locked)" if cl.get("locked") else "")
                cell = sh.cell(row, c0, text)
                cell.fill = PatternFill("solid", fgColor=fills[cl["type"]])
                cell.alignment, cell.border = center, border
                if c1 > c0:
                    sh.merge_cells(start_row=row, start_column=c0, end_row=row, end_column=c1)
        sh.column_dimensions["A"].width = 8
        for i, (kind, _, _) in enumerate(cols):
            sh.column_dimensions[get_column_letter(i + 2)].width = 13 if kind == "P" else 8
        r = len(pb.days) + 5
        sh.cell(r, 1, "Courses").font = bold
        for c in pb.cfg["courses"]:
            if c.get("schedule", True):
                r += 1
                sh.cell(r, 1, c["short"])
                sh.cell(r, 2, f"{c['name']}  {c['L']}-{c['T']}-{c['P']}  [{c['code']}]")
        for fx in pb.cfg.get("fixed_common_slots", []):
            r += 1
            sh.cell(r, 1, fx["short"])
            sh.cell(r, 2, f"{fx['name']}  (fixed slot for every section)")
    wb.save(path)


# ---------------------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser(description="Generate the semester timetable with CP-SAT.")
    ap.add_argument("--config", default=str(HERE / "config.json"))
    ap.add_argument("--out", default=str(HERE / "output"))
    ap.add_argument("--repair", action="store_true",
                    help="start from output/timetable.json and move as few classes as possible")
    args = ap.parse_args()

    cfg = json.loads(Path(args.config).read_text(encoding="utf-8"))
    pb = Problem(cfg)
    out_dir = Path(args.out)

    previous = None
    if args.repair:
        prev_file = out_dir / "timetable.json"
        if not prev_file.exists():
            sys.exit(f"--repair needs an earlier timetable in {prev_file}")
        previous = [c for c in json.loads(prev_file.read_text(encoding="utf-8"))["classes"] if not c["fixed"]]

    print(f"Sections: {len(pb.section_ids)}   items: {len(pb.items)}   "
          f"fixed slots: {', '.join(f'{d} P{p}' for d, p in pb.fixed)}   locks: {len(cfg.get('locks', []))}")
    classes, info = build_and_solve(pb, previous)
    print(f"Solver: {info['status']} in {info['seconds']} s   cost {info['objective']}   best possible {info['best_bound']}")
    if classes is None:
        sys.exit("No timetable meets every hard rule. Loosen a limit in config.json (limits / blocked / locks) and run again.")

    checks, stats = validate(pb, classes)
    for ch in checks:
        print(f"  [{'OK' if ch['ok'] else 'FAIL'}] {ch['rule']}" + ("" if ch["ok"] else f": {ch['problems'][:3]}"))
    for k, v in stats.items():
        print(f"  {k.replace('_', ' ')}: {v}")
    if previous:
        before = {(tuple(c["key"]), c["day"], c["periods"][0]) for c in previous}
        moved = sum(1 for c in classes if not c["fixed"] and (tuple(c["key"]), c["day"], c["periods"][0]) not in before)
        print(f"  classes moved since last timetable: {moved}")

    write_outputs(pb, classes, info, checks, stats, out_dir)
    print(f"Written: {out_dir / 'timetables.html'}, timetables.xlsx, timetable.csv, timetable.json")
    if not all(ch["ok"] for ch in checks):
        sys.exit(1)


if __name__ == "__main__":
    main()
