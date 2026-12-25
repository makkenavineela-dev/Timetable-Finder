"""
Semester timetable generator: subjects, times, teachers and rooms.

Uses Google OR-Tools CP-SAT in three steps:
    1. teachers: every subject of every section gets a theory teacher, every lab its lab teachers,
       from the faculty list (by cluster), keeping the teacher rules
    2. week: every class gets its day and periods so that no section and no teacher has two classes at once,
       and there are enough free classrooms and labs in every period
    3. rooms: every lecture and tutorial gets a classroom, every lab a lab, never two classes in one room at once
Teachers and rooms used by other semesters of the same academic year (published to the database; the server
writes them to busy.json before a run) are kept free, so two semesters never share a teacher or room at one time.
Every rule in "rules_on" can be switched off; soft rules have points in "weights".

Each semester has its own folder: generator/semesters/<year>/<n>/config.json and generator/semesters/<year>/<n>/output/:
    timetable.json   every class: section, day, periods, course, type, teachers, room
    timetable.csv    the same as a table
    timetables.xlsx  one sheet per section in the college layout + an all-sections sheet + the check report
    timetables.html  viewer: open it in a browser
The faculty list (generator/faculty.json) and the rooms (generator/rooms.json) are shared by every semester.

Run (the Generate timetable tab of the web page does this for you):
    python generator/generate.py --config generator/semesters/2026-27/6/config.json --out generator/semesters/2026-27/6/output
        [--faculty generator/faculty.json] [--rooms generator/rooms.json] [--busy generator/semesters/2026-27/6/busy.json]
        [--repair]   keep the last timetable and move as few classes as possible
"""
import argparse
import csv
import json
import sys
import time
from collections import Counter, defaultdict
from pathlib import Path

from ortools.sat.python import cp_model

