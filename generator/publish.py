"""
Turn a generated semester (semesters/<year>/<n>/output/timetable.json) into Cypher that stores it in the Timetable Finder
database, the same way the hand-copied timetables are stored (sections, courses, allotments, lab batches, classes
with their periods, teachers and rooms). The server runs the Cypher in one transaction when you press
"Publish to Timetable Finder"; it replaces what was published for that semester before.

    python generator/publish.py --config generator/semesters/2026-27/6/config.json --cypher out.cypher
    python generator/publish.py --config generator/semesters/2026-27/6/config.json --cypher out.cypher --remove
        (--remove: only delete what was published for that semester)

Semester id: CSE-UG-<academic year>-S<n>, term ODD for odd semesters and EVEN for even ones.
The bell schedule is matched to the college schedules A, B and C; a different one is stored as its own
schedule S<n>, linked to the others by OVERLAPS so free-room and free-teacher searches still work.
"""
import argparse
import datetime
import json
import os
import re
import sys
import tempfile
from collections import OrderedDict
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "neo4j" / "tools"))
import timetable_common as tc  # noqa: E402

DEPT, PROGRAM = "CSE", "UG"
DAY_IDS = ["MON", "TUE", "WED", "THU", "FRI", "SAT"]


def lit(v):
    return tc.lit(v)


def semester_id(cfg):
    return f"{DEPT}-{PROGRAM}-{cfg['academic_year']}-S{cfg['semester']}"


def removal(cfg, keep_sections=()):
    """Statements that delete what was published for this semester (sections not in keep_sections too)."""
    sid = semester_id(cfg)
    codes = [c["code"] for c in cfg.get("courses", [])] + [f["code"] for f in cfg.get("fixed_common_slots", [])]
    return f"""
// ---------- Clean-up: what was published for {sid} before ----------
MATCH (:Semester {{id:{lit(sid)}}})-[:HAS_SECTION]->(s:Section)<-[:FOR_SECTION]-(cl:Class)
DETACH DELETE cl;

MATCH (:Semester {{id:{lit(sid)}}})-[:HAS_SECTION]->(s:Section)-[:HAS_ALLOTMENT]->(a:Allotment)
OPTIONAL MATCH (a)-[:HAS_BATCH]->(b:Batch)
DETACH DELETE b, a;

MATCH (:Semester {{id:{lit(sid)}}})-[:HAS_SECTION]->(s:Section)
WHERE NOT s.id IN {lit(list(keep_sections))}
DETACH DELETE s;

MATCH (sem:Semester {{id:{lit(sid)}}})
WHERE NOT (sem)-[:HAS_SECTION]->()
DETACH DELETE sem;

MATCH (c:Course)
WHERE c.code IN {lit(codes)} AND NOT ()-[:HAS_COURSE]->(c) AND NOT ()-[:OF_COURSE]->(c)
DETACH DELETE c;
"""


def grid_for(cfg):
    """(grid id, extra Cypher): an existing college schedule with the same periods, or a new one."""
    mine = [(p["n"], p["start"], p["end"]) for p in cfg["periods"]]
    for gid, g in tc.GRIDS.items():
        if list(g) == mine:
            return gid, ""
    gid = f"S{cfg['semester']}"
    tc.GRIDS[gid] = mine
    days = [d["id"] for d in cfg["days"] if d.get("working", True)]
    return gid, f"""
// ---------- Bell schedule {gid} (semester {cfg['semester']} has its own period times) ----------
MERGE (tg:TimeGrid {{id:{lit(gid)}}})
  SET tg.name = {lit(f"Schedule {gid} (semester {cfg['semester']})")}, tg.default = false;

MATCH (tg:TimeGrid {{id:{lit(gid)}}}), (day:Day)
WHERE day.id IN {lit(days)}
UNWIND {lit([list(p) for p in mine])} AS p
MERGE (t:TimeSlot {{id: {lit(gid + '-')} + day.id + '-P' + toString(p[0])}})
  SET t.period = p[0], t.start = localtime(p[1]), t.end = localtime(p[2]), t.grid = {lit(gid)}
MERGE (day)-[:HAS_SLOT]->(t)
MERGE (tg)-[:HAS_SLOT]->(t);

MATCH (tg:TimeGrid {{id:{lit(gid)}}})-[:HAS_SLOT]->(a:TimeSlot)<-[:HAS_SLOT]-(day:Day)-[:HAS_SLOT]->(b:TimeSlot)<-[:HAS_SLOT]-(tg)
WHERE a.end = b.start
MERGE (a)-[:NEXT]->(b);

MATCH (tg:TimeGrid {{id:{lit(gid)}}})-[:HAS_SLOT]->(a:TimeSlot)<-[:HAS_SLOT]-(day:Day)-[:HAS_SLOT]->(b:TimeSlot)
WHERE a <> b AND a.start < b.end AND b.start < a.end
WITH CASE WHEN a.id < b.id THEN a ELSE b END AS x, CASE WHEN a.id < b.id THEN b ELSE a END AS y
MERGE (x)-[:OVERLAPS]->(y);

MATCH (tg:TimeGrid {{id:{lit(gid)}}})-[:HAS_SLOT]->(t:TimeSlot)
MERGE (t)-[:OVERLAPS]->(t);
"""


