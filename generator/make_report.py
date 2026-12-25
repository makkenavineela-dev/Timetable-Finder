"""
Builds generator/docs/Timetable_Generator_Rules_and_Algorithm.pdf: the rules, how the CP-SAT algorithm
works, and the result of the last run. Reads config.json and output/timetable.json, so run
generate.py first. The PDF is printed with Microsoft Edge or Google Chrome (headless).

    python generator/make_report.py
"""
import argparse
import html
import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
DOCS = HERE / "docs"
PDF = DOCS / "Timetable_Generator_Rules_and_Algorithm.pdf"
BROWSERS = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
]

e = html.escape


def table(head, rows, cls=""):
    th = "".join(f"<th>{h}</th>" for h in head)
    tr = "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in rows)
    return f'<table class="{cls}"><thead><tr>{th}</tr></thead><tbody>{tr}</tbody></table>'


def section_grid(meta, classes, sec_id):
    breaks = {b["after"]: b for b in meta["breaks"]}
    head = "<th>Day</th>"
    for p in meta["periods"]:
        head += f"<th>{p['start']}<br>{p['end']}</th>"
        if p["n"] in breaks:
            head += f'<th class="brk">{breaks[p["n"]]["label"]}</th>'
    body = ""
    mine = [c for c in classes if c["section"] == sec_id]
    for di, d in enumerate(meta["days"]):
        row, skip = f"<td><b>{d['id']}</b></td>", 0
        for p in meta["periods"]:
            if skip:
                skip -= 1
            else:
                c = next((x for x in mine if x["day"] == d["id"] and x["periods"][0] == p["n"]), None)
                if c:
                    row += f'<td class="t{c["type"]}" colspan="{len(c["periods"])}">{e(c["label"])}</td>'
                    skip = len(c["periods"]) - 1
                else:
                    row += "<td></td>"
            if p["n"] in breaks and di == 0:
                row += f'<td class="brk" rowspan="{len(meta["days"])}"></td>'
        body += f"<tr>{row}</tr>"
    return f'<table class="grid"><thead><tr>{head}</tr></thead><tbody>{body}</tbody></table>'