HERE = Path(__file__).resolve().parent
ROOM_TYPE = {"L": "CLASSROOM", "T": "CLASSROOM", "P": "LAB"}   # what room a class type needs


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

        # Breaks sit where the period times have a gap. "after" in config.json is set from the times,
        # so every picture of the week (web page, Excel, viewer, PDF) puts the break column in the right place.
        gaps = [a["n"] for a, b in zip(self.periods, self.periods[1:]) if a["end"] != b["start"]]
        fixed_breaks = []
        for br in cfg.get("breaks", []):
            at = next((a["n"] for a, b in zip(self.periods, self.periods[1:])
                       if a["end"] <= br["start"] and br["end"] <= b["start"]), None)
            if at is None:
                print(f"Note: break {br.get('label')} {br['start']}-{br['end']} is not between two periods; not shown")
                continue
            if at != br.get("after"):
                print(f"Note: break {br.get('label')} {br['start']}-{br['end']} comes after period {at}, not {br.get('after')}; shown after P{at}")
            fixed_breaks.append(dict(br, after=at))
        for n in gaps:
            if not any(b["after"] == n for b in fixed_breaks):
                a = self.pinfo[n]
                nxt = self.periods[self.pnums.index(n) + 1]
                fixed_breaks.append({"after": n, "label": "BREAK", "start": a["end"], "end": nxt["start"]})
        cfg["breaks"] = sorted(fixed_breaks, key=lambda b: b["after"])

        prefix = cfg.get("section_prefix", "")
        only = set(cfg.get("generate_clusters") or [])
        unknown = only - set(cfg["clusters"])
        if unknown:
            sys.exit(f"generate_clusters names clusters that do not exist: {', '.join(sorted(unknown))}")
        self.run_clusters = [cl for cl in cfg["clusters"] if not only or cl in only]
        self.sections = []
        for cl, letters in cfg["clusters"].items():
            if cl not in self.run_clusters:
                continue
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
        # a fixed subject obeys "same class per day" too: at most that many of its periods on one day
        if cfg.get("rules_on", {}).get("same_class_per_day", True):
            most = cfg.get("limits", {}).get("max_same_class_per_day", 1)
            for fx in cfg.get("fixed_common_slots", []):
                for day in self.day_ids:
                    n = sum(1 for d, _ in fx["slots"] if d == day)
                    if n > most:
                        sys.exit(f"Fixed slot {fx['short']} has {n} periods on {day}, but the rule 'Same class per day' allows {most}. "
                                 "Move them to other days or change the rule.")

        # Blocked periods per section
        self.blocked = defaultdict(set)  # section -> {(day, p)}
        for b in cfg.get("blocked", []):
            secs = b.get("sections", "ALL")
            secs = self.section_ids if secs == "ALL" else [s for s in secs if s in self.section_by_id]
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
        self.locks = [lk for lk in cfg.get("locks", []) if lk["section"] in self.section_by_id]

        # Teaching units: the theory (L + T) and the lab (P) of each subject of each section.
        # Each unit gets its teachers in step 1; its classes are placed in step 2.
        self.units = {}                       # (section, short, 'TH' | 'LAB') -> dict
        for it in self.items:
            if it["type"] == "A":
                continue
            kind = "LAB" if it["type"] == "P" else "TH"
            u = self.units.setdefault((it["section"], it["short"], kind), {
                "key": (it["section"], it["short"], kind), "section": it["section"], "short": it["short"],
                "kind": kind, "cluster": self.section_by_id[it["section"]]["cluster"], "items": [], "periods": 0})
            u["items"].append(it["key"])
            u["periods"] += it["count"] * it["length"]
        self.unit_of_item = {k: u["key"] for u in self.units.values() for k in u["items"]}

        self.faculty = [f for f in cfg.get("faculty", []) if f.get("id")]
        self.fac_by_id = {f["id"]: f for f in self.faculty}
        self.teachers_on = bool(self.faculty) and cfg.get("teachers", {}).get("assign", True)

        # Rooms: a lecture or tutorial needs a classroom, a lab needs a lab. Fixed PE periods and activities need none.
        self.rooms = [r for r in cfg.get("rooms", []) if r.get("use", True) and r.get("type") in ("CLASSROOM", "LAB")]
        self.room_by_id = {r["id"]: r for r in self.rooms}
        self.rooms_on = bool(self.rooms) and cfg.get("room_settings", {}).get("assign", True)

        # Busy elsewhere: teachers and rooms that other semesters of the same academic year and term already use
        # (published to the database). Their times are matched to this semester's periods by overlap,
        # so a different bell schedule still counts.
        self.ext_teacher = defaultdict(list)     # (teacher, day, period) -> [what]
        self.ext_room = defaultdict(list)        # (room, day, period) -> [what]
        busy = cfg.get("busy") or {}
        for kind, target in (("teachers", self.ext_teacher), ("rooms", self.ext_room)):
            for who, slots in (busy.get(kind) or {}).items():
                for day, start, end, what in slots:
                    for p in self.periods:
                        if p["start"] < end and start < p["end"]:
                            target[(who, day, p["n"])].append(what)
        self.ext_week = Counter(t for (t, _, _) in self.ext_teacher)
        self.ext_day = Counter((t, d) for (t, d, _) in self.ext_teacher)
        self.kept_classes, self.kept_sections = [], []

    def keep_others(self, classes, sections):
        """Clusters not in this run keep their last timetable (classes, sections): their teachers and rooms are
        busy at those times, like another semester's, so generating one cluster at a time never clashes."""
        self.kept_classes = [c for c in classes if c["section"] not in self.section_by_id]
        self.kept_sections = [x for x in sections if x["id"] not in self.section_by_id]
        for c in self.kept_classes:
            what = f"{c['section']} {c['label']} (cluster {c['cluster']}, kept)"
            for p in self.periods:
                if p["start"] < c["end"] and c["start"] < p["end"]:
                    for t in c.get("teachers") or []:
                        self.ext_teacher[(t, c["day"], p["n"])].append(what)
                    for r in c.get("rooms") or []:
                        self.ext_room[(r, c["day"], p["n"])].append(what)
        self.ext_week = Counter(t for (t, _, _) in self.ext_teacher)
        self.ext_day = Counter((t, d) for (t, d, _) in self.ext_teacher)

    def free_rooms(self, rtype, day, period):
        """Rooms of that type not used by another semester at that time."""
        return [r["id"] for r in self.rooms if r["type"] == rtype and (r["id"], day, period) not in self.ext_room]

    def on(self, rule):
        """Is this rule switched on (rules_on in config.json; a rule not listed there is on)."""
        return self.cfg.get("rules_on", {}).get(rule, True)

    def pool(self, unit):
        """Teachers who may take this unit."""
        own = unit["cluster"]
        if unit["kind"] == "TH":
            ok_cluster = (lambda f: f["cluster"] == own) if self.on("teacher_own_cluster") else (lambda f: f["cluster"] in self.run_clusters)
        else:
            ok_cluster = (lambda f: f["cluster"] in self.run_clusters) if self.on("lab_teachers_any_cluster") else (lambda f: f["cluster"] == own)
        subj = (lambda f: not f.get("subjects") or unit["short"] in f["subjects"]) if self.on("teacher_subjects") else (lambda f: True)
        # subjects "NONE": the teacher takes no class this semester, whatever the rules
        return [f["id"] for f in self.faculty if "NONE" not in (f.get("subjects") or []) and ok_cluster(f) and subj(f)]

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
# Step 1: teachers for every theory and lab (CP-SAT)
# ---------------------------------------------------------------------------
def assign_teachers(pb, previous=None, seconds=20):
    """Returns ({unit key: [teacher ids]}, info) or (None, info) when the teacher rules cannot all be kept."""
    cfg, w, T = pb.cfg, pb.cfg["weights"], pb.cfg.get("teachers", {})
    m = cp_model.CpModel()
    x = {}                                     # (unit key, teacher) -> Bool
    cost = []
    problems = []
    lab_n = T.get("lab_teachers", 2)
    for u in pb.units.values():
        pool = pb.pool(u)
        need = 1 if u["kind"] == "TH" else lab_n
        if len(pool) < need:
            problems.append(f"{u['section']} {u['short']} {'theory' if u['kind'] == 'TH' else 'lab'}: needs {need} teacher(s), "
                            f"only {len(pool)} may take it ({'own cluster' if u['kind'] == 'TH' else 'lab rules'}, subjects)")
            continue
        for t in pool:
            x[(u["key"], t)] = m.NewBoolVar(f"x_{u['section']}_{u['short']}_{u['kind']}_{t}")
            if u["kind"] == "LAB" and pb.fac_by_id[t]["cluster"] != u["cluster"] and pb.on("lab_teacher_other_cluster"):
                cost.append(w.get("lab_teacher_other_cluster", 0) * x[(u["key"], t)])
        m.Add(sum(x[(u["key"], t)] for t in pool) == need)
    if problems:
        return None, {"status": "NO TEACHERS", "problems": problems}

    # the theory teacher also takes the lab of the same subject and section
    if pb.on("theory_teacher_in_lab"):
        for (s, short, kind), u in pb.units.items():
            lab = pb.units.get((s, short, "LAB"))
            if kind != "TH" or not lab:
                continue
            for t in pb.pool(u):
                if (lab["key"], t) in x:
                    m.Add(x[(lab["key"], t)] >= x[(u["key"], t)])

    # assignments given by hand
    for tl in cfg.get("teacher_locks", []):
        ukey = (tl["section"], tl["course"], "LAB" if tl["kind"] == "lab" else "TH")
        if tl["section"] not in pb.section_by_id:
            continue
        v = x.get((ukey, tl["teacher"]))
        if v is None:
            return None, {"status": "NO TEACHERS", "problems": [
                f"Teacher lock {tl['teacher']} for {tl['section']} {tl['course']} {tl['kind']}: that teacher may not take it (cluster or subjects rule)"]}
        m.Add(v == 1)

    load, theory_units = {}, {}
    for f in pb.faculty:
        t = f["id"]
        mine = [(u, v) for (uk, tt), v in x.items() if tt == t for u in [pb.units[uk]]]
        if not mine:
            continue
        load[t] = m.NewIntVar(0, 200, f"load_{t}")
        m.Add(load[t] == sum(u["periods"] * v for u, v in mine))
        theory_units[t] = [v for u, v in mine if u["kind"] == "TH"]
        if pb.on("teacher_max_week"):
            m.Add(load[t] + pb.ext_week[t] <= T.get("max_periods_week", 18))   # other semesters count too
        if pb.on("teacher_max_courses") and theory_units[t]:
            m.Add(sum(theory_units[t]) <= T.get("max_courses", 3))
        # a few different subjects per teacher (fewer lessons to prepare)
        if pb.on("teacher_different_subjects") and w.get("teacher_different_subjects", 0):
            for short in {u["short"] for u, _ in mine}:
                vs = [v for u, v in mine if u["short"] == short]
                teaches = m.NewBoolVar("")
                m.AddMaxEquality(teaches, vs)
                cost.append(w["teacher_different_subjects"] * teaches)
    # spread the work: points for the busiest teacher's load
    if pb.on("teacher_load_spread") and load:
        most = m.NewIntVar(0, 200, "most")
        m.AddMaxEquality(most, list(load.values()))
        cost.append(w.get("teacher_load_spread", 0) * most)
    # repair: keep the teachers of the last timetable
    if previous:
        before = defaultdict(set)
        for c in previous:
            uk = pb.unit_of_item.get(tuple(c["key"]))
            if uk:
                before[uk].update(c.get("teachers") or [])
        for (uk, t), v in x.items():
            if before.get(uk) and t not in before[uk]:
                cost.append(w.get("changed_class_in_repair", 0) * v)

    # a quick first answer (least-loaded teacher first) so the solver starts from a valid assignment
    hint = greedy_teachers(pb, lab_n)
    if hint:
        for (uk, t), v in x.items():
            m.AddHint(v, 1 if t in hint.get(uk, ()) else 0)

    m.Minimize(sum(cost) if cost else 0)
    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = seconds
    solver.parameters.num_workers = pb.cfg["limits"]["workers"]
    solver.parameters.relative_gap_limit = 0.05      # stop when within 5% of the best possible
    status = solver.Solve(m)
    info = {"status": solver.StatusName(status), "seconds": round(solver.WallTime(), 1)}
    if status not in (cp_model.OPTIMAL, cp_model.FEASIBLE) and hint and not cfg.get("teacher_locks") and not previous:
        info["status"] = "QUICK (least-loaded teacher first)"
        return hint, info
    if status not in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        info["problems"] = ["The teacher rules cannot all be kept: too few teachers for the classes. Raise the most periods a week "
                            "or subjects per teacher, allow lab teachers from other clusters, or switch a teacher rule off."]
        return None, info
    out = defaultdict(list)
    for (uk, t), v in x.items():
        if solver.Value(v):
            out[uk].append(t)
    return {uk: sorted(ts) for uk, ts in out.items()}, info


