# Timetable generator (6th semester, sections 6A-6V)

Builds a clash-free weekly timetable for every section with **subjects and times only** (no faculty, no rooms),
using Google OR-Tools **CP-SAT**. It is exact: `OPTIMAL` means no better timetable exists under the rules in `config.json`.

```powershell
pip install -r generator/requirements.txt
python generator/generate.py            # new timetable
python generator/generate.py --repair   # keep the last one, move as few classes as possible
```

Output in `generator/output/`:

| File | What it is |
|---|---|
| `timetables.html` | Open in a browser: one section, a whole cluster, period load, check report |
| `timetables.xlsx` | One sheet per section in the college layout, an all-sections sheet, and the check report |
| `timetable.csv` / `timetable.json` | Every class (section, day, periods, course, type) for importing into Neo4j |

## What you change in `config.json`

- **`fixed_common_slots`**: the PE periods, set by hand, the same for all 22 sections. Nothing else is placed there.
- **`locks`**: classes you place by hand, e.g. `{"section": "6A", "course": "ML", "type": "P", "day": "WED", "period": 7}`
  (`period` = first period; type `L`, `T`, `P`, or `A` with `"course": "SEM"` for the seminar period).
- **`blocked`**: periods no class may use, for all or some sections.
- **`courses`**: L-T-P per course; `"schedule": false` keeps a course off the timetable (e.g. RMI if it is MOOC only).
- **`clusters`**: which section letters are in which cluster.
- **`days`** / **`periods`**: working days, bell schedule, and how much each day/period is avoided (`penalty`).
- **`limits`**: hard limits (see below). **`weights`**: soft preferences.

### Changing the timetable later

1. Edit `config.json` (move PE, add a lock, block a period).
2. Run `python generator/generate.py --repair`. Everything that can stay where it was stays; only clashing classes move.
   For a big change (for example moving all PE slots) a fresh run without `--repair` usually gives a nicer week,
   because repair prefers keeping classes in place over avoiding Saturday or free periods.

## Rules

Hard (always met, checked again after solving):

1. Each course gets its L-T-P classes: L = one 1-period lecture per credit, T and P = one 2-period block per credit.
2. One class per period per section; PE slots are identical for every section.
3. 2-period blocks are back to back and never cross tea or lunch.
4. At most one class of the same course and type per day (3L = 3 different days).
5. At most 6 periods a day per section.
6. **No teacher or room data yet**, so to keep the result possible to staff: at most 4 sections have the same course
   class in the same period, and at most 6 sections are in a lab at the same time (`limits`).

Soft (minimised): free periods between classes, early (before 11:15) and late (after 16:45) periods, Saturday,
days with a single class, days over 5 periods, the same course twice in one day.

The defaults come from the 5th semester timetables (clusters A, C, D, E) and the senior 6A sample:
classes run mostly 11:15-16:45, labs and tutorials are 2-period blocks, one Seminar/Workshop/Proctor period per section.