def build_html(cfg, data):
    meta, classes = data["meta"], data["classes"]
    lim, w = cfg["limits"], cfg["weights"]
    sections = meta["sections"]
    pe = (cfg.get("fixed_common_slots") or [{"code": "-", "short": "PE", "label": "PE", "name": "No fixed slot set", "slots": []}])[0]
    pe_slots = ", ".join(f"{d} P{p}" for d, p in pe["slots"]) or "none set"
    pinfo = {p["n"]: p for p in cfg["periods"]}
    pe_times = ", ".join(f"{d} {pinfo[p]['start']}-{pinfo[p]['end']}" for d, p in pe["slots"]) or "none set"

    # weekly load per section
    load_rows, total = [], 0
    for c in cfg["courses"]:
        if not c.get("schedule", True):
            continue
        parts, periods = [], 0
        for typ, rule in cfg["ltp_rules"].items():
            n = c.get(typ, 0) * rule["periods_per_credit"] // rule["periods_per_class"]
            if n:
                parts.append(f"{n} &times; {rule['name'].lower()} ({rule['periods_per_class']} period{'s' if rule['periods_per_class'] > 1 else ''})")
                periods += n * rule["periods_per_class"]
        total += periods
        load_rows.append([f"<b>{c['short']}</b>", e(c["name"]), c["code"], f"<span class='nw'>{c['L']}-{c['T']}-{c['P']}</span>", "<br>".join(parts), periods])
    for fx in cfg.get("fixed_common_slots", []):
        times = ", ".join(f"{d} {pinfo[p]['start']}-{pinfo[p]['end']}" for d, p in fx["slots"])
        load_rows.append([f"<b>{e(fx['short'])}</b>", e(fx["name"]), fx["code"], "-", f"{len(fx['slots'])} &times; fixed period: {times}", len(fx["slots"])])
        total += len(fx["slots"])
    for a in cfg.get("activities", []):
        load_rows.append([f"<b>{a['short']}</b>", e(a["label"]), "-", "-", f"{a['classes']} &times; activity", a["classes"] * a.get("length", 1)])
        total += a["classes"] * a.get("length", 1)
    load_rows.append(["", "<b>Total per section</b>", "", "", "", f"<b>{total}</b>"])

    cluster_rows = [[f"<b>{cl}</b>", ", ".join(f"6{x}" for x in letters), len(letters)] for cl, letters in cfg["clusters"].items()]
    bell_rows = []
    breaks = {b["after"]: b for b in cfg["breaks"]}
    for p in cfg["periods"]:
        bell_rows.append([f"P{p['n']}", f"{p['start']} - {p['end']}", p.get("penalty", 0)])
        if p["n"] in breaks:
            b = breaks[p["n"]]
            bell_rows.append([f"<i>{b['label']}</i>", f"<i>{b['start']} - {b['end']}</i>", "<i>no class</i>"])

    checks = "".join(f'<tr><td class="{"ok" if c["ok"] else "bad"}">{"OK" if c["ok"] else "FAIL"}</td><td>{e(c["rule"])}</td></tr>' for c in meta["checks"])
    st = meta["stats"]
    solver = meta["solver"]

    caps = lim["max_sections_same_class_per_period"]
    hard = [
        ["H1", "Every course gets its weekly L-T-P classes", "L credits &rarr; 1-period lectures; T and P credits &rarr; 2-period blocks (one per credit)", "Syllabus L-T-P, 5th sem DEV-T and lab blocks"],
        ["H2", "A section has at most one class in any period", "No student clash", "Basic timetable rule"],
        ["H3", f"PE is at the same periods for every section ({pe_slots})", "Elective students come from many sections, so all sections must be free together. Set by hand.", "PE synchronised in all 5th sem clusters"],
        ["H4", "2-period classes are back to back and never cross tea or lunch", "A lab or tutorial is one continuous block", "Lab and tutorial blocks in 5th sem PDFs"],
        ["H5", f"At most {lim.get('max_same_class_per_day', 1)} class of the same course and type per day", "3 lectures &rarr; 3 different days", "Spread seen in 5th sem (rule R11)"],
        ["H6", f"At most {lim['max_periods_per_day']} periods a day per section", "No overloaded day", "Policy choice"],
        ["H7", f"At most {caps['L']} sections have the same course class in the same period", "No teacher data yet: keeps the timetable possible to staff later", "Teacher-availability proxy"],
        ["H8", f"At most {lim['max_sections_in_labs_per_period']} sections are in a lab at the same time", "No lab-room data yet: keeps lab rooms possible to assign later", "Lab-room proxy"],
        ["H9", "Locked classes stay where they were placed by hand", "Manual changes always win", "Locks in config.json"],
        ["H10", "Blocked periods are never used", "For example a section that has no class on Saturday afternoon", "Blocked list in config.json"],
    ]
    soft = [
        ["Free period between two classes of a day", w["gap_period"], "per free period"],
        ["Coming to college for only one class", w["single_class_day"], "per such day"],
        [f"More than {w['day_load_target']} periods in a day", w["day_load_above"], "per extra period"],
        ["The same course twice in one day (e.g. lecture + lab)", w["same_course_twice_a_day"], "per extra class"],
        ["Early periods (8:00 - 10:45)", "12 / 10 / 6", "per period used (P1 / P2 / P3)"],
        ["Last period (16:45 - 17:40)", 12, "per period used"],
        ["15:50 - 16:45", 1, "per period used"],
        ["Saturday", next((d["penalty"] for d in cfg["days"] if d["id"] == "SAT"), 0), "per period used"],
        ["Moving a class away from the last timetable (repair mode only)", w["changed_class_in_repair"], "per class moved"],
    ]

    first = sections[0]["id"]
    second = next((s["id"] for s in sections if s["cluster"] != sections[0]["cluster"]), sections[-1]["id"])

    return f"""<!doctype html><html><head><meta charset="utf-8"><title>Timetable Generator - Rules and Algorithm</title>
<style>
@page {{ size: A4; margin: 16mm 14mm 16mm 14mm; }}
body {{ font: 10.5pt/1.5 "Segoe UI", Arial, sans-serif; color: #1d2430; }}
h1 {{ font-size: 22pt; margin: 0 0 4px; color: #1f3864; }}
h2 {{ font-size: 14.5pt; color: #1f3864; border-bottom: 2px solid #1f3864; padding-bottom: 3px; margin: 22px 0 10px; }}
h3 {{ font-size: 11.5pt; margin: 14px 0 6px; color: #2a3b5c; }}
.cover {{ border-left: 6px solid #1f3864; padding: 8px 0 8px 16px; margin-bottom: 18px; }}
.muted {{ color: #5d6675; }}
table {{ border-collapse: collapse; width: 100%; margin: 6px 0 10px; font-size: 9.5pt; page-break-inside: auto; }}
tr {{ page-break-inside: avoid; }}
th, td {{ border: 1px solid #c9ced6; padding: 4px 6px; text-align: left; vertical-align: top; }}
th {{ background: #1f3864; color: #fff; font-weight: 600; }}
.keep {{ break-inside: avoid; page-break-inside: avoid; }}
.nw {{ white-space: nowrap; }}
table.grid {{ table-layout: fixed; }}
table.grid th:first-child {{ width: 34px; }}
table.grid th, table.grid td {{ text-align: center; vertical-align: middle; font-size: 8.5pt; padding: 3px; height: 26px; }}
table.grid th.brk, table.grid td.brk {{ background: #eceef1; width: 14px; color: #1d2430; font-size: 7pt; }}
.tL {{ background: #dcebfa; }} .tT {{ background: #e4f4dd; }} .tP {{ background: #fde9d2; }}
.tE {{ background: #ede1f7; font-weight: 600; }} .tA {{ background: #eeeeee; font-style: italic; }}
.ok {{ color: #2e7d32; font-weight: 700; }} .bad {{ color: #c62828; font-weight: 700; }}
.box {{ border: 1px solid #c9ced6; border-radius: 6px; padding: 8px 12px; margin: 8px 0; background: #f6f8fb; page-break-inside: avoid; }}
.flow {{ display: flex; align-items: stretch; gap: 0; margin: 10px 0 14px; }}
.flow div.step {{ flex: 1; border: 1.5px solid #1f3864; border-radius: 6px; padding: 6px 8px; font-size: 9pt; background: #f6f8fb; }}
.flow div.step b {{ display: block; color: #1f3864; }}
.flow div.arrow {{ align-self: center; padding: 0 4px; font-size: 14pt; color: #1f3864; }}
code, pre {{ font-family: Consolas, "Courier New", monospace; font-size: 8.8pt; }}
pre {{ background: #f3f4f6; border: 1px solid #dde1e7; border-radius: 5px; padding: 7px 9px; white-space: pre-wrap; page-break-inside: avoid; margin: 6px 0; }}
.stats {{ display: flex; flex-wrap: wrap; gap: 8px; }}
.stat {{ border: 1px solid #c9ced6; border-radius: 6px; padding: 6px 10px; min-width: 120px; }}
.stat b {{ display: block; font-size: 15pt; color: #1f3864; }}
.pb {{ page-break-before: always; }}
ol, ul {{ margin: 4px 0 8px; padding-left: 22px; }}
li {{ margin: 2px 0; }}
</style></head><body>

<div class="cover">
  <h1>Timetable Generator</h1>
  <div style="font-size:13pt">Rules and how the algorithm works &mdash; CSE 6th semester, sections 6A to 6V</div>
  <div class="muted">B.M.S. College of Engineering, Department of CSE &middot; Timetable Finder project &middot; generated {meta['generated']}</div>
</div>

<h2>1. What it does</h2>
<p>The generator builds a weekly timetable for all <b>{len(sections)} sections</b> in <b>{len(cfg['clusters'])} clusters</b> of the 6th semester.
It decides, for every section, <b>which subject is taught on which day and in which period</b>. Faculty and rooms are not part of this step:
they can be added later on top of the result. Two limits (H7, H8 below) keep the timetable possible to staff and to fit into lab rooms.</p>
<p>It uses <b>Constraint Programming</b> with the <b>CP-SAT solver</b> from Google OR-Tools. Unlike a genetic algorithm or other trial-and-error
method, CP-SAT never breaks a hard rule, and it can <b>prove</b> that the timetable it returns is the best possible one under the rules
(status OPTIMAL).</p>
<div class="flow">
  <div class="step"><b>1. Input</b>config.json: clusters, courses (L-T-P), bell schedule, PE slots, locks, limits</div><div class="arrow">&rarr;</div>
  <div class="step"><b>2. Model</b>yes/no variable for every class and possible start; rules as equations</div><div class="arrow">&rarr;</div>
  <div class="step"><b>3. Solve</b>CP-SAT searches with all CPU cores and finds the lowest-penalty timetable</div><div class="arrow">&rarr;</div>
  <div class="step"><b>4. Check</b>an independent check re-tests every hard rule</div><div class="arrow">&rarr;</div>
  <div class="step"><b>5. Output</b>Excel, HTML viewer, CSV and JSON (for Neo4j)</div>
</div>

<h2>2. Input data</h2>
<h3>2.1 Sections and clusters</h3>
{table(["Cluster", "Sections", "Count"], cluster_rows)}
<p class="muted">Clusters are taken from the 5th semester timetables (same section letters move up to 6th semester). Cluster B comes from the rules workbook.</p>

<div class="keep"><h3>2.2 Courses and weekly load per section</h3>
{table(["Short", "Course", "Code", "L-T-P", "Weekly classes", "Periods"], load_rows)}</div>
<p class="muted">Rule used: classes per week = credits &times; periods per credit &divide; periods per class. Lecture: 1 &times; 1 &divide; 1. Tutorial and lab: 1 credit = 2 periods as one 2-period block.
Lab classes are for the whole section (batches B1-B4 at the same time, as in the 5th semester timetables).</p>

<h3>2.3 Bell schedule (same for all sections)</h3>
{table(["Period", "Time", "Penalty (soft)"], bell_rows)}
<p class="muted">Working days: {", ".join(d["id"] for d in cfg["days"] if d.get("working", True))}. Saturday is allowed but avoided (penalty).</p>

<h2 class="pb">3. Rules</h2>
<h3>3.1 Hard rules &mdash; always met</h3>
{table(["#", "Rule", "Meaning", "Where it comes from"], hard)}
<div class="keep"><h3>3.2 Soft rules &mdash; met as well as possible</h3>
<p>Each soft rule gives penalty points. The solver looks for the timetable with the <b>lowest total</b>. Higher points = avoided more strongly.</p>
{table(["Soft rule", "Points", "Counted"], soft)}</div>
<p class="muted">The defaults follow the 5th semester timetables: classes run mostly 11:15 - 16:45, mornings and the last period are almost never used,
and Saturday is rarely needed. All numbers can be changed in <code>config.json</code>.</p>

<h2>4. How the algorithm works</h2>
<h3>Step 1 &mdash; turn the timetable into yes/no questions</h3>
<p>For every class that must be placed and every place it could start, the program creates one yes/no variable:</p>
<pre>Is "ML lecture" of 6A on MON 11:15?   yes / no
Is "ML lecture" of 6A on MON 12:10?   yes / no
...
Is "BDA LAB" of 6A on THU 14:55-16:45?   yes / no</pre>
<p>Places that are impossible are never created: PE periods, blocked periods, and 2-period starts that would cross tea or lunch.
For this semester that is <b>{solver['variables']:,} variables</b>. Finding the timetable = choosing which ones are "yes".</p>

<div class="keep"><h3>Step 2 &mdash; write every rule as an equation on those variables</h3>
<pre># H1: each course gets exactly its weekly classes
sum(all starts of "ML lecture" of 6A) == 3

# H5: at most one per day  ->  3 lectures on 3 different days
sum(starts of "ML lecture" of 6A on MON) &lt;= 1

# H2: one class per period (PE periods count as busy)
sum(classes of 6A that cover MON 12:10) &lt;= 1

# H7 / H8: across sections
sum(sections with an ML lecture at MON 12:10) &lt;= {caps['L']}
sum(sections in any lab at MON 14:55)      &lt;= {lim['max_sections_in_labs_per_period']}

# H9: a class placed by hand
"ML LAB of 6A on WED 14:55" == yes</pre></div>
<p>Soft rules become a cost to minimise. Example &mdash; a free period <i>p</i> is a gap when there is a class before it, a class after it and none in it:</p>
<pre>gap[p] &gt;= before[p] + after[p] - 1 - busy[p]
minimise  {w['gap_period']}&times;gaps + {w['single_class_day']}&times;one-class days + {w['day_load_above']}&times;heavy days + {w['same_course_twice_a_day']}&times;same course twice + period/day penalties</pre>

<div class="keep"><h3>Step 3 &mdash; search (how CP-SAT finds the answer quickly)</h3>
<p>Trying every combination is impossible (far more than the number of atoms in the universe). CP-SAT combines four techniques:</p>
<ol>
<li><b>Propagation.</b> Every decision immediately removes options that are no longer possible. Placing ML at MON 12:10 for 6A removes every other
class of 6A at MON 12:10 and every other ML lecture of 6A on Monday.</li>
<li><b>Learning from dead ends (clause learning).</b> When the search reaches a point where something cannot be placed, it works out <i>why</i> and
stores that reason as a new rule, so it never makes the same mistake again.</li>
<li><b>Improving a good timetable (Large Neighbourhood Search).</b> Once a valid timetable exists, it repeatedly frees a part of it (for example two days of three
sections) and re-solves only that part with a lower cost. This gives the strength of a genetic algorithm without ever breaking a hard rule.</li>
<li><b>Parallel search and bounds.</b> Several strategies run on all CPU cores and share what they learn. At the same time the solver computes a
<b>lower bound</b> &mdash; the best cost any timetable could have. When the found cost equals the bound, the timetable is proven <b>OPTIMAL</b>.</li>
</ol></div>

<h3>Step 4 &mdash; result and check</h3>
{table(["Status", "Meaning"], [
    ["<b>OPTIMAL</b>", "No timetable with a lower penalty exists under these rules."],
    ["<b>FEASIBLE</b>", "A valid timetable, every hard rule met; the time limit ran out before optimality was proven. The gap to the best possible is shown."],
    ["<b>INFEASIBLE</b>", "The hard rules cannot all be met (e.g. too many classes for the week). Loosen a limit, lock or blocked period."],
])}
<p>After solving, a separate function (<code>validate()</code>) re-checks every hard rule directly on the finished timetable without using the model,
so a mistake in the model would show up as FAIL.</p>

<h3>Why not a genetic algorithm?</h3>
{table(["", "Genetic algorithm", "CP-SAT (used)"], [
    ["Hard rules", "Only penalised: results can still contain clashes", "Never broken"],
    ["Best possible?", "Unknown, no proof", "Proven OPTIMAL, or the gap is shown"],
    ["Impossible input", "Returns a bad timetable anyway", "Says INFEASIBLE"],
    ["Tuning", "Population, mutation, crossover rates", "None needed; just the rules and weights"],
    ["Same input again", "Different random result", "Same quality every time"],
])}

<h2 class="pb">5. Manual PE slots, locks and later changes</h2>
<ul>
<li><b>PE slots</b> (<code>fixed_common_slots</code>): chosen by hand, the same for all sections. Currently <b>{pe_times}</b>. Nothing else can be placed there.</li>
<li><b>Locks</b> (<code>locks</code>): any class placed by hand, for example
<code>{{"section": "6A", "course": "ML", "type": "P", "day": "WED", "period": 7}}</code>. The solver builds everything else around it.</li>
<li><b>Blocked periods</b> (<code>blocked</code>): periods a section (or all sections) must keep free.</li>
<li><b>Repair mode</b> (<code>--repair</code>): after a change, the solver starts from the last timetable and adds {w['changed_class_in_repair']} points for every
class it moves, so it moves as few classes as possible. Only the classes that now clash are moved.
Test: moving all three PE slots for all 22 sections moved 68 classes, of which 66 had to move because they sat in the new PE periods.</li>
<li>For a large change (all PE slots), a fresh run usually gives a nicer week, because repair prefers keeping classes in place over avoiding Saturday or free periods.</li>
</ul>
<pre>python generator/generate.py            # new timetable
python generator/generate.py --repair   # keep the last timetable, move as few classes as possible
python generator/make_report.py         # this PDF</pre>

<h2>6. Code structure (generator/generate.py)</h2>
{table(["Part", "What it does"], [
    ["<code>Problem</code>", "Reads config.json: sections from clusters, classes from L-T-P, PE slots, blocked periods; finds back-to-back periods (no break in between)."],
    ["<code>Problem.starts()</code>", "Every day and first period where a class may start (no PE, no blocked period, no break inside a 2-period block)."],
    ["<code>build_and_solve()</code>", "Creates the yes/no variables, adds hard rules H1-H10, the soft-rule cost and repair cost, runs CP-SAT (time limit, 8 workers)."],
    ["<code>validate()</code>", "Independent re-check of every hard rule and quality numbers (free periods, Saturday, early and late periods)."],
    ["<code>write_outputs()</code>, <code>write_excel()</code>", "timetable.json / .csv (for Neo4j), timetables.xlsx (one sheet per section, college layout), timetables.html (viewer)."],
])}

<h2>7. Result of the current run</h2>
<p>Solver status: <b>{solver['status']}</b> in {solver['seconds']} s &middot; cost {solver['objective']:g} (best possible {solver['best_bound']:g}) &middot; {solver['variables']:,} variables.</p>
<div class="stats">
  <div class="stat"><b>{st['sections']}</b>sections</div>
  <div class="stat"><b>{st['classes']}</b>classes placed</div>
  <div class="stat"><b>{st['free_periods_between_classes']}</b>free periods between classes</div>
  <div class="stat"><b>{st['periods_on_saturday']}</b>periods on Saturday</div>
  <div class="stat"><b>{st['periods_before_11_15']}</b>periods before 11:15</div>
  <div class="stat"><b>{st['periods_after_16_45']}</b>periods after 16:45</div>
  <div class="stat"><b>{st['max_sections_in_labs_at_once']}</b>max sections in labs at once</div>
</div>
<div class="keep"><h3>Hard-rule check</h3>
<table><tbody>{checks}</tbody></table></div>

<div class="keep"><h3>Example: section {first}</h3>
{section_grid(meta, classes, first)}</div>
<div class="keep"><h3>Example: section {second}</h3>
{section_grid(meta, classes, second)}
<p class="muted">Lecture = blue, tutorial = green, lab = orange, PE (fixed) = purple, seminar / proctor meet = grey. All 22 sections are in timetables.xlsx and timetables.html.</p></div>

<div class="keep"><h2>8. Assumptions and next steps</h2>
<ul>
<li>Sections keep their 5th semester cluster; cluster B comes from the rules workbook (its PDF was not provided).</li>
<li>PE slots follow the senior 6A sample; change them in config.json.</li>
<li>Research Methodology and IPR is scheduled as 3 lectures; set <code>"schedule": false</code> if it is MOOC / NPTEL only.</li>
<li>One bell schedule (tea 10:45, lunch 14:00) for all clusters.</li>
<li>Without faculty and room data, rules H7 and H8 stand in for teacher and lab-room availability.
When that data is available, the same model takes real "no teacher clash" and "no room clash" rules.</li>
<li>Next: load the result into Neo4j so it appears in Timetable Finder (Section, Floors, Free rooms tabs).</li>
</ul></div>
</body></html>"""


