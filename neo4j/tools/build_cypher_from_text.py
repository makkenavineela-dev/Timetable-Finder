"""Turn the hand-copied timetables in neo4j/data/cluster_<X>_sem<N>.txt into neo4j/02_cluster_<X>_sem<N>.cypher.

Usage:  python build_cypher_from_text.py A5 B5 C5 D5 C3 D3 E3   (no arguments = all of these)

Text format (one item per line):
    # wef 2026-09-21                   effective-from date of the file (default 2026-09-28)
    # 5A1 5E [C]                       start of a section: name, section code, schedule (default A)
    T|OOM|SSD|Prof. Sonika Sharma D    course teacher of a subject in this section
    M|DMS|Dr. Vivan B T                a mathematics teacher (no initials printed; made from the name)
    N|VA|Dr. Vanisri Arun              full name of a lab-batch teacher
    MON|12:10-13:05|CN|404             a session: day, time, subject, room (room may be left out)
    MON|14:55-16:45|AI LAB|LAB 504|B1-PA;B2-AIS;B3-RMS;B4-AG     a lab, with the teacher of each batch
    other '#' lines are comments.
Subjects: the course short names below, <short>_T (tutorial), '<short> LAB', SEMINAR, and DIP-MATH (A)/(B)
(5th semester: CC LAB is the lab of the AE course). Courses, codes and L-T-P are the same as cluster E.
"""
import os
import re
import sys
from collections import OrderedDict

from timetable_common import Builder, write_cypher

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "..", "data")
DEPT, PROGRAM, YEAR = "CSE", "UG", "2026-27"
MATH = ("MA", "Mathematics")
SEMINAR = "Seminar / Workshop / Proctor Meet"


def course_table(rows):
    return OrderedDict((c[0], dict(subject=c[0], code=c[1], name=c[2], short=c[3], category=c[4], ltp=c[5], scheduling=c[6])) for c in rows)


# subject -> code, name, short, category, L-T-P, scheduling   (the same values as the cluster E files)
COURSES = {
    5: course_table([
        ("OOM", "23CS5PCOOM", "Object Oriented Modelling", "OOM", "PC", "2-0-1", "REGULAR"),
        ("DEV", "23CS5PCDEV", "Data Exploration and Visualization", "DEV", "PC", "2-1-0", "REGULAR"),
        ("AI", "23CS5PCAIN", "Artificial Intelligence", "AI", "PC", "3-0-1", "REGULAR"),
        ("CN", "23CS5PCCON", "Computer Networks", "CN", "PC", "3-0-1", "REGULAR"),
        ("EVS", "23CV5HSEVS", "Environmental Studies", "EVS", "HS", "1-0-0", "REGULAR"),
        ("BIS", "23CS5BSBIS", "Bio Inspired Systems", "BIS", "BS", "0-0-1", "REGULAR"),
        ("PE", "23CS5SPEXXX", "Professional Elective", "PE", "PE", "3-0-0", "ELECTIVE_SLOT"),
        ("AE", "23CS5SAEXXX", "Ability Enhancement Course", "CC", "AE", "0-0-1", "REGULAR"),
        ("Mini Project", "23CS5PWMIP", "Mini Project", "MIP", "PW", "0-0-1", "NONE"),
    ]),
    3: course_table([
        ("DS", "26CS3IPDST", "Data Structures", "DS", "IP", "3-0-1", "REGULAR"),
        ("DBMS", "26CS3IPDBM", "Database Management Systems", "DBMS", "IP", "3-0-1", "REGULAR"),
        ("DLC", "26CS3PCDLC", "Digital Logic and Computer Organization", "DLC", "PC", "3-0-0", "REGULAR"),
        ("OOP", "26CS3PCOOP", "Object Oriented Programming", "OOP", "PC", "3-0-1", "REGULAR"),
        ("DMS", "26MA3BSDMS", "Discrete Mathematics and Statistics", "DMS", "BS", "3-1-0", "REGULAR"),
        ("FSD", "26CS3AEFSD", "Full Stack Development", "FSD", "AE", "0-0-1", "REGULAR"),
        ("Skill Lab-1", "26CS3SDXX", "Skill Lab-1", "Skill Lab-1", "SD", "0-0-1", "NONE"),
        ("NCMC", "26CS3NCXXX", "NCMC", "NCMC", "NC", "0-0-0", "NONE"),
    ]),
}


