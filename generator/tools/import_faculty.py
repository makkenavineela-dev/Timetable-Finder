"""Read the cluster-wise faculty list (sheets HOD-A ... HOD-E) into generator/faculty.json -> "faculty" (shared by every semester).

Usage:  python generator/tools/import_faculty.py "C:\\path\\to\\Faculty  CS- 5 Group list -2026.xlsx"

Only the name and the cluster are taken (no phone numbers or mail ids). Each person gets a short id: the
initials already used in the timetables (neo4j/data/*.txt and the cluster E files) when the name matches,
otherwise initials made from the name. Ids are kept unique. Running it again keeps the "subjects" each
person was given in faculty.json.
"""
import json
import re
import sys
from pathlib import Path

import openpyxl

HERE = Path(__file__).resolve().parent
GEN = HERE.parent
ROOT = GEN.parent
CONFIG = GEN / "faculty.json"
TITLES = r"^(dr|prof|ms|mr|mrs)\.?\s*"


def clean_name(raw):
    s = re.sub(r"\s+", " ", str(raw)).strip()
    s = re.sub(r"^(Dr)\.?\s*", "Dr. ", s, flags=re.I)
    words = []
    for w in s.split(" "):
        if w.startswith("("):
            words.append(w.lower())                       # (old) / (new) stay as written, in lower case
        elif len(w) <= 2 and w.rstrip(".").isalpha() and w != "Dr.":
            words.append(w.upper())                       # initials: K R, S V
        else:
            words.append(w[:1].upper() + w[1:].lower())
    return " ".join(words)


def key(name):
    s = re.sub(TITLES, "", name.strip(), flags=re.I).lower()
    s = re.sub(r"\(.*?\)", "", s)
    return " ".join(sorted(re.sub(r"[^a-z ]", " ", s).split()))


def made_initials(name):
    s = re.sub(TITLES, "", name, flags=re.I)
    s = re.sub(r"\(.*?\)", "", s)
    words = [w for w in s.split() if w[0].isalpha()]
    if len(words) == 1:
        return words[0][:3].upper()                       # one-word names: ARPITHA -> ARP
    return "".join(w[0] for w in words).upper()


def id_choices(name, first):
    """Letter-only ids to try when the initials are taken: more letters of the first name, then of the others."""
    s = re.sub(r"\(.*?\)", "", re.sub(TITLES, "", name, flags=re.I))
    words = [re.sub(r"[^A-Za-z]", "", w).upper() for w in s.split()]
    words = [w for w in words if w]
    yield first
    if not words:
        return
    rest = "".join(w[0] for w in words[1:])
    for n in range(2, len(words[0]) + 1):           # ANUSHA V -> AV, ANV, ANUV, ...
        yield words[0][:n] + rest
    for i in range(1, len(words)):                  # then more of the later words
        for n in range(2, len(words[i]) + 1):
            yield "".join(w[0] for w in words[:i]) + words[i][:n] + "".join(w[0] for w in words[i + 1:])


def known_initials():
    """name key -> initials, from the hand-copied timetables and the cluster E .cypher files."""
    out = {}
    for f in sorted((ROOT / "neo4j" / "data").glob("*.txt")):
        for line in f.read_text(encoding="utf-8-sig").splitlines():
            p = [x.strip() for x in line.split("|")]
            if p[0] == "T" and len(p) >= 4:
                out.setdefault(key(p[3]), p[2])
            elif p[0] == "N" and len(p) >= 3:
                out.setdefault(key(p[2]), p[1])
    for f in sorted((ROOT / "neo4j").glob("02_cluster_E_sem*.cypher")):
        for ini, name in re.findall(r"\['CSE-(\w+)', '\w+', '([^']+)'", f.read_text(encoding="utf-8")):
            out.setdefault(key(name), ini)
    return out


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else sys.exit(__doc__)
    wb = openpyxl.load_workbook(src, data_only=True)
    cfg = json.loads(CONFIG.read_text(encoding="utf-8"))
    old = {(f["name"], f["cluster"]): f for f in cfg.get("faculty", [])}
    known = known_initials()
    rows = []
    for ws in wb.worksheets:
        m = re.fullmatch(r"HOD-([A-Z])", ws.title.strip())
        if not m:
            continue
        for row in ws.iter_rows(values_only=True):
            if isinstance(row[0], (int, float)) and row[1] and str(row[1]).strip():
                rows.append((m[1], clean_name(row[1])))
    # initials already used in the timetables are given out first, so nobody else takes them
    ids, used = {}, set()
    for i, (cluster, name) in enumerate(rows):
        ini = known.get(key(name))
        if ini and ini not in used:
            ids[i] = ini
            used.add(ini)
    for i, (cluster, name) in enumerate(rows):
        if i in ids:
            continue
        ini = known.get(key(name)) or made_initials(name)
        fid = next((c for c in id_choices(name, ini) if len(c) <= 8 and c not in used), None)
        n = 2
        while fid is None or fid in used:                   # only if every letter id is taken
            fid, n = f"{ini}{n}", n + 1
        ids[i] = fid
        used.add(fid)
    people = []
    for i, (cluster, name) in enumerate(rows):
        prev = old.get((name, cluster), {})
        people.append({"id": ids[i], "name": name, "cluster": cluster, "subjects": prev.get("subjects", [])})
    if not people:
        sys.exit("No sheet called HOD-A ... HOD-E with names was found.")
    cfg["faculty"] = people
    CONFIG.write_text(json.dumps(cfg, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    by = {}
    for p in people:
        by.setdefault(p["cluster"], []).append(p["id"])
    for cl in sorted(by):
        print(f"Cluster {cl}: {len(by[cl])} teachers  {', '.join(by[cl])}")
    print(f"matched to timetable initials: {sum(1 for p in people if key(p['name']) in known)} of {len(people)}")


if __name__ == "__main__":
    main()