def main():
    ap = argparse.ArgumentParser(description="Build the rules-and-algorithm PDF from the last timetable.")
    ap.add_argument("--config", default=str(HERE / "semesters" / "2026-27" / "6" / "config.json"))
    ap.add_argument("--out", default=str(HERE / "semesters" / "2026-27" / "6" / "output"), help="folder that holds timetable.json")
    ap.add_argument("--pdf", default=str(PDF))
    args = ap.parse_args()
    pdf = Path(args.pdf)
    cfg = json.loads(Path(args.config).read_text(encoding="utf-8"))
    out = Path(args.out) / "timetable.json"
    if not out.exists():
        sys.exit("Run generate.py first: output/timetable.json is missing.")
    data = json.loads(out.read_text(encoding="utf-8"))
    pdf.parent.mkdir(parents=True, exist_ok=True)
    src = pdf.parent / "report.html"
    src.write_text(build_html(cfg, data), encoding="utf-8")
    browser = next((b for b in BROWSERS if Path(b).exists()), None)
    if not browser:
        sys.exit(f"No Edge or Chrome found. Open {src} in a browser and print it to PDF.")
    subprocess.run([browser, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    f"--print-to-pdf={pdf}", src.as_uri()], check=True, capture_output=True, timeout=120)
    src.unlink()
    print(f"Written: {pdf}")


if __name__ == "__main__":
    main()