def initials_of(name):
    """Initials for someone the timetable gives no initials for: 'Dr. Vivan B T' -> VBT."""
    words = re.sub(r"^(Dr|Prof|Ms|Mr|Mrs)\.?\s*", "", name).split()
    return "".join(w[0] for w in words).upper()


def parse(path):
    sections = OrderedDict()      # name -> dict(code, grid, teachers{subject: faculty id}, sessions[])
    names = {}                    # faculty id -> full name
    wef, cur = "2026-09-28", None
    for raw in open(path, encoding="utf-8-sig"):
        line = raw.strip()
        if not line:
            continue
        m = re.fullmatch(r"#\s*wef\s+(\d{4}-\d\d-\d\d)", line)
        if m:
            wef = m[1]
            continue
        m = re.fullmatch(r"#\s*(\d[A-Z]\d)\s+(\d[A-Z])(?:\s+([A-Z]))?", line)
        if m:
            cur = sections.setdefault(m[1], dict(code=m[2], grid=m[3] or "A", teachers={}, sessions=[]))
            continue
        if line.startswith("#"):
            continue
        f = [x.strip() for x in line.split("|")]
        if f[0] == "T":
            cur["teachers"][f[1]] = f"{DEPT}-{f[2]}"
            names.setdefault(f"{DEPT}-{f[2]}", f[3])
        elif f[0] == "M":
            fid = f"{MATH[0]}-{initials_of(f[2])}"
            cur["teachers"][f[1]] = fid
            names.setdefault(fid, f[2])
        elif f[0] == "N":
            names.setdefault(f"{DEPT}-{f[1]}", f[2])
        else:
            start, end = f[1].split("-")
            cur["sessions"].append(dict(day=f[0], start=start, end=end, subject=f[2],
                                        room=f[3] if len(f) > 3 and f[3] else None,
                                        batches=[tuple(x.split("-", 1)) for x in f[4].split(";")] if len(f) > 4 else []))
    return sections, names, wef


