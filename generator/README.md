# Timetable generator (one semester at a time)

Builds a clash-free weekly timetable for every section of a semester with **subjects, times, teachers and rooms**,
using Google OR-Tools **CP-SAT**. It is exact: `OPTIMAL` means no better timetable exists under the rules.

## Files

| File | What it is |
|---|---|
| `semesters/<year>/<n>/config.json` | the settings of semester n (sections, subjects, PE periods, bell schedule, rules, academic year) |
| `semesters/<year>/<n>/output/` | the last timetable of semester n (see Output below) |
| `faculty.json` | the teachers by cluster, shared by every semester (id = initials, name, cluster, subjects) |
| `rooms.json` | classrooms and labs, shared by every semester (from the database; `use: false` keeps a room out) |
| `publish.py` | turns a semester's timetable into Cypher for the Timetable Finder database |

`faculty.json` is read from the faculty group list (sheets HOD-A … HOD-E) with
`python generator/tools/import_faculty.py "<the .xlsx>"`. Only names and clusters are kept; running it again keeps the subjects.

```powershell
pip install -r generator/requirements.txt
python generator/generate.py --config generator/semesters/2026-27/6/config.json            # new timetable
python generator/generate.py --config generator/semesters/2026-27/6/config.json --repair   # move as few classes as possible
```

## Several semesters in one academic year (for example the 6th and the 4th)

Semesters of the same academic year and term (even: 2, 4, 6, 8; odd: 1, 3, 5, 7) run at the same time, so a teacher,
classroom or lab can be in only one of them at a time.

1. Generate the 6th semester, check it, and press **Publish to Timetable Finder**. Its sections, classes, teachers and
   rooms are stored in the database (semester `CSE-UG-<year>-S6`), and the Sections, Faculty and Rooms pages show it.
2. Choose **+ Add semester** → 4 (copying the 6th's settings), enter its subjects, and generate. Before every run the server
   reads from the database which teachers and rooms the other published semesters of that year use, and the generator
   keeps them free (also when the bell schedules differ: times are compared, not period numbers). Their periods also count
   for a teacher's weekly and daily limits.
3. Publish the 4th semester. Publishing checks again that nothing clashes with a semester published in between.

Publishing again replaces what was published for that semester; **Take out of Timetable Finder** deletes it from the database.

## Steps of one run

1. **Teachers.** Each subject of each section gets one theory teacher from its own cluster, and each lab gets
   `teachers.lab_teachers` lab teachers (any cluster, own cluster preferred).
2. **Week.** Classes are placed so that no section and no teacher ever has two classes at once, teachers busy in other
   semesters are not used then, and in every period there are enough free classrooms and labs.
3. **Rooms.** Every lecture and tutorial gets a classroom and every lab a lab; never two classes in one room, never a room
   another semester uses then. A section keeps one classroom where it can.

`generate_clusters` limits a run to some clusters (empty = all). `teacher_locks` fixes a teacher by hand.
`rules_on` switches each hard or soft rule on or off. The same switches are on the web page under Rules.

## From the web page

Start Timetable Finder (`start_timetable_finder.bat`) and open the **Generate timetable** tab (http://localhost:3100/#/generate).
Pick the semester at the top. It has a form for every part of the settings:

| Part | What you enter |
|---|---|
| Sections and clusters | academic year, section prefix, the section letters of each cluster |
| Subjects and labs | course code, short name, name, L-T-P, on timetable or not; other weekly periods (seminar) |
| Fixed PE periods | click the periods in a week grid; the same for every section |
| Faculty | teachers by cluster and the subjects each may take |
| Rooms | which classrooms and labs may be used; reload them from the database |
| Locked classes | section, subject, type, day, first period; and periods kept free |
| Days and periods | working days, bell schedule, breaks, and how much each day or period is avoided |
| Rules | hard limits, soft-rule points, solver time limit |
| Result | status, rule check, every section's week with teachers and rooms, downloads, **Publish to Timetable Finder** |

**Generate new timetable** and **Repair last timetable** save the settings and run `generate.py` on the server
(only from the computer that runs it). Generating and publishing need the database (to see the other semesters).
The page needs Python with the packages above; set `PYTHON` in `backend/.env` if `python` is not the right one.

Output in `generator/semesters/<year>/<n>/output/`:

| File | What it is |
|---|---|
| `timetables.html` | Open in a browser: one section, a whole cluster, period load, check report |
| `timetables.xlsx` | One sheet per section in the college layout, an all-sections sheet, and the check report |
| `timetable.csv` / `timetable.json` | Every class (section, day, periods, course, type, teachers, room) |

## What you change in `semesters/<year>/<n>/config.json`

- **`fixed_common_slots`**: the PE periods, set by hand, the same for all 22 sections. Nothing else is placed there.
- **`locks`**: classes you place by hand, e.g. `{"section": "6A", "course": "ML", "type": "P", "day": "WED", "period": 7}`
  (`period` = first period; type `L`, `T`, `P`, or `A` with `"course": "SEM"` for the seminar period).
- **`blocked`**: periods no class may use, for all or some sections.
- **`courses`**: L-T-P per course; `"schedule": false` keeps a course off the timetable (e.g. RMI if it is MOOC only).
- **`clusters`**: which section letters are in which cluster.
- **`days`** / **`periods`**: working days, bell schedule, and how much each day/period is avoided (`penalty`).
- **`limits`**: hard limits (see below). **`weights`**: soft preferences.

### Changing the timetable later

1. Change the settings (move PE, add a lock, block a period).
2. Press **Repair last timetable** (or run `generate.py --repair`). Everything that can stay where it was stays; only clashing classes move.
   For a big change (for example moving all PE slots) a fresh run without `--repair` usually gives a nicer week,
   because repair prefers keeping classes in place over avoiding Saturday or free periods.

## Rules

Hard (always met, checked again after solving):

1. Each course gets its L-T-P classes: L = one 1-period lecture per credit, T and P = one 2-period block per credit.
2. One class per period per section; PE slots are identical for every section.
3. 2-period blocks are back to back and never cross tea or lunch.
4. At most one class of the same course and type per day (3L = 3 different days).
5. At most 6 periods a day per section.
6. No teacher or room has two classes at once, in this semester or in other published semesters of the same year.
7. Optional limits: at most 4 sections have the same course class in the same period, and at most 6 sections are in a
   lab at the same time (`limits`).

Soft (minimised): free periods between classes, early (before 11:15) and late (after 16:45) periods, Saturday,
days with a single class, days over 5 periods, the same course twice in one day.

The defaults come from the 5th semester timetables (clusters A, C, D, E) and the senior 6A sample:
classes run mostly 11:15-16:45, labs and tutorials are 2-period blocks, one Seminar/Workshop/Proctor period per section.