def greedy_teachers(pb, lab_n):
    """Least-loaded teacher first, keeping the hard teacher rules. Returns None if it gets stuck."""
    T = pb.cfg.get("teachers", {})
    load, courses, out = defaultdict(int, pb.ext_week), defaultdict(int), {}
    max_week = T.get("max_periods_week", 18) if pb.on("teacher_max_week") else 10 ** 6
    max_courses = T.get("max_courses", 3) if pb.on("teacher_max_courses") else 10 ** 6
    order = sorted(pb.units.values(), key=lambda u: (u["kind"] != "TH", -u["periods"], u["key"]))
    for u in order:
        pool = pb.pool(u)
        chosen = []
        if u["kind"] == "LAB" and pb.on("theory_teacher_in_lab"):
            th = out.get((u["section"], u["short"], "TH"), [])
            chosen = [t for t in th if t in pool]
            if len(chosen) < len(th):
                return None
        rest = [t for t in pool if t not in chosen]
        # own cluster first, then the least loaded
        rest.sort(key=lambda t: (pb.fac_by_id[t]["cluster"] != u["cluster"], load[t], t))
        for t in rest:
            if len(chosen) >= (1 if u["kind"] == "TH" else lab_n):
                break
            if load[t] + u["periods"] > max_week or (u["kind"] == "TH" and courses[t] + 1 > max_courses):
                continue
            chosen.append(t)
        if len(chosen) != (1 if u["kind"] == "TH" else lab_n):
            return None
        for t in chosen:
            load[t] += u["periods"]
            if u["kind"] == "TH":
                courses[t] += 1
        out[u["key"]] = sorted(chosen)
    return out