def build(cluster, sem):
    src = os.path.join(DATA, f"cluster_{cluster}_sem{sem}.txt")
    out = os.path.join(HERE, "..", f"02_cluster_{cluster}_sem{sem}.cypher")
    sections, names, wef = parse(src)
    courses = COURSES[sem]
    sem_id = f"{DEPT}-{PROGRAM}-{YEAR}-S{sem}"
    sec_id = lambda s: f"{sem_id}-{s}"
    b = Builder()
    faculty = OrderedDict()

    def add_faculty(fid):
        dept, ini = fid.split("-", 1)
        faculty.setdefault(fid, dict(initials=ini, name=names.get(fid), dept=dept, cluster=dept == DEPT))

    allots, batches, classes = [], [], OrderedDict()
    lab_rooms = set()
    for sec, s in sections.items():
        for subj, c in courses.items():
            t = s["teachers"].get(subj)
            if t:
                add_faculty(t)
            allots.append(dict(id=f"{sec_id(sec)}-{c['code']}", section=sec_id(sec), course=c["code"], teacher=t))
        items = []
        for x in s["sessions"]:
            what = f"{sec} {x['subject']}"
            if x["subject"] == "SEMINAR" or x["subject"].startswith("DIP-MATH"):
                if s["grid"] == "A" and x["start"] == "10:45":
                    b.note(f"{sec}: the Seminar / Workshop / Proctor Meet on {x['day']} is printed in the tea break "
                           "(10:45-11:15), which is not a period, so it is left out.")
                    continue
                slots = b.slots(s["grid"], x["day"], x["start"], x["end"], what)
                name = SEMINAR if x["subject"] == "SEMINAR" else x["subject"]
                items.append(dict(id=f"{sec_id(sec)}-A-{slots[0]}", name=name, section=sec_id(sec), allot=None, type="A",
                                  slots=slots, rooms=[], faculty=[], batches=[]))
                continue
            slots = b.slots(s["grid"], x["day"], x["start"], x["end"], what)
            label = x["subject"]
            if label.endswith(" LAB"):
                label, typ = label[:-4], "P"
            elif label.endswith("_T"):
                label, typ = label[:-2], "T"
            else:
                typ = "L"
            subject = "AE" if (sem == 5 and label == "CC") else label
            course = courses[subject]
            allot = f"{sec_id(sec)}-{course['code']}"
            rooms = b.room_ids(x["room"]) if x["room"] else []
            if not x["room"]:
                b.note(f"{sec} {subject} on {x['day']} {x['start']} has no room in the timetable.")
            if typ == "P":
                lab_rooms.update(rooms)
                fac, bids = [], []
                for name, ini in x["batches"]:
                    fid = f"{DEPT}-{ini}"
                    add_faculty(fid)
                    bid = f"{allot}-{name}"
                    batches.append(dict(id=bid, allot=allot, name=name, faculty=fid, type="LAB"))
                    bids.append(bid)
                    if fid not in fac:
                        fac.append(fid)
            else:
                t = s["teachers"].get(subject)
                fac, bids = ([t] if t else []), []
            name = {"L": course["short"], "T": course["short"] + " Tutorial", "P": course["short"] + " Lab"}[typ]
            items.append(dict(id=f"{allot}-{typ}-{slots[0]}", name=name, section=sec_id(sec), allot=allot, type=typ,
                              slots=slots, rooms=rooms, faculty=fac, batches=bids))
        classes[sec] = items

    # a named room of another block (PG 6016, MEL CR 1, ...) that is not a lab is a classroom
    for rid, r in b.rooms.items():
        if r["building"] == "OTHER" and rid not in lab_rooms and not re.search(r"LAB|SH$", r["number"], re.I):
            r["type"] = "CLASSROOM"
            b.notes = [n.replace(f"Room '{r['number']}': block, floor and type are not given. Placed in a block called OTHER "
                                 "(floor 0) as a LAB, because a lab session is held there.",
                                 f"Room '{r['number']}': block and floor are not given. Placed in a block called OTHER "
                                 "(floor 0) as a CLASSROOM.") for n in b.notes]
    b.note("Copied by hand from the timetable; course codes and L-T-P are the same as cluster E.")
    if sem == 5:
        b.note("PE is an elective slot (no teacher), Mini Project is not timetabled, CC LAB is the lab of the AE course. "
               "EVS (1-0-0) has no session in the PDF, so it has no class yet.")
    else:
        b.note("DMS_T is the DMS tutorial (two periods). DIP-MATH (A)/(B) is the diploma-students' mathematics class, "
               "stored as an activity without course, room or teacher, like in cluster E. OOP LAB is the lab of OOP. "
               "Mathematics teachers have no initials in the timetable; theirs are made from the name (department MA).")
    b.note("Faculty are identified by the initials printed in the timetable; a teacher with the same initials in "
           "another cluster is the same person. Where only initials are given, the name is the initials.")
    b.note("Rooms: numbers such as 403 or PJ-106 are placed in block PJ on the floor of the first digit; "
           "named rooms (LAB-SH, ISE-SH, 2F LAB 4, PG-EI1, ...) are kept as written in block OTHER.")
    grids = {n: s["grid"] for n, s in sections.items()}
    b.note("Schedules: " + ", ".join(f"{n} follows {g}" for n, g in grids.items()) +
           ". A: tea 10:45-11:15, lunch 14:00-14:55. B: tea 09:50-10:20, lunch 13:05-14:00. C: tea 09:50-10:20, lunch 14:00-14:55.")

    d = wef.split("-")
    write_cypher(
        out, b,
        header=[f"Cluster {cluster}, semester {sem}: {', '.join(f'{n} [{s['code']}]' for n, s in sections.items())}",
                f"Generated from data/cluster_{cluster}_sem{sem}.txt by tools/build_cypher_from_text.py",
                "B.M.S. College of Engineering, Bangalore - 560019 - Department of Computer Science and Engineering",
                f"September 2026 - December 2026, effective from {d[2]}/{d[1]}/{d[0]}"],
        dept=DEPT, program=PROGRAM, year=YEAR, sem=sem, term="ODD", cluster=cluster, grid=grids,
        sections=OrderedDict((n, s["code"]) for n, s in sections.items()), wef=wef,
        courses=OrderedDict((c["code"], c) for c in courses.values()), faculty=faculty,
        allots=allots, batches=batches, classes=classes, departments=[MATH] if sem == 3 else ())
    return names


if __name__ == "__main__":
    seen = {}
    for arg in (sys.argv[1:] or ["A5", "B5", "C5", "D5", "C3", "D3", "E3"]):
        cl, sem = arg[0], int(arg[1])
        for fid, name in build(cl, sem).items():
            if fid in seen and seen[fid][1] != name:
                print(f"WARNING: {fid} is '{seen[fid][1]}' in {seen[fid][0]} but '{name}' in {arg}")
            seen.setdefault(fid, (arg, name))
        print()