def category(code):
    m = re.match(r"^\d{2}[A-Z]{2}\d([A-Z]{2})", code or "")
    return m[1] if m else "PC"


def build(cfg, data, faculty, rooms):
    meta, classes = data["meta"], data["classes"]
    sem = int(cfg["semester"])
    sid = semester_id(cfg)
    missing = [d["id"] for d in cfg["days"] if d.get("working", True) and d["id"] not in DAY_IDS]
    if missing:
        sys.exit(f"{', '.join(missing)} is a working day, but the Timetable Finder has only Monday to Saturday.")
    gid, grid_cypher = grid_for(cfg)
    fac_by = {f["id"]: f for f in faculty}
    room_by = {r["id"]: r for r in rooms}

    courses = OrderedDict()
    for c in cfg["courses"]:
        courses[c["short"]] = dict(code=c["code"], name=c["name"], short=c["short"], category=category(c["code"]),
                                   ltp=f"{c.get('L', 0)}-{c.get('T', 0)}-{c.get('P', 0)}",
                                   scheduling="REGULAR" if c.get("schedule", True) else "NONE")
    for fx in cfg.get("fixed_common_slots", []):
        courses[fx["short"]] = dict(code=fx["code"], name=fx["name"], short=fx["short"], category="PE",
                                    ltp=f"{len(fx['slots'])}-0-0", scheduling="ELECTIVE_SLOT")

    sections_by_cluster = OrderedDict()
    for s in meta["sections"]:
        sections_by_cluster.setdefault(s["cluster"], []).append(s)
    new_ids = [f"{sid}-{s['cluster_code']}" for s in meta["sections"]]

    parts = [removal(cfg, new_ids), grid_cypher]
    tmp = tempfile.mkdtemp()
    total = 0
    for cluster, secs in sections_by_cluster.items():
        b = tc.Builder()
        used_rooms = {r for c in classes if c["cluster"] == cluster for r in c.get("rooms") or []}
        for rid in sorted(used_rooms):
            r = room_by.get(rid, {"number": rid, "floor": 0, "type": "CLASSROOM", "building": "OTHER"})
            b.rooms[rid] = dict(number=r["number"], floor=r.get("floor", 0), type=r["type"], building=r.get("building", "OTHER"))
        fac = OrderedDict()

        def add_fac(t):
            f = fac_by.get(t, {"name": t, "cluster": None})
            fac.setdefault(f"{DEPT}-{t}", dict(initials=t, name=f.get("name"), dept=DEPT, cluster=f.get("cluster") == cluster))
            return f"{DEPT}-{t}"

        allots, batches, items = [], [], OrderedDict()
        for s in secs:
            name = s["cluster_code"]
            mine = [c for c in classes if c["section"] == s["id"]]
            for short, co in courses.items():
                th = next((c["teachers"][0] for c in mine if c["short"] == short and c["type"] in ("L", "T") and c.get("teachers")), None)
                allot = f"{sid}-{name}-{co['code']}"
                allots.append(dict(id=allot, section=f"{sid}-{name}", course=co["code"], teacher=add_fac(th) if th else None))
                lab = next((c for c in mine if c["short"] == short and c["type"] == "P"), None)
                for i, t in enumerate((lab or {}).get("teachers") or [], start=1):
                    batches.append(dict(id=f"{allot}-B{i}", allot=allot, name=f"B{i}", faculty=add_fac(t), type="LAB"))
            rows = []
            for c in mine:
                slots = b.slots(gid, c["day"], c["start"], c["end"], f"{name} {c['label']}")
                if c["type"] == "A":
                    rows.append(dict(id=f"{sid}-{name}-A-{slots[0]}", name=c["label"], section=f"{sid}-{name}", allot=None,
                                     type="A", slots=slots, rooms=[], faculty=[], batches=[]))
                    continue
                co = courses[c["short"]]
                allot = f"{sid}-{name}-{co['code']}"
                typ = "L" if c["type"] == "E" else c["type"]
                label = {"L": co["short"], "T": co["short"] + " Tutorial", "P": co["short"] + " Lab"}[typ]
                fids = [add_fac(t) for t in c.get("teachers") or []]
                bids = [f"{allot}-B{i}" for i in range(1, len(fids) + 1)] if typ == "P" else []
                rows.append(dict(id=f"{allot}-{typ}-{slots[0]}", name=c["label"] if c["type"] == "E" else label,
                                 section=f"{sid}-{name}", allot=allot, type=typ, slots=slots,
                                 rooms=list(c.get("rooms") or []), faculty=fids, batches=bids))
            items[name] = rows
            total += len(rows)
        b.note(f"Made by the timetable generator (generator/generate.py) on {meta.get('generated')}; published from the web page.")
        b.note(f"Semester {sem} of {cfg['academic_year']} follows schedule {gid}. Fixed elective periods are classes of the "
               "elective course with no teacher or room; labs have one batch per lab teacher.")
        out = os.path.join(tmp, f"{cluster}.cypher")
        with open(os.devnull, "w") as quiet:
            old, sys.stdout = sys.stdout, quiet
            try:
                tc.write_cypher(
                    out, b,
                    header=[f"Cluster {cluster}, semester {sem} ({cfg['academic_year']}), generated timetable"],
                    dept=DEPT, program=PROGRAM, year=cfg["academic_year"], sem=sem, term="EVEN" if sem % 2 == 0 else "ODD",
                    cluster=cluster, grid=gid, sections=OrderedDict((s["cluster_code"], s["id"]) for s in secs),
                    wef=cfg.get("wef") or datetime.date.today().isoformat(),
                    courses=OrderedDict((co["code"], co) for co in courses.values()), faculty=fac,
                    allots=allots, batches=batches, classes=items)
            finally:
                sys.stdout = old
        parts.append(Path(out).read_text(encoding="utf-8"))
    return "\n".join(parts), {"semester_id": sid, "sections": len(new_ids), "classes": total, "grid": gid}