# ---------------------------------------------------------------------------
# Step 2: the week (CP-SAT)
# ---------------------------------------------------------------------------
def build_and_solve(pb, previous=None, teachers=None):
    cfg, lim, w = pb.cfg, pb.cfg["limits"], pb.cfg["weights"]
    T = cfg.get("teachers", {})
    m = cp_model.CpModel()
    y = {}                                   # (item key, day, start) -> Bool
    cover = defaultdict(list)                # (section, day, period) -> [y]
    same_class = defaultdict(list)           # (short, type, day, period) -> [y]   across sections
    labs = defaultdict(list)                 # (day, period) -> [y]                   across sections
    cost = []

    room_cap = pb.rooms_on and pb.on("room_capacity")
    for it in pb.items:
        st = pb.starts(it)
        # not when one of its teachers has a class of another semester then, or no room of the right kind is free
        uts = (teachers or {}).get(pb.unit_of_item.get(it["key"]), [])
        rt = ROOM_TYPE.get(it["type"])
        st = [(d, p) for d, p in st
              if not any((t, d, q) in pb.ext_teacher for t in uts for q in pb.block(p, it["length"]))
              and not (room_cap and rt and any(not pb.free_rooms(rt, d, q) for q in pb.block(p, it["length"])))]
        if len(st) < it["count"]:
            why = " (its teachers' classes in other semesters and free rooms are taken into account)" if pb.ext_teacher or room_cap else ""
            sys.exit(f"{it['section']} {it['label']}: needs {it['count']} classes but only {len(st)} places are possible{why}.")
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
            c = sum(pb.pinfo[q].get("penalty", 0) + pb.day_pen[d] for q in cells) if pb.on("day_period_penalties") else 0
            if c:
                cost.append(c * v)
        m.Add(sum(v for (k, _, _), v in y.items() if k == it["key"]) == it["count"])
        if pb.on("same_class_per_day"):
            for d, vs in per_day.items():
                m.Add(sum(vs) <= lim.get("max_same_class_per_day", 1))

    # Teachers: nobody has two classes at the same time (always on), daily limits
    tbusy = defaultdict(list)                # (teacher, day, period) -> [y]
    if teachers:
        for (key, d, p), v in y.items():
            uk = pb.unit_of_item.get(key)
            for t in teachers.get(uk, []):
                for q in pb.block(p, pb.item_by_key[key]["length"]):
                    tbusy[(t, d, q)].append(v)
        for vs in tbusy.values():
            if len(vs) > 1:
                m.Add(sum(vs) <= 1)
        for t in {k[0] for k in tbusy}:
            for d in pb.day_ids:
                day = [v for q in pb.pnums for v in tbusy.get((t, d, q), [])]
                if not day:
                    continue
                other = pb.ext_day[(t, d)]            # periods of other semesters that day
                if pb.on("teacher_max_day"):
                    m.Add(sum(day) + other <= T.get("max_periods_day", 5))
                if pb.on("teacher_day_load_above") and w.get("teacher_day_load_above", 0):
                    over = m.NewIntVar(0, 2 * len(pb.pnums), "")
                    m.Add(over >= sum(day) + other - T.get("day_load_target", 4))
                    cost.append(w["teacher_day_load_above"] * over)

    # Rooms: in every period at most as many lectures and tutorials as free classrooms, labs as free labs
    if room_cap:
        need = defaultdict(list)                 # (room type, day, period) -> [y]
        for (key, d, p), v in y.items():
            it = pb.item_by_key[key]
            if ROOM_TYPE.get(it["type"]):
                for q in pb.block(p, it["length"]):
                    need[(ROOM_TYPE[it["type"]], d, q)].append(v)
        for (rt, d, q), vs in need.items():
            free = len(pb.free_rooms(rt, d, q))
            if len(vs) > free:
                m.Add(sum(vs) <= free)

    # Locks: classes placed by hand
    for lk in pb.locks:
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
    if pb.on("same_class_cap"):
        for (short, typ, d, q), vs in same_class.items():
            if typ in caps and len(vs) > caps[typ]:
                m.Add(sum(vs) <= caps[typ])
    if pb.on("labs_at_once"):
        for (d, q), vs in labs.items():
            if len(vs) > lim["max_sections_in_labs_per_period"]:
                m.Add(sum(vs) <= lim["max_sections_in_labs_per_period"])

    # Per section and day: load limit, gaps, single-class days, heavy days, same course twice.
    for s in pb.section_ids:
        for d in pb.day_ids:
            os_ = [occ[(s, d, q)] for q in pb.pnums]
            load = sum(os_)
            if pb.on("section_max_periods_day"):
                m.Add(load <= lim["max_periods_per_day"])
            n = len(os_)
            if pb.on("gap_period"):
                for i in range(1, n - 1):
                    before, after = m.NewBoolVar(""), m.NewBoolVar("")
                    m.AddMaxEquality(before, os_[:i])
                    m.AddMaxEquality(after, os_[i + 1:])
                    gap = m.NewBoolVar(f"gap_{s}_{d}_{i}")
                    m.Add(gap >= before + after - 1 - os_[i])
                    cost.append(w["gap_period"] * gap)
            if pb.on("single_class_day"):
                single = m.NewBoolVar("")
                m.Add(load == 1).OnlyEnforceIf(single)
                m.Add(load != 1).OnlyEnforceIf(single.Not())
                cost.append(w["single_class_day"] * single)
            if pb.on("day_load_above"):
                over = m.NewIntVar(0, len(pb.pnums), "")
                m.Add(over >= load - w["day_load_target"])
                cost.append(w["day_load_above"] * over)
            for c in cfg["courses"]:
                if not pb.on("same_course_twice_a_day"):
                    break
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

    m.Minimize(sum(cost) if cost else 0)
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
            c = make_class(pb, pb.item_by_key[key], d, p)
            c["teachers"] = (teachers or {}).get(pb.unit_of_item.get(key), [])
            classes.append(c)
    for (d, p), fx in pb.fixed.items():
        for s in pb.section_ids:
            classes.append({
                "key": [s, fx["short"], "E"], "section": s, "cluster": pb.section_by_id[s]["cluster"],
                "day": d, "periods": [p], "start": pb.pinfo[p]["start"], "end": pb.pinfo[p]["end"],
                "code": fx["code"], "short": fx["short"], "name": fx["name"], "type": "E",
                "label": fx["label"], "fixed": True, "teachers": [], "rooms": [],
            })
    order = {d: i for i, d in enumerate(pb.day_ids)}
    classes.sort(key=lambda c: (c["section"], order[c["day"]], c["periods"][0]))
    return classes, info