def main():
    ap = argparse.ArgumentParser(description="Cypher that stores a generated semester in the Timetable Finder database.")
    ap.add_argument("--config", required=True)
    ap.add_argument("--out", default=None, help="output folder with timetable.json (default: output next to the config)")
    ap.add_argument("--faculty", default=str(HERE / "faculty.json"))
    ap.add_argument("--rooms", default=str(HERE / "rooms.json"))
    ap.add_argument("--cypher", required=True)
    ap.add_argument("--remove", action="store_true", help="only delete what was published for this semester")
    args = ap.parse_args()
    cfg_path = Path(args.config)
    cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
    if not cfg.get("academic_year"):
        sys.exit("Set the academic year (Sections and clusters page) before publishing.")
    if args.remove:
        gid = f"S{cfg['semester']}"
        text = removal(cfg) + f"""
// the semester's own bell schedule, when no section follows it any more
MATCH (g:TimeGrid {{id:{lit(gid)}}})
WHERE NOT ()-[:FOLLOWS]->(g)
OPTIONAL MATCH (g)-[:HAS_SLOT]->(t:TimeSlot)
DETACH DELETE t, g;
"""
        info = {"semester_id": semester_id(cfg), "removed": True}
    else:
        out = Path(args.out) if args.out else cfg_path.parent / "output"
        tt = out / "timetable.json"
        if not tt.exists():
            sys.exit("Generate the timetable first.")
        data = json.loads(tt.read_text(encoding="utf-8"))
        faculty = json.loads(Path(args.faculty).read_text(encoding="utf-8")).get("faculty", []) if Path(args.faculty).exists() else []
        rooms = json.loads(Path(args.rooms).read_text(encoding="utf-8")).get("rooms", []) if Path(args.rooms).exists() else []
        text, info = build(cfg, data, faculty, rooms)
    Path(args.cypher).write_text(text, encoding="utf-8")
    print(json.dumps(info))


if __name__ == "__main__":
    main()