# ---------------------------------------------------------------------------
# Step 3: rooms (CP-SAT)
# ---------------------------------------------------------------------------
def assign_rooms(pb, classes, previous=None, seconds=20):
    """Gives every lecture and tutorial a classroom and every lab a lab: never two classes in one room at once,
    never a room another semester uses then. Soft: a section keeps one classroom (same_room) and a subject's labs
    one lab (same_lab). Sets c["rooms"] = [room id] on each class. Returns info (status, problems)."""
    w = pb.cfg["weights"]
    need = [c for c in classes if not c["fixed"] and ROOM_TYPE.get(c["type"])]
    cand = []
    for c in need:
        rt = ROOM_TYPE[c["type"]]
        ok = [r["id"] for r in pb.rooms if r["type"] == rt
              and not any((r["id"], c["day"], q) in pb.ext_room for q in c["periods"])]
        if not ok:
            return {"status": "NO ROOM", "problems": [f"{c['section']} {c['label']} {c['day']} {c['start']}-{c['end']}: "
                                                      f"no {rt.lower()} is free (all are used by other semesters)"]}
        cand.append(ok)

    before = {}
    for c in previous or []:
        if c.get("rooms"):
            before[(tuple(c["key"]), c["day"], c["periods"][0])] = c["rooms"][0]

    def group(c, rid):          # what "keep the same room" counts: a section's classroom, a section-subject's lab
        return (c["section"], rid) if c["type"] != "P" else (c["section"], c["short"], rid)

    m = cp_model.CpModel()
    r, use, slot, cost = {}, {}, defaultdict(list), []
    for i, c in enumerate(need):
        vs = []
        for rid in cand[i]:
            v = m.NewBoolVar("")
            r[(i, rid)] = v
            vs.append(v)
            for q in c["periods"]:
                slot[(rid, c["day"], q)].append(v)
            g = group(c, rid)
            if g not in use:
                use[g] = m.NewBoolVar("")
            m.AddImplication(v, use[g])
            was = before.get((tuple(c["key"]), c["day"], c["periods"][0]))
            if was and was != rid:
                cost.append(w.get("changed_class_in_repair", 0) * v)
        m.AddExactlyOne(vs)
    for vs in slot.values():
        if len(vs) > 1:
            m.AddAtMostOne(vs)
    for g, u in use.items():
        if len(g) == 2 and pb.on("same_room"):
            cost.append(w.get("room_changes", 3) * u)
        if len(g) == 3 and pb.on("same_lab"):
            cost.append(w.get("lab_changes", 1) * u)

    hint = greedy_rooms(pb, need, cand)
    if hint:
        for (i, rid), v in r.items():
            m.AddHint(v, 1 if hint[i] == rid else 0)
    m.Minimize(sum(cost) if cost else 0)
    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = seconds
    solver.parameters.num_workers = pb.cfg["limits"]["workers"]
    status = solver.Solve(m)
    info = {"status": solver.StatusName(status), "seconds": round(solver.WallTime(), 1)}
    if status in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        pick = {i: rid for (i, rid), v in r.items() if solver.Value(v)}
    elif hint:
        pick, info["status"] = hint, "QUICK (first free room)"
    else:
        info["problems"] = ["Not enough free rooms at some times: add rooms on the Rooms page (or tick Use), "
                            "or switch the rule 'Enough free rooms in every period' on so the times leave room for them."]
        return info
    for i, c in enumerate(need):
        c["rooms"] = [pick[i]]
    return info


def greedy_rooms(pb, need, cand):
    """A quick room for every class: the room the section (or its lab) already uses if it is free, else the first free one."""
    taken, home, out = set(), {}, {}
    order = sorted(range(len(need)), key=lambda i: (len(cand[i]), -len(need[i]["periods"])))
    for i in order:
        c = need[i]
        key = c["section"] if c["type"] != "P" else (c["section"], c["short"])
        free = [rid for rid in cand[i] if not any((rid, c["day"], q) in taken for q in c["periods"])]
        if not free:
            return None
        rid = home[key] if home.get(key) in free else free[0]
        home.setdefault(key, rid)
        out[i] = rid
        for q in c["periods"]:
            taken.add((rid, c["day"], q))
    return out


def make_class(pb, it, d, p):
    cells = pb.block(p, it["length"])
    locked = any(lk["section"] == it["section"] and lk["course"] == it["short"] and lk["type"] == it["type"]
                 and lk["day"] == d and lk["period"] == p for lk in pb.locks)
    return {
        "key": list(it["key"]), "section": it["section"], "cluster": pb.section_by_id[it["section"]]["cluster"],
        "day": d, "periods": cells, "start": pb.pinfo[cells[0]]["start"], "end": pb.pinfo[cells[-1]]["end"],
        "code": it["code"], "short": it["short"], "name": it["name"], "type": it["type"],
        "label": it["label"], "fixed": False, "locked": locked, "rooms": [],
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
        else:   # fixed periods (PE) count as classes of their subject too
            per_day[((c["section"], c["short"], "E"), c["day"])] += 1
    if pb.on("same_class_per_day"):
        check(f"At most {lim.get('max_same_class_per_day', 1)} class of the same course and type per day",
              [f"{k[0]} {k[1]}-{k[2]} {d}: {n}" for (k, d), n in per_day.items()
               if n > lim.get("max_same_class_per_day", 1)])

    load = defaultdict(int)
    for (s, d, q) in busy:
        load[(s, d)] += 1
    if pb.on("section_max_periods_day"):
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
    if pb.on("same_class_cap"):
        check("Same course class in one period: within the per-period limit",
              [f"{sh}-{t} {d} P{q}: {len(v)} sections" for (sh, t, d, q), v in same.items()
               if t in caps and len(v) > caps[t]])
    if pb.on("labs_at_once"):
        check(f"At most {lim['max_sections_in_labs_per_period']} sections in labs at once",
              [f"{d} P{q}: {len(v)} sections" for (d, q), v in labs.items()
               if len(v) > lim["max_sections_in_labs_per_period"]])

    # teachers
    if pb.teachers_on:
        tb = defaultdict(list)
        for c in classes:
            for t in c.get("teachers") or []:
                for q in c["periods"]:
                    tb[(t, c["day"], q)].append(f"{c['section']} {c['label']}")
        check("A teacher has at most one class per period (all sections in this run)",
              [f"{t} {d} P{q}: {', '.join(v)}" for (t, d, q), v in tb.items() if len(v) > 1])
        need = {"TH": 1, "LAB": pb.cfg.get("teachers", {}).get("lab_teachers", 2)}
        check("Every class has its teachers (1 for theory, the lab teachers for a lab)",
              [f"{c['section']} {c['label']} {c['day']}" for c in classes if not c["fixed"] and c["type"] != "A"
               and len(c.get("teachers") or []) != need["LAB" if c["type"] == "P" else "TH"]])
        if pb.on("teacher_own_cluster"):
            check("Theory teachers are from the section's own cluster",
                  [f"{c['section']} {c['label']}: {t} is in cluster {pb.fac_by_id[t]['cluster']}" for c in classes
                   if c["type"] in ("L", "T") for t in c.get("teachers") or [] if pb.fac_by_id[t]["cluster"] != c["cluster"]])
        if not pb.on("lab_teachers_any_cluster"):
            check("Lab teachers are from the section's own cluster",
                  [f"{c['section']} {c['label']}: {t}" for c in classes if c["type"] == "P"
                   for t in c.get("teachers") or [] if pb.fac_by_id[t]["cluster"] != c["cluster"]])
        T = pb.cfg.get("teachers", {})
        week, day = defaultdict(int), defaultdict(int)
        for (t, d, q) in tb:
            week[t] += 1
            day[(t, d)] += 1
        if pb.on("teacher_max_week"):
            check(f"A teacher has at most {T.get('max_periods_week', 18)} periods a week",
                  [f"{t}: {n}" for t, n in week.items() if n > T.get("max_periods_week", 18)])
        if pb.on("teacher_max_day"):
            check(f"A teacher has at most {T.get('max_periods_day', 5)} periods a day",
                  [f"{t} {d}: {n}" for (t, d), n in day.items() if n > T.get("max_periods_day", 5)])

    # other semesters (published): their teachers and rooms are not used at the same time
    if pb.ext_teacher:
        check("No teacher also has a class of another semester (or of a kept cluster) at that time",
              [f"{t} {c['day']} P{q}: {c['section']} {c['label']} and {pb.ext_teacher[(t, c['day'], q)][0]}"
               for c in classes for t in c.get("teachers") or [] for q in c["periods"] if (t, c["day"], q) in pb.ext_teacher])
        T = pb.cfg.get("teachers", {})
        if pb.on("teacher_max_week"):
            own = Counter(t for c in classes for t in c.get("teachers") or [] for _ in c["periods"])
            check(f"A teacher has at most {T.get('max_periods_week', 18)} periods a week, with other semesters",
                  [f"{t}: {own[t]} + {pb.ext_week[t]}" for t in own if own[t] + pb.ext_week[t] > T.get("max_periods_week", 18)])
    if pb.rooms_on:
        rb = defaultdict(list)
        for c in classes:
            for rid in c.get("rooms") or []:
                for q in c["periods"]:
                    rb[(rid, c["day"], q)].append(f"{c['section']} {c['label']}")
        check("A room has at most one class per period (other semesters and kept clusters too)",
              [f"{pb.room_by_id[rid]['number']} {d} P{q}: {', '.join(v + pb.ext_room.get((rid, d, q), []))}"
               for (rid, d, q), v in rb.items() if len(v) + len(pb.ext_room.get((rid, d, q), [])) > 1])
        check("Every lecture and tutorial has a classroom, every lab a lab",
              [f"{c['section']} {c['label']} {c['day']} {c['start']}" for c in classes
               if not c["fixed"] and ROOM_TYPE.get(c["type"])
               and (len(c.get("rooms") or []) != 1 or pb.room_by_id[c["rooms"][0]]["type"] != ROOM_TYPE[c["type"]])])

    lock_problems = []
    for lk in pb.locks:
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
    if pb.teachers_on:
        tw = defaultdict(set)
        for c in classes:
            for t in c.get("teachers") or []:
                for q in c["periods"]:
                    tw[t].add((c["day"], q))
        stats["teachers_used"] = len(tw)
        stats["most_periods_for_one_teacher"] = max((len(v) for v in tw.values()), default=0)
    if pb.rooms_on:
        stats["rooms_used"] = len({rid for c in classes for rid in c.get("rooms") or []})
        stats["most_classrooms_for_one_section"] = max((len({c["rooms"][0] for c in classes if c["section"] == s and c.get("rooms") and c["type"] != "P"})
                                                        for s in pb.section_ids), default=0)
    if pb.ext_teacher or pb.ext_room:
        stats["teacher_periods_kept_free"] = len(pb.ext_teacher)
        stats["room_periods_kept_free"] = len(pb.ext_room)
    return checks, stats


def teacher_table(pb, classes):
    """Each teacher of the run: cluster, periods a week, what they teach."""
    rows = {}
    for f in pb.faculty:
        if f["cluster"] in pb.run_clusters:
            rows[f["id"]] = {"id": f["id"], "name": f["name"], "cluster": f["cluster"], "periods": 0, "teaches": set()}
    for c in classes:
        for t in c.get("teachers") or []:
            f = pb.fac_by_id.get(t, {"name": t, "cluster": "?"})
            r = rows.setdefault(t, {"id": t, "name": f["name"], "cluster": f["cluster"],
                                    "periods": 0, "teaches": set()})
            r["periods"] += len(c["periods"])
            r["teaches"].add(f"{c['section']} {c['short']}{' lab' if c['type'] == 'P' else ''}")
    out = [dict(r, teaches=sorted(r["teaches"])) for r in rows.values()]
    return sorted(out, key=lambda r: (r["cluster"], -r["periods"], r["id"]))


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
        "sections": sorted(pb.sections + pb.kept_sections, key=lambda x: x["id"]),
        "clusters": {cl: pb.cfg["clusters"][cl] for cl in pb.cfg["clusters"]
                     if cl in pb.run_clusters or any(x["cluster"] == cl for x in pb.kept_sections)},
        "kept_clusters": sorted({x["cluster"] for x in pb.kept_sections}),
        "courses": pb.cfg["courses"], "fixed_common_slots": pb.cfg.get("fixed_common_slots", []),
        "activities": pb.cfg.get("activities", []), "checks": checks,
        "teachers": teacher_table(pb, classes) if pb.teachers_on else [],
        "rules_on": pb.cfg.get("rules_on", {}),
        "academic_year": pb.cfg.get("academic_year"),
        "rooms": [{"id": r["id"], "number": r["number"], "type": r["type"]} for r in pb.rooms] if pb.rooms_on else [],
        "busy_from": (pb.cfg.get("busy") or {}).get("from", []),
    }
    data = {"meta": meta, "classes": classes}
    (out_dir / "timetable.json").write_text(json.dumps(data, indent=1), encoding="utf-8")

    with open(out_dir / "timetable.csv", "w", newline="", encoding="utf-8") as f:
        wr = csv.writer(f)
        wr.writerow(["section", "cluster", "day", "first_period", "periods", "start", "end",
                     "course_code", "short", "type", "label", "teachers", "room", "fixed", "locked"])
        for c in classes:
            wr.writerow([c["section"], c["cluster"], c["day"], c["periods"][0], len(c["periods"]),
                         c["start"], c["end"], c["code"], c["short"], c["type"], c["label"],
                         " ".join(c.get("teachers") or []), " ".join(room_names(pb, c)), c["fixed"], c.get("locked", False)])

    write_excel(pb, classes, meta, out_dir / "timetables.xlsx")
    template = (HERE / "viewer_template.html").read_text(encoding="utf-8")
    html = template.replace("/*__DATA__*/null", json.dumps(data))
    (out_dir / "timetables.html").write_text(html, encoding="utf-8")


def room_names(pb, c):
    return [pb.room_by_id[r]["number"] if r in pb.room_by_id else r for r in c.get("rooms") or []]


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
    for s in meta["sections"]:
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
    for s in meta["sections"]:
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
                if cl.get("teachers"):
                    text += "\n" + ", ".join(cl["teachers"])
                if cl.get("rooms"):
                    text += "\n" + ", ".join(room_names(pb, cl))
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
    ap.add_argument("--config", default=str(HERE / "semesters" / "2026-27" / "6" / "config.json"))
    ap.add_argument("--out", default=None, help="output folder (default: output next to the config file)")
    ap.add_argument("--faculty", default=None, help="faculty list (default: generator/faculty.json if the config has none)")
    ap.add_argument("--rooms", default=None, help="rooms (default: generator/rooms.json if the config has none)")
    ap.add_argument("--busy", default=None, help="teachers and rooms used by other semesters (default: busy.json next to the config)")
    ap.add_argument("--repair", action="store_true",
                    help="start from output/timetable.json and move as few classes as possible")
    args = ap.parse_args()

    cfg_path = Path(args.config)
    cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
    for key, given, default in (("faculty", args.faculty, HERE / "faculty.json"), ("rooms", args.rooms, HERE / "rooms.json"),
                                ("busy", args.busy, cfg_path.parent / "busy.json")):
        f = Path(given) if given else (default if key == "busy" or not cfg.get(key) else None)
        if f and f.exists():
            data = json.loads(f.read_text(encoding="utf-8"))
            cfg[key] = data.get(key, data) if isinstance(data, dict) and key != "busy" else data
    pb = Problem(cfg)
    out_dir = Path(args.out) if args.out else cfg_path.parent / "output"

    previous = None
    if args.repair:
        prev_file = out_dir / "timetable.json"
        if not prev_file.exists():
            sys.exit(f"--repair needs an earlier timetable in {prev_file}")
        previous = [c for c in json.loads(prev_file.read_text(encoding="utf-8"))["classes"] if not c["fixed"]]

    if previous:
        previous = [c for c in previous if c["section"] in pb.section_by_id]
    # generating only some clusters: the others keep their last timetable, and their teachers and rooms stay free
    if len(pb.run_clusters) < len(cfg["clusters"]) and (out_dir / "timetable.json").exists():
        old = json.loads((out_dir / "timetable.json").read_text(encoding="utf-8"))
        others = [cl for cl in cfg["clusters"] if cl not in pb.run_clusters]
        pb.keep_others([c for c in old["classes"] if c["cluster"] in others],
                       [x for x in old["meta"]["sections"] if x["cluster"] in others])
        if pb.kept_sections:
            print(f"Kept from the last timetable: clusters {', '.join(sorted({x['cluster'] for x in pb.kept_sections}))} "
                  f"({len(pb.kept_sections)} sections); their teachers and rooms are kept free")
    print(f"Clusters: {', '.join(pb.run_clusters)}   sections: {len(pb.section_ids)}   items: {len(pb.items)}   "
          f"fixed slots: {', '.join(f'{d} P{p}' for d, p in pb.fixed)}   locks: {len(pb.locks)}")
    off = sorted(k for k, v in cfg.get("rules_on", {}).items() if not v)
    if off:
        print(f"Rules switched off: {', '.join(off)}")
    teachers = None
    if pb.teachers_on:
        teach_time = max(5, cfg["limits"]["time_limit_seconds"] // 4)
        teachers, tinfo = assign_teachers(pb, previous, teach_time)
        print(f"Teachers: {tinfo['status']} in {tinfo.get('seconds', 0)} s   "
              f"({len(pb.units)} theory and lab units, {len(pb.faculty)} teachers in the list)")
        if teachers is None:
            for p in tinfo.get("problems", [])[:12]:
                print(f"  needs: {p}")
            sys.exit("No teacher assignment keeps every teacher rule. Add teachers, raise a teacher limit or switch a teacher rule off.")
    else:
        print("Teachers: not assigned (no faculty list, or teachers.assign is false)")
    if pb.ext_teacher or pb.ext_room:
        print(f"Kept free (other semesters: {', '.join((cfg.get('busy') or {}).get('from', [])) or 'none'}; kept clusters: {', '.join(sorted({x['cluster'] for x in pb.kept_sections})) or 'none'}): "
              f"{len(pb.ext_teacher)} teacher periods and {len(pb.ext_room)} room periods are kept free")
    classes, info = build_and_solve(pb, previous, teachers)
    print(f"Solver: {info['status']} in {info['seconds']} s   cost {info['objective']}   best possible {info['best_bound']}")
    if classes is None:
        sys.exit("No timetable meets every hard rule. Loosen a limit in config.json (limits / blocked / locks / teacher rules) and run again.")
    if pb.rooms_on:
        rinfo = assign_rooms(pb, classes, previous, max(5, cfg["limits"]["time_limit_seconds"] // 4))
        print(f"Rooms: {rinfo['status']} in {rinfo.get('seconds', 0)} s   ({len(pb.rooms)} rooms in use)")
        if rinfo.get("problems"):
            for p in rinfo["problems"][:12]:
                print(f"  needs: {p}")
            sys.exit("No room assignment keeps every room rule.")
        info["rooms"] = rinfo
    else:
        print("Rooms: not assigned (no rooms ticked, or room_settings.assign is false)")

    checks, stats = validate(pb, classes)
    for ch in checks:
        print(f"  [{'OK' if ch['ok'] else 'FAIL'}] {ch['rule']}" + ("" if ch["ok"] else f": {ch['problems'][:3]}"))
    for k, v in stats.items():
        print(f"  {k.replace('_', ' ')}: {v}")
    if previous:
        before = {(tuple(c["key"]), c["day"], c["periods"][0]) for c in previous}
        moved = sum(1 for c in classes if not c["fixed"] and (tuple(c["key"]), c["day"], c["periods"][0]) not in before)
        print(f"  classes moved since last timetable: {moved}")

    if pb.kept_classes:
        order = {d: i for i, d in enumerate(pb.day_ids)}
        classes = sorted(classes + pb.kept_classes, key=lambda c: (c["section"], order.get(c["day"], 9), c["periods"][0]))
    write_outputs(pb, classes, info, checks, stats, out_dir)
    print(f"Written: {out_dir / 'timetables.html'}, timetables.xlsx, timetable.csv, timetable.json")
    if not all(ch["ok"] for ch in checks):
        sys.exit(1)


if __name__ == "__main__":
    main()
