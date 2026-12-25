// Endpoints of the "Generate timetable" tab. Every semester of every academic year has its own settings and result:
//   generator/semesters/<year>/<n>/config.json and .../output/ ; the faculty list (generator/faculty.json)
//   and the rooms (generator/rooms.json) are shared. Add ?sem=<year>/<n> (for example 2026-27/6) to choose one
//   (a bare number works when only one year has it; default: the latest year's semester 6, or the first one).
//
//   GET  /api/generator/semesters          the semesters, what is generated and published
//   POST /api/generator/semesters          {year, number, from}  add a semester, copying the settings of another (from = key)
//   GET  /api/generator/status             can this browser change settings, is a run going on, is there a result
//   GET  /api/generator/config             the settings (with the shared faculty list and rooms)
//   POST /api/generator/config             check and save the settings
//   POST /api/generator/rooms/reload       read the classrooms and labs from the database again
//   POST /api/generator/run                {mode: 'fresh' | 'repair', config?}  save (if given), then generate.
//                                          Teachers and rooms used by other semesters of the same academic year and
//                                          term (published to the database) are kept free.
//   GET  /api/generator/result             the last timetable
//   POST /api/generator/publish            {remove?}  store the timetable in the database (or take it out again)
//   POST /api/generator/report             build the rules-and-algorithm PDF from the last result
//   GET  /api/generator/download/:file     xlsx | csv | json | html | pdf
//
// Saving, running and publishing only work from this computer and from the page itself (localOnly.js).
// GENERATOR_DIR changes the generator folder (the tests use their own), GENERATOR_PDF the PDF, GENERATOR_NO_DB=1
// skips the database (no other semesters, no publishing), PYTHON the Python program (default python / python3).
import fs from 'node:fs/promises';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import express, { Router } from 'express';
import { localOnly, isLocal } from './localOnly.js';
import { HttpError } from './validate.js';
import { read, change } from './db.js';
import { statements } from '../scripts/load-data.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const GEN_DIR = path.resolve(here, '../../generator');
const PROJECT_DIR = path.resolve(GEN_DIR, '..');

const root = () => process.env.GENERATOR_DIR || GEN_DIR;
const KEY = /^(\d{4}-\d{2})\/(\d{1,2})$/;
const parseKey = (key) => { const m = KEY.exec(key); return { year: m[1], number: m[2] }; };
const paths = (sem) => {
  const { year, number } = parseKey(sem);
  const dir = path.join(root(), 'semesters', year, number);
  return {
    dir,
    config: path.join(dir, 'config.json'),
    out: path.join(dir, 'output'),
    busy: path.join(dir, 'busy.json'),
    published: path.join(dir, 'published.json'),
    cypher: path.join(dir, 'publish.cypher'),
    faculty: path.join(root(), 'faculty.json'),
    rooms: path.join(root(), 'rooms.json'),
    pdf: process.env.GENERATOR_PDF || path.join(GEN_DIR, 'docs', 'Timetable_Generator_Rules_and_Algorithm.pdf')
  };
};
const noDb = () => process.env.GENERATOR_NO_DB === '1';

// the semesters that have settings, as keys "<year>/<n>": years newest first, semesters lowest first
async function semesters() {
  const base = path.join(root(), 'semesters');
  let years = [];
  try { years = (await fs.readdir(base)).filter((y) => /^\d{4}-\d{2}$/.test(y)).sort().reverse(); } catch { /* none yet */ }
  const out = [];
  for (const y of years) {
    let nums = [];
    try { nums = (await fs.readdir(path.join(base, y))).filter((x) => /^\d{1,2}$/.test(x)).sort((a, b) => a - b); } catch { /* not a folder */ }
    for (const n of nums) if (await exists(path.join(base, y, n, 'config.json'))) out.push(`${y}/${n}`);
  }
  return out;
}
async function semOf(req) {
  const all = await semesters();
  const want = String(req.query.sem ?? '');
  if (want) {
    if (KEY.test(want) && all.includes(want)) return want;
    const same = /^\d{1,2}$/.test(want) ? all.filter((k) => k.endsWith(`/${want}`)) : [];
    if (same.length === 1) return same[0];
    throw new HttpError(404, `There is no semester ${want} yet. Add it first.`);
  }
  if (!all.length) throw new HttpError(404, 'No semester has settings yet (generator/semesters/<year>/<n>/config.json).');
  return all.find((k) => k.endsWith('/6')) || all[0];
}
const termOf = (n) => (Number(String(n).split('/').pop()) % 2 === 0 ? 'EVEN' : 'ODD');
const python = () => process.env.PYTHON || (process.platform === 'win32' ? 'python' : 'python3');

const router = Router();
const json = express.json({ limit: '100kb' });
const send = (handler) => (req, res, next) => {
  Promise.resolve().then(() => handler(req.body || {}, req, res)).then((body) => { if (body !== undefined) res.json(body); }).catch(next);
};

async function readJson(file) {
  return JSON.parse(await fs.readFile(file, 'utf8'));
}
async function exists(file) {
  try { await fs.access(file); return true; } catch { return false; }
}
async function mtime(file) {
  try { return (await fs.stat(file)).mtimeMs; } catch { return 0; }
}

/* ------------------------------------------------------------------ checking the settings */
const DAY_IDS = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
const TIME = /^([01]\d|2[0-3]):[0-5]\d$/;
const WEIGHTS = {
  gap_period: [0, 1000], single_class_day: [0, 1000], day_load_above: [0, 1000], day_load_target: [0, 14],
  same_course_twice_a_day: [0, 1000], changed_class_in_repair: [0, 1000],
  teacher_day_load_above: [0, 1000], teacher_load_spread: [0, 1000], lab_teacher_other_cluster: [0, 1000],
  teacher_different_subjects: [0, 1000], room_changes: [0, 1000], lab_changes: [0, 1000]
};
// Every rule that can be switched off on the Rules page. A missing one is on (old config files).
export const RULES = [
  'section_max_periods_day', 'same_class_per_day', 'same_class_cap', 'labs_at_once',
  'teacher_own_cluster', 'lab_teachers_any_cluster', 'theory_teacher_in_lab', 'teacher_max_week', 'teacher_max_day',
  'teacher_max_courses', 'teacher_subjects',
  'gap_period', 'single_class_day', 'day_load_above', 'same_course_twice_a_day', 'day_period_penalties',
  'teacher_day_load_above', 'teacher_load_spread', 'lab_teacher_other_cluster', 'teacher_different_subjects',
  'room_capacity', 'same_room', 'same_lab'
];

// Returns clean settings, or throws a 400 that lists every problem found (shown on the page).
export function cleanConfig(b) {
  const P = [];
  const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);
  const trim = (v) => (typeof v === 'string' ? v.trim() : v);
  const upper = (v, name, re, hint) => {
    const s = typeof v === 'number' ? String(v) : trim(v);
    if (typeof s !== 'string' || !re.test(s.toUpperCase())) { P.push(`${name}: ${hint}`); return ''; }
    return s.toUpperCase();
  };
  const txt = (v, name, max = 120) => {
    const s = trim(v);
    if (typeof s !== 'string' || !s.length || s.length > max || /[\u0000-\u001f<>]/.test(s)) {
      P.push(`${name}: type 1 to ${max} characters (no < or >)`);
      return '';
    }
    return s;
  };
  const num = (v, name, min, max) => {
    const n = typeof v === 'string' && v.trim() !== '' ? Number(v) : v;
    if (!Number.isInteger(n) || n < min || n > max) { P.push(`${name}: a whole number from ${min} to ${max}`); return min; }
    return n;
  };
  const time = (v, name) => {
    const s = trim(v);
    if (typeof s !== 'string' || !TIME.test(s)) { P.push(`${name}: a time like 08:00`); return '00:00'; }
    return s;
  };
  const list = (v, name, max, min = 0) => {
    if (!Array.isArray(v)) { P.push(`${name}: missing`); return []; }
    if (v.length < min) P.push(`${name}: at least ${min}`);
    if (v.length > max) { P.push(`${name}: at most ${max}`); return v.slice(0, max); }
    return v;
  };
  const bool = (v, dflt) => (v === undefined ? dflt : v === true || v === 'true');
  if (!isObj(b)) throw new HttpError(400, 'Send the settings as one JSON object.');

  const semester = upper(b.semester, 'Semester', /^\d{1,2}$/, '1 or 2 digits, for example 6');
  const prefix = upper(b.section_prefix ?? '', 'Section name prefix', /^[A-Z0-9]{0,4}$/, 'up to 4 letters or digits, for example 6');
  const academic_year = trim(b.academic_year ?? '2026-27');
  if (typeof academic_year !== 'string' || !/^\d{4}-\d{2}$/.test(academic_year)) P.push('Academic year: like 2026-27');
  else if (Number(academic_year.slice(2, 4)) + 1 !== Number(academic_year.slice(5)) % 100 && !(academic_year.slice(2, 4) === '99' && academic_year.slice(5) === '00')) {
    P.push(`Academic year ${academic_year}: the second year should follow the first, for example 2026-27`);
  }

  // clusters and sections
  const clusters = {};
  const seenSection = new Map();
  if (!isObj(b.clusters) || !Object.keys(b.clusters).length) P.push('Clusters: add at least one cluster with its sections');
  else {
    const keys = Object.keys(b.clusters);
    if (keys.length > 20) P.push('Clusters: at most 20');
    for (const raw of keys.slice(0, 20)) {
      const cl = upper(raw, `Cluster "${raw}"`, /^[A-Z0-9]{1,4}$/, '1 to 4 letters or digits');
      if (!cl) continue;
      if (clusters[cl]) { P.push(`Cluster ${cl} is listed twice`); continue; }
      const letters = list(b.clusters[raw], `Cluster ${cl} sections`, 30, 1).map((x) =>
        upper(x, `Cluster ${cl} section "${x}"`, /^[A-Z0-9]{1,4}$/, '1 to 4 letters or digits, for example E'));
      for (const x of letters.filter(Boolean)) {
        if (seenSection.has(x)) P.push(`Section ${prefix}${x} is in cluster ${seenSection.get(x)} and cluster ${cl}`);
        else seenSection.set(x, cl);
      }
      clusters[cl] = letters.filter(Boolean);
    }
    if (seenSection.size > 80) P.push('Clusters: at most 80 sections in total');
  }
  const sectionIds = new Set([...seenSection.keys()].map((x) => prefix + x));

  // days
  const days = list(b.days, 'Days', 7, 1).map((d, i) => {
    const o = isObj(d) ? d : {};
    return {
      id: upper(o.id, `Day ${i + 1}`, /^(MON|TUE|WED|THU|FRI|SAT|SUN)$/, 'MON, TUE, WED, THU, FRI, SAT or SUN'),
      name: txt(o.name, `Day ${o.id || i + 1} name`, 20),
      working: bool(o.working, true),
      penalty: num(o.penalty ?? 0, `Day ${o.id || i + 1} penalty`, 0, 1000)
    };
  });
  const dayIds = days.map((d) => d.id);
  if (new Set(dayIds).size !== dayIds.length) P.push('Days: each day only once');
  days.sort((a, c) => DAY_IDS.indexOf(a.id) - DAY_IDS.indexOf(c.id));
  const working = new Set(days.filter((d) => d.working).map((d) => d.id));
  if (!working.size) P.push('Days: at least one working day');

  // periods (numbered 1, 2, 3 ... in order) and breaks
  const periods = list(b.periods, 'Periods', 14, 1).map((p, i) => {
    const o = isObj(p) ? p : {};
    return {
      n: i + 1,
      start: time(o.start, `Period ${i + 1} start`),
      end: time(o.end, `Period ${i + 1} end`),
      penalty: num(o.penalty ?? 0, `Period ${i + 1} penalty`, 0, 1000)
    };
  });
  periods.forEach((p, i) => {
    if (p.end <= p.start) P.push(`Period ${p.n}: the end must be after the start`);
    if (i && p.start < periods[i - 1].end) P.push(`Period ${p.n} starts before period ${i} ends`);
  });
  const pnums = new Set(periods.map((p) => p.n));
  const breaks = list(b.breaks ?? [], 'Breaks', 6).map((x, i) => {
    const o = isObj(x) ? x : {};
    const br = {
      after: num(o.after, `Break ${i + 1}: after period`, 1, Math.max(1, periods.length - 1)),
      label: txt(o.label, `Break ${i + 1} name`, 12),
      start: time(o.start, `Break ${i + 1} start`),
      end: time(o.end, `Break ${i + 1} end`)
    };
    if (br.end <= br.start) P.push(`Break ${br.label || i + 1}: the end must be after the start`);
    // the times decide where the break is; "after period" follows them
    const at = periods.findIndex((p, k) => k + 1 < periods.length && p.end <= br.start && br.end <= periods[k + 1].start);
    if (at < 0) P.push(`Break ${br.label || i + 1} (${br.start}–${br.end}) is not between two periods: change its times or the period times`);
    else br.after = periods[at].n;
    return br;
  });
  breaks.sort((a, c) => a.after - c.after);
  periods.forEach((p, k) => {
    const next = periods[k + 1];
    if (next && p.end !== next.start && !breaks.some((br) => br.after === p.n)) {
      P.push(`There is a gap between period ${p.n} (ends ${p.end}) and period ${next.n} (starts ${next.start}): add a break for it`);
    }
  });

  // how credits become classes
  const ltp = {};
  if (!isObj(b.ltp_rules)) P.push('L-T-P rules: missing');
  else {
    for (const k of ['L', 'T', 'P']) {
      const r = isObj(b.ltp_rules[k]) ? b.ltp_rules[k] : null;
      if (!r) { P.push(`L-T-P rules: ${k} is missing`); continue; }
      ltp[k] = {
        name: txt(r.name, `${k} name`, 20),
        periods_per_credit: num(r.periods_per_credit, `${k} periods per credit`, 1, 4),
        periods_per_class: num(r.periods_per_class, `${k} periods per class`, 1, 4),
        label: txt(r.label, `${k} label`, 30)
      };
    }
  }

  // courses and activities
  const courses = list(b.courses ?? [], 'Courses', 30).map((c, i) => {
    const o = isObj(c) ? c : {};
    const short = upper(o.short, `Course ${i + 1} short name`, /^[A-Z0-9-]{1,10}$/, '1 to 10 letters, for example ML');
    if (short === 'NONE') P.push(`Course ${i + 1} short name: NONE is kept for teachers who take no class; use another name`);
    const course = {
      code: upper(o.code, `Course ${short || i + 1} code`, /^[A-Z0-9]{3,15}$/, '3 to 15 letters and digits, for example 23CS6PCMAL'),
      short,
      name: txt(o.name, `Course ${short || i + 1} name`, 80),
      L: num(o.L ?? 0, `Course ${short || i + 1} L`, 0, 10),
      T: num(o.T ?? 0, `Course ${short || i + 1} T`, 0, 10),
      P: num(o.P ?? 0, `Course ${short || i + 1} P`, 0, 10),
      schedule: bool(o.schedule, true)
    };
    if (course.L + course.T + course.P === 0) P.push(`Course ${short || i + 1}: L, T and P are all 0`);
    return course;
  });
  const activities = list(b.activities ?? [], 'Activities', 10).map((a, i) => {
    const o = isObj(a) ? a : {};
    const short = upper(o.short, `Activity ${i + 1} short name`, /^[A-Z0-9-]{1,10}$/, '1 to 10 letters, for example SEM');
    return {
      code: upper(o.code || short, `Activity ${short || i + 1} code`, /^[A-Z0-9_-]{1,15}$/, '1 to 15 letters or digits'),
      short,
      label: txt(o.label, `Activity ${short || i + 1} name`, 60),
      classes: num(o.classes ?? 1, `Activity ${short || i + 1} classes per week`, 0, 10),
      length: num(o.length ?? 1, `Activity ${short || i + 1} periods`, 1, 4)
    };
  });

  // fixed common slots (PE): the same day and period for every section
  const fixedSeen = new Map();
  const fixed = list(b.fixed_common_slots ?? [], 'Fixed slots', 6).map((f, i) => {
    const o = isObj(f) ? f : {};
    const short = upper(o.short, `Fixed slot ${i + 1} short name`, /^[A-Z0-9-]{1,10}$/, '1 to 10 letters, for example PE');
    const slots = list(o.slots ?? [], `${short || 'Fixed slot'} periods`, 40).map((s) => {
      const day = Array.isArray(s) ? upper(s[0], `${short} day`, /^(MON|TUE|WED|THU|FRI|SAT|SUN)$/, 'a day') : '';
      const n = Array.isArray(s) ? num(s[1], `${short} period`, 1, 14) : 1;
      if (day && !working.has(day)) P.push(`${short}: ${day} is not a working day`);
      if (!pnums.has(n)) P.push(`${short}: period ${n} does not exist`);
      const k = `${day} P${n}`;
      if (fixedSeen.has(k)) P.push(`${k} is used by ${fixedSeen.get(k)} and ${short}`);
      fixedSeen.set(k, short);
      return [day, n];
    });
    return {
      code: upper(o.code || short, `${short || 'Fixed slot'} code`, /^[A-Z0-9_-]{1,15}$/, '1 to 15 letters or digits'),
      short,
      label: txt(o.label, `${short || 'Fixed slot'} label`, 40),
      name: txt(o.name || o.label, `${short || 'Fixed slot'} full name`, 200),
      slots
    };
  });

  const shorts = [...courses.map((c) => c.short), ...activities.map((a) => a.short), ...fixed.map((f) => f.short)].filter(Boolean);
  const dupShort = shorts.filter((s, i) => shorts.indexOf(s) !== i);
  if (dupShort.length) P.push(`Short names must be different: ${[...new Set(dupShort)].join(', ')}`);
  const codes = courses.map((c) => c.code).filter(Boolean);
  if (new Set(codes).size !== codes.length) P.push('Courses: each course code only once');

  // classes placed by hand
  const courseShorts = new Set(courses.map((c) => c.short));
  const activityShorts = new Set(activities.map((a) => a.short));
  const locks = list(b.locks ?? [], 'Locked classes', 300).map((l, i) => {
    const o = isObj(l) ? l : {};
    const lock = {
      section: upper(o.section, `Locked class ${i + 1} section`, /^[A-Z0-9]{1,8}$/, 'a section such as 6A'),
      course: upper(o.course, `Locked class ${i + 1} course`, /^[A-Z0-9-]{1,10}$/, 'a course short name'),
      type: upper(o.type, `Locked class ${i + 1} type`, /^[LTPA]$/, 'L, T, P or A'),
      day: upper(o.day, `Locked class ${i + 1} day`, /^(MON|TUE|WED|THU|FRI|SAT|SUN)$/, 'a day'),
      period: num(o.period, `Locked class ${i + 1} period`, 1, 14)
    };
    const what = `Locked class ${lock.section} ${lock.course}`;
    if (lock.section && !sectionIds.has(lock.section)) P.push(`${what}: there is no section ${lock.section}`);
    if (lock.type === 'A' ? !activityShorts.has(lock.course) : !courseShorts.has(lock.course)) {
      P.push(`${what}: ${lock.type === 'A' ? 'no activity' : 'no course'} with short name ${lock.course}`);
    } else if (lock.type !== 'A') {
      const c = courses.find((x) => x.short === lock.course);
      if (!c[lock.type]) P.push(`${what}: the course has no ${ltp[lock.type] ? ltp[lock.type].name.toLowerCase() : lock.type}`);
    }
    if (lock.day && !working.has(lock.day)) P.push(`${what}: ${lock.day} is not a working day`);
    if (!pnums.has(lock.period)) P.push(`${what}: period ${lock.period} does not exist`);
    return lock;
  });

  // periods kept free
  const blocked = list(b.blocked ?? [], 'Blocked periods', 300).map((x, i) => {
    const o = isObj(x) ? x : {};
    let secs = 'ALL';
    if (o.sections !== 'ALL') {
      secs = list(o.sections, `Blocked periods ${i + 1} sections`, 80, 1).map((s) =>
        upper(s, `Blocked periods ${i + 1} section`, /^[A-Z0-9]{1,8}$/, 'a section such as 6A'));
      secs.filter((s) => s && !sectionIds.has(s)).forEach((s) => P.push(`Blocked periods ${i + 1}: there is no section ${s}`));
    }
    const day = upper(o.day, `Blocked periods ${i + 1} day`, /^(MON|TUE|WED|THU|FRI|SAT|SUN)$/, 'a day');
    const ps = list(o.periods, `Blocked periods ${i + 1} periods`, 14, 1).map((n) => num(n, `Blocked periods ${i + 1} period`, 1, 14));
    ps.filter((n) => !pnums.has(n)).forEach((n) => P.push(`Blocked periods ${i + 1}: period ${n} does not exist`));
    return { sections: secs, day, periods: [...new Set(ps)].sort((a, c) => a - c) };
  });

  // hard limits and soft weights
  const L = isObj(b.limits) ? b.limits : {};
  const caps = isObj(L.max_sections_same_class_per_period) ? L.max_sections_same_class_per_period : {};
  const limits = {
    max_sections_same_class_per_period: {
      L: num(caps.L, 'Same lecture in one period: most sections', 1, 100),
      T: num(caps.T, 'Same tutorial in one period: most sections', 1, 100),
      P: num(caps.P, 'Same lab in one period: most sections', 1, 100)
    },
    max_sections_in_labs_per_period: num(L.max_sections_in_labs_per_period, 'Sections in labs at once', 1, 100),
    max_same_class_per_day: num(L.max_same_class_per_day, 'Same class per day', 1, 10),
    max_periods_per_day: num(L.max_periods_per_day, 'Periods a day', 1, 14),
    time_limit_seconds: num(L.time_limit_seconds, 'Time limit (seconds)', 5, 240),
    workers: num(L.workers, 'CPU workers', 1, 32)
  };
  const W = isObj(b.weights) ? b.weights : {};
  const weights = {};
  for (const [k, [min, max]] of Object.entries(WEIGHTS)) weights[k] = num(W[k] ?? 0, `Weight ${k.replace(/_/g, ' ')}`, min, max);

  // which rules are on
  const R = isObj(b.rules_on) ? b.rules_on : {};
  const rules_on = {};
  for (const k of RULES) rules_on[k] = bool(R[k], true);

  // clusters to generate in this run (empty = all)
  const generate_clusters = list(b.generate_clusters ?? [], 'Clusters to generate', 20).map((x) =>
    upper(x, `Cluster to generate "${x}"`, /^[A-Z0-9]{1,4}$/, '1 to 4 letters or digits'));
  generate_clusters.filter((x) => x && !clusters[x]).forEach((x) => P.push(`Clusters to generate: there is no cluster ${x}`));

  // faculty: id, name, cluster, subjects (no phone numbers or mail ids are kept)
  const facIds = new Set();
  const faculty = list(b.faculty ?? [], 'Faculty', 600).map((f, i) => {
    const o = isObj(f) ? f : {};
    const id = upper(o.id, `Teacher ${i + 1} short id`, /^[A-Z0-9]{1,8}$/, '1 to 8 letters or digits, for example SSD');
    if (id && facIds.has(id)) P.push(`Teacher id ${id} is used twice`);
    facIds.add(id);
    const cl = upper(o.cluster, `Teacher ${id || i + 1} cluster`, /^[A-Z0-9]{1,4}$/, 'a cluster such as A');
    const subjects = list(o.subjects ?? [], `Teacher ${id} subjects`, 20).map((s) =>
      upper(s, `Teacher ${id} subject "${s}"`, /^[A-Z0-9-]{1,10}$/, 'a course short name'));
    // "NONE" = takes no class this semester; it stands alone
    const subj = subjects.filter(Boolean);
    return { id, name: txt(o.name, `Teacher ${id || i + 1} name`, 80), cluster: cl, subjects: subj.includes('NONE') ? ['NONE'] : subj };
  });
  const TT = isObj(b.teachers) ? b.teachers : {};
  const teachers = {
    assign: bool(TT.assign, true),
    lab_teachers: num(TT.lab_teachers ?? 2, 'Teachers in each lab', 1, 4),
    max_periods_week: num(TT.max_periods_week ?? 16, 'Teacher: most periods a week', 1, 60),
    max_periods_day: num(TT.max_periods_day ?? 5, 'Teacher: most periods a day', 1, 14),
    max_courses: num(TT.max_courses ?? 3, 'Teacher: most theory classes (section-subjects)', 1, 20),
    day_load_target: num(TT.day_load_target ?? 4, 'Teacher: periods a day before points', 0, 14)
  };
  // rooms (shared by every semester; generator/rooms.json): only "use" is changed on the page
  const roomIds = new Set();
  const rooms = list(b.rooms ?? [], 'Rooms', 400).map((r, i) => {
    const o = isObj(r) ? r : {};
    const id = trim(o.id);
    if (typeof id !== 'string' || !/^[A-Za-z0-9-]{1,40}$/.test(id)) P.push(`Room ${i + 1}: id missing`);
    else if (roomIds.has(id)) P.push(`Room ${id} is listed twice`);
    roomIds.add(id);
    const type = o.type === 'LAB' ? 'LAB' : 'CLASSROOM';
    return { id, number: txt(o.number, `Room ${id} number`, 40), type, building: trim(o.building) || 'OTHER',
      floor: Number.isInteger(o.floor) ? o.floor : 0, use: bool(o.use, true) };
  });
  const RS = isObj(b.room_settings) ? b.room_settings : {};
  const room_settings = { assign: bool(RS.assign, true) };

  const teacher_locks = list(b.teacher_locks ?? [], 'Teachers given by hand', 300).map((l, i) => {
    const o = isObj(l) ? l : {};
    const lock = {
      section: upper(o.section, `Teacher lock ${i + 1} section`, /^[A-Z0-9]{1,8}$/, 'a section such as 6A'),
      course: upper(o.course, `Teacher lock ${i + 1} course`, /^[A-Z0-9-]{1,10}$/, 'a course short name'),
      kind: o.kind === 'lab' ? 'lab' : 'theory',
      teacher: upper(o.teacher, `Teacher lock ${i + 1} teacher`, /^[A-Z0-9]{1,8}$/, 'a teacher id')
    };
    if (lock.section && !sectionIds.has(lock.section)) P.push(`Teacher lock ${i + 1}: there is no section ${lock.section}`);
    if (lock.course && !courseShorts.has(lock.course)) P.push(`Teacher lock ${i + 1}: no course ${lock.course}`);
    if (lock.teacher && !facIds.has(lock.teacher)) P.push(`Teacher lock ${i + 1}: no teacher ${lock.teacher} in the faculty list`);
    return lock;
  });

  const clean = {
    semester, academic_year, section_prefix: prefix, clusters, generate_clusters, days, periods, breaks, ltp_rules: ltp, courses, activities,
    fixed_common_slots: fixed, locks, blocked, limits, weights, rules_on, faculty, teachers, teacher_locks, rooms, room_settings
  };
  // the week checks need every field to be right, so they only run when nothing else is wrong
  if (!P.length) checkWeek(clean, P);
  if (P.length) throw new HttpError(400, `Some settings need fixing (${P.length})`, [...new Set(P)].slice(0, 40));
  return clean;
}

// Checks that the classes placed by hand fit, and that every section's week can hold its classes at all.
// These would otherwise only show up as "no timetable possible" from the solver.
function checkWeek(c, P) {
  const segment = {};
  let seg = 0;
  c.periods.forEach((p, i) => { if (i && p.start !== c.periods[i - 1].end) seg += 1; segment[p.n] = seg; });
  const breakAfter = (n) => (c.breaks.find((b) => b.after === n) || {}).label || 'a break';
  const working = c.days.filter((d) => d.working).map((d) => d.id);
  const fixedAt = new Map();
  c.fixed_common_slots.forEach((f) => f.slots.forEach(([d, n]) => fixedAt.set(`${d} P${n}`, f.short)));
  const sections = Object.values(c.clusters).flat().map((x) => c.section_prefix + x).sort();
  const blockedOf = (s) => {
    const set = new Set();
    c.blocked.forEach((b) => { if (b.sections === 'ALL' || b.sections.includes(s)) b.periods.forEach((n) => set.add(`${b.day} P${n}`)); });
    return set;
  };
  const typeName = (t) => (t === 'A' ? 'period' : c.ltp_rules[t].name.toLowerCase());
  // how many weekly classes, and how long, each (subject, type) has
  const items = {};
  for (const course of c.courses.filter((x) => x.schedule)) {
    for (const t of ['L', 'T', 'P']) {
      const r = c.ltp_rules[t];
      const count = Math.floor(course[t] * r.periods_per_credit / r.periods_per_class);
      if (count) items[`${course.short} ${t}`] = { count, length: r.periods_per_class, name: `${course.short} ${typeName(t)}` };
    }
  }
  for (const a of c.activities) if (a.classes) items[`${a.short} A`] = { count: a.classes, length: a.length, name: a.short };
  const maxDay = c.rules_on.same_class_per_day ? c.limits.max_same_class_per_day : 99;

  // fixed periods (PE) are classes of their subject too: no more of them on one day than the rule allows
  for (const f of c.fixed_common_slots) {
    for (const d of working) {
      const n = f.slots.filter(([day]) => day === d).length;
      if (n > maxDay) {
        P.push(`Fixed periods ${f.short}: ${n} on ${d}, but "Same class per day" allows ${maxDay}. Move them to other days (or change the rule)`);
      }
    }
  }

  // a subject cannot have more classes than days allow
  for (const it of Object.values(items)) {
    if (it.count > working.length * maxDay) {
      P.push(`${it.name}: ${it.count} classes a week do not fit in ${working.length} working days with at most ${maxDay} a day (Rules)`);
    }
  }

  // classes placed by hand
  const taken = new Map();      // "6A MON P5" -> what is there
  const lockCount = new Map();  // "6A|ML P" -> n, "6A|ML P|MON" -> n
  for (const l of c.locks) {
    const key = `${l.course} ${l.type}`;
    const it = items[key];
    const what = `Locked class ${l.section} ${l.course} ${typeName(l.type)} (${l.day} P${l.period})`;
    if (!it) { P.push(`${what}: ${l.course} has no ${typeName(l.type)} on the timetable`); continue; }
    const cells = [];
    for (let k = 0; k < it.length; k += 1) cells.push(l.period + k);
    if (cells.some((n) => segment[n] === undefined)) {
      P.push(`${what}: a ${it.length}-period class starting at P${l.period} runs past the last period`);
      continue;
    }
    const cross = cells.findIndex((n, k) => k && segment[n] !== segment[cells[k - 1]]);
    if (cross > 0) {
      P.push(`${what}: a ${it.length}-period class starting at P${l.period} would run across ${breakAfter(cells[cross - 1])}`);
      continue;
    }
    const blocked = blockedOf(l.section);
    for (const n of cells) {
      const cell = `${l.day} P${n}`;
      if (fixedAt.has(cell)) P.push(`${what}: ${cell} is a fixed ${fixedAt.get(cell)} period`);
      else if (blocked.has(cell)) P.push(`${what}: ${cell} is kept free for ${l.section} (Periods kept free)`);
      else if (taken.has(`${l.section} ${cell}`)) P.push(`${what}: ${cell} already has the locked ${taken.get(`${l.section} ${cell}`)}`);
      else taken.set(`${l.section} ${cell}`, `${l.course} ${typeName(l.type)}`);
    }
    const nAll = (lockCount.get(`${l.section}|${key}`) || 0) + 1;
    const nDay = (lockCount.get(`${l.section}|${key}|${l.day}`) || 0) + 1;
    lockCount.set(`${l.section}|${key}`, nAll);
    lockCount.set(`${l.section}|${key}|${l.day}`, nDay);
    if (nAll === it.count + 1) P.push(`${l.section} ${it.name}: ${it.count} a week, but more are locked`);
    if (nDay === maxDay + 1) P.push(`${l.section} ${it.name}: more than ${maxDay} locked on ${l.day} (Rules: same class per day)`);
  }

  // every section's week must have room for all its classes
  const needed = Object.values(items).reduce((sum, it) => sum + it.count * it.length, 0)
    + [...fixedAt.keys()].filter((cell) => working.includes(cell.split(' ')[0])).length;
  const perWeek = working.length * c.periods.length;
  const perDayLimit = c.rules_on.section_max_periods_day ? working.length * c.limits.max_periods_per_day : perWeek;
  if (needed > perWeek) P.push(`Each section needs ${needed} periods a week, but the week has only ${perWeek} (${working.length} days × ${c.periods.length} periods)`);
  else if (needed > perDayLimit) {
    P.push(`Each section needs ${needed} periods a week, but at most ${c.limits.max_periods_per_day} a day × ${working.length} days = ${perDayLimit} are allowed (Rules: most periods a day)`);
  } else {
    for (const s of sections) {
      const free = perWeek - [...blockedOf(s)].filter((cell) => working.includes(cell.split(' ')[0]) && !fixedAt.has(cell)).length;
      if (needed > free) P.push(`Section ${s} needs ${needed} periods a week, but only ${free} are left after its periods kept free`);
    }
  }
}

// JSON with small lists and objects kept on one line, so config.json stays easy to read and edit by hand.
function inline(v) {
  if (Array.isArray(v)) return `[${v.map(inline).join(', ')}]`;
  if (v !== null && typeof v === 'object') return `{${Object.entries(v).map(([k, x]) => `${JSON.stringify(k)}: ${inline(x)}`).join(', ')}}`;
  return JSON.stringify(v);
}
export function prettyJson(v, indent = '') {
  const one = inline(v);
  if (v === null || typeof v !== 'object' || indent.length + one.length <= 120) return one;
  const next = `${indent}  `;
  const parts = Array.isArray(v)
    ? v.map((x) => next + prettyJson(x, next))
    : Object.entries(v).map(([k, x]) => `${next}${JSON.stringify(k)}: ${prettyJson(x, next)}`);
  return `${Array.isArray(v) ? '[' : '{'}\n${parts.join(',\n')}\n${indent}${Array.isArray(v) ? ']' : '}'}`;
}

async function writeFileSafe(file, text) {
  const tmp = file + '.tmp';
  await fs.writeFile(tmp, text, 'utf8');
  await fs.rename(tmp, file);
}
// Writes obj to file, keeping the explanation lines ("_..." keys) of the file in their places.
async function writeKeepingNotes(file, obj) {
  let current = {};
  try { current = await readJson(file); } catch { /* new file */ }
  const out = {};
  for (const k of Object.keys(current)) {
    if (k.startsWith('_')) out[k] = current[k];
    else if (k in obj) out[k] = obj[k];
  }
  for (const k of Object.keys(obj)) if (!(k in out)) out[k] = obj[k];
  await writeFileSafe(file, prettyJson(out) + '\n');
  return out;
}
// The settings of a semester with the shared faculty list and rooms put in, as the page edits them.
async function readConfig(sem) {
  const p = paths(sem);
  const cfg = await readJson(p.config).catch(() => { throw new HttpError(404, `The settings file ${p.config} is missing.`); });
  const faculty = await readJson(p.faculty).catch(() => ({}));
  const rooms = await readJson(p.rooms).catch(() => ({}));
  return { ...cfg, faculty: faculty.faculty || cfg.faculty || [], rooms: rooms.rooms || cfg.rooms || [] };
}
// Saves clean settings: faculty and rooms to their shared files, the rest to the semester's config.json.
async function saveConfig(sem, clean) {
  const p = paths(sem);
  const { faculty, rooms, ...own } = clean;
  await writeKeepingNotes(p.faculty, { faculty });
  await writeKeepingNotes(p.rooms, { rooms });
  const saved = await writeKeepingNotes(p.config, own);
  return { ...saved, faculty, rooms };
}

/* ------------------------------------------------------------------ the database: rooms, other semesters, publishing */
const hhmm = (t) => String(t).slice(0, 5);

// Classrooms and labs in the database, keeping the "use" ticks of the rooms already listed.
async function roomsFromDb(old) {
  const keep = new Map((old || []).map((r) => [r.id, r.use]));
  const rows = await read(`MATCH (b:Building)-[:HAS_FLOOR]->(f:Floor)-[:HAS_ROOM]->(r:Room)
    RETURN r.id AS id, r.number AS number, r.type AS type, b.id AS building, f.number AS floor ORDER BY r.type, b.id, r.number`);
  return rows.map((r) => ({
    id: r.id, number: r.number, type: r.type === 'LAB' ? 'LAB' : 'CLASSROOM', building: r.building, floor: Number(r.floor) || 0,
    // new rooms: rooms of other departments' blocks are not used unless ticked
    use: keep.has(r.id) ? keep.get(r.id) : !(r.building === 'OTHER' && r.type !== 'LAB')
  }));
}

// Teachers and rooms that OTHER semesters of the same academic year and term use, from the database:
// {from: ['Semester 4'], teachers: {initials: [[day, start, end, what]]}, rooms: {room id: [...]}}
async function busyFromDb(cfg) {
  if (noDb()) return { from: [], teachers: {}, rooms: {}, skipped: true };
  const rows = await read(`MATCH (:AcademicYear {year: $year})-[:HAS_SEMESTER]->(sem:Semester {term: $term})
    WHERE sem.number <> $number
    MATCH (sem)-[:HAS_SECTION]->(s:Section)<-[:FOR_SECTION]-(cl:Class)-[:AT_TIME]->(t:TimeSlot)<-[:HAS_SLOT]-(d:Day)
    OPTIONAL MATCH (cl)-[:TAUGHT_BY]->(f:Faculty)
    OPTIONAL MATCH (cl)-[:IN_ROOM]->(r:Room)
    RETURN sem.number AS sem, s.name AS section, cl.name AS what, d.id AS day, toString(t.start) AS start, toString(t.end) AS end,
           collect(DISTINCT f.id) AS faculty, collect(DISTINCT r.id) AS rooms`,
  { year: cfg.academic_year, term: termOf(cfg.semester), number: Number(cfg.semester) });
  const out = { from: [], teachers: {}, rooms: {} };
  const from = new Set();
  for (const r of rows) {
    from.add(`Semester ${r.sem}`);
    const entry = [r.day, hhmm(r.start), hhmm(r.end), `semester ${r.sem} ${r.section} ${r.what}`];
    for (const f of r.faculty) if (f && f.startsWith('CSE-')) (out.teachers[f.slice(4)] ||= []).push(entry);
    for (const id of r.rooms) if (id) (out.rooms[id] ||= []).push(entry);
  }
  out.from = [...from].sort();
  return out;
}

// Classes of the result that now clash with another semester's teachers or rooms (that semester may have been
// published after this timetable was made).
function clashesWith(result, busy) {
  const out = [];
  const overlap = (c, e) => e[0] === c.day && e[1] < c.end && c.start < e[2];
  const roomName = new Map((result.meta.rooms || []).map((r) => [r.id, r.number]));
  for (const c of result.classes) {
    for (const t of c.teachers || []) {
      const e = (busy.teachers[t] || []).find((x) => overlap(c, x));
      if (e) out.push(`${t}: ${c.section} ${c.label} ${c.day} ${c.start} and ${e[3]}`);
    }
    for (const id of c.rooms || []) {
      const e = (busy.rooms[id] || []).find((x) => overlap(c, x));
      if (e) out.push(`Room ${roomName.get(id) || id}: ${c.section} ${c.label} ${c.day} ${c.start} and ${e[3]}`);
    }
  }
  return out;
}

function dbProblem(err, doing) {
  return new HttpError(503, `The database could not be reached to ${doing}: ${err.message}. Check that it is running (Status shows it), then try again.`);
}

/* ------------------------------------------------------------------ running Python */
let running = null;   // {mode, started} while a run is going on (one at a time)

function runPython(args, timeoutMs) {
  return new Promise((resolve, reject) => {
    let log = '';
    const add = (chunk) => { if (log.length < 200_000) log += chunk; };
    const child = spawn(python(), args, {
      cwd: PROJECT_DIR,
      env: { ...process.env, PYTHONIOENCODING: 'utf-8', PYTHONUNBUFFERED: '1' },
      windowsHide: true
    });
    const timer = setTimeout(() => { add('\nStopped: the run took too long.\n'); child.kill(); }, timeoutMs);
    child.stdout.setEncoding('utf8').on('data', add);
    child.stderr.setEncoding('utf8').on('data', add);
    child.on('error', (err) => {
      clearTimeout(timer);
      reject(err.code === 'ENOENT'
        ? new HttpError(503, `Python was not found ("${python()}"). Install Python 3 and the generator's packages ` +
          '(pip install -r generator/requirements.txt), or set PYTHON in backend/.env to the python.exe to use.')
        : err);
    });
    child.on('close', (code) => { clearTimeout(timer); resolve({ code, log: log.trim() }); });
  });
}

// One run at a time; the lock is always released, also when Python fails.
async function exclusive(mode, work) {
  if (running) throw new HttpError(409, `A timetable is already being generated (started ${Math.round((Date.now() - running.started) / 1000)} s ago). Wait for it to finish.`);
  running = { mode, started: Date.now() };
  try { return await work(); } finally { running = null; }
}

/* ------------------------------------------------------------------ endpoints */
router.get('/semesters', send(async () => {
  const out = [];
  for (const key of await semesters()) {
    const p = paths(key);
    const { year, number } = parseKey(key);
    const cfg = await readJson(p.config).catch(() => ({}));
    out.push({
      key,
      number,
      academic_year: year,
      term: termOf(number),
      sections: Object.values(cfg.clusters || {}).flat().length,
      hasResult: await exists(path.join(p.out, 'timetable.json')),
      published: await readJson(p.published).catch(() => null)
    });
  }
  return out;
}));

router.post('/semesters', localOnly, json, send(async (b) => {
  const number = String(b.number ?? '').trim();
  const year = String(b.year ?? '').trim();
  if (!/^\d{1,2}$/.test(number) || Number(number) < 1 || Number(number) > 12) throw new HttpError(400, 'Semester: a number from 1 to 12.');
  if (!/^\d{4}-\d{2}$/.test(year) || (Number(year.slice(2, 4)) + 1) % 100 !== Number(year.slice(5))) throw new HttpError(400, 'Academic year: like 2026-27.');
  const key = `${year}/${Number(number)}`;
  const all = await semesters();
  if (all.includes(key)) throw new HttpError(400, `Semester ${number} of ${year} already exists.`);
  const from = String(b.from ?? '');
  if (!all.includes(from)) throw new HttpError(400, 'Choose a semester to copy the settings from.');
  const cfg = await readJson(paths(from).config);
  // same days, periods, rules and clusters; nothing placed by hand, because those belong to the other semester
  Object.assign(cfg, { semester: String(Number(number)), academic_year: year, section_prefix: String(Number(number)), locks: [], teacher_locks: [], blocked: [] });
  await fs.mkdir(paths(key).dir, { recursive: true });
  await writeFileSafe(paths(key).config, prettyJson(cfg) + '\n');
  return { created: key };
}));

router.get('/status', send(async (b, req) => {
  const sem = await semOf(req);
  const p = paths(sem);
  const resultFile = path.join(p.out, 'timetable.json');
  return {
    sem,
    year: parseKey(sem).year,
    number: parseKey(sem).number,
    allowed: isLocal(req),
    running: running ? { mode: running.mode, seconds: Math.round((Date.now() - running.started) / 1000) } : null,
    hasResult: await exists(resultFile),
    resultTime: (await mtime(resultFile)) || null,
    configTime: (await mtime(p.config)) || null,
    hasPdf: await exists(p.pdf),
    published: await readJson(p.published).catch(() => null),
    database: !noDb()
  };
}));

// a semester's settings stay that semester's: another year or number is another semester (choose or add it)
function mustMatch(sem, clean) {
  const { year, number } = parseKey(sem);
  if (clean.semester !== number || clean.academic_year !== year) {
    throw new HttpError(400, `These are the settings of semester ${number} of ${year}. To work on another year or semester, choose it at the top (it is created if it does not exist).`);
  }
}

router.get('/config', send(async (b, req) => readConfig(await semOf(req))));

router.post('/config', localOnly, json, send(async (b, req) => {
  const sem = await semOf(req);
  if (running) throw new HttpError(409, 'Wait until the timetable being generated is finished, then save.');
  const clean = cleanConfig(b);
  mustMatch(sem, clean);
  return { saved: true, config: await saveConfig(sem, clean) };
}));

router.post('/rooms/reload', localOnly, json, send(async () => {
  if (noDb()) throw new HttpError(400, 'The database is switched off for the generator (GENERATOR_NO_DB).');
  const file = path.join(root(), 'rooms.json');
  const old = (await readJson(file).catch(() => ({}))).rooms || [];
  let rooms;
  try { rooms = await roomsFromDb(old); } catch (err) { throw dbProblem(err, 'read the rooms'); }
  await writeKeepingNotes(file, { rooms });
  return { rooms };
}));

router.post('/run', localOnly, json, send(async (b, req) => {
  const sem = await semOf(req);
  const mode = b.mode === 'repair' ? 'repair' : 'fresh';
  const p = paths(sem);
  const resultFile = path.join(p.out, 'timetable.json');
  return exclusive(mode, async () => {
    let config;
    if (b.config !== undefined) {
      const clean = cleanConfig(b.config);
      mustMatch(sem, clean);
      config = await saveConfig(sem, clean);
    } else config = cleanConfig(await readConfig(sem));
    if (mode === 'repair' && !(await exists(resultFile))) {
      throw new HttpError(400, 'Repair keeps the last timetable, but there is none yet. Generate a new timetable first.');
    }
    // what other semesters of the same year and term already use (published to the database)
    let busy;
    try { busy = await busyFromDb(config); } catch (err) { throw dbProblem(err, 'check the teachers and rooms of other semesters'); }
    await writeFileSafe(p.busy, JSON.stringify(busy) + '\n');
    const before = await mtime(resultFile);
    const args = [path.join(GEN_DIR, 'generate.py'), '--config', p.config, '--out', p.out,
      '--faculty', p.faculty, '--rooms', p.rooms, '--busy', p.busy];
    if (mode === 'repair') args.push('--repair');
    const started = Date.now();
    // three steps (teachers, week, rooms), each with part of the time limit
    const { code, log } = await runPython(args, (config.limits.time_limit_seconds * 2 + 120) * 1000);
    const written = (await mtime(resultFile)) > before;
    return { ok: code === 0 && written, mode, exitCode: code, written, seconds: Math.round((Date.now() - started) / 100) / 10, log, busyFrom: busy.from };
  });
}));

router.get('/result', send(async (b, req) => {
  const file = path.join(paths(await semOf(req)).out, 'timetable.json');
  if (!(await exists(file))) throw new HttpError(404, 'No timetable has been generated yet.');
  return readJson(file);
}));

router.post('/publish', localOnly, json, send(async (b, req) => {
  const sem = await semOf(req);
  const p = paths(sem);
  const remove = b.remove === true;
  if (noDb()) throw new HttpError(400, 'The database is switched off for the generator (GENERATOR_NO_DB).');
  return exclusive(remove ? 'unpublish' : 'publish', async () => {
    const cfg = await readJson(p.config);
    let result = null;
    if (!remove) {
      const file = path.join(p.out, 'timetable.json');
      if (!(await exists(file))) throw new HttpError(400, 'Generate the timetable first.');
      if ((await mtime(p.config)) > (await mtime(file)) + 1000) {
        throw new HttpError(400, 'The settings were changed after this timetable was made. Generate (or repair) it again, then publish.');
      }
      result = await readJson(file);
      const broken = (result.meta.checks || []).filter((c) => !c.ok).map((c) => c.rule);
      if (broken.length) throw new HttpError(400, 'This timetable breaks some rules, so it is not published.', broken);
      if (result.meta.academic_year !== cfg.academic_year) throw new HttpError(400, 'The academic year was changed after this timetable was made. Generate it again.');
      // another semester may have been published since this one was made
      let busy;
      try { busy = await busyFromDb(cfg); } catch (err) { throw dbProblem(err, 'check the other semesters'); }
      const clash = clashesWith(result, busy);
      if (clash.length) {
        throw new HttpError(409, `This timetable now clashes with ${busy.from.join(', ')} (published after it was made). ` +
          'Press "Repair last timetable" to move the clashing classes, then publish.', clash.slice(0, 20));
      }
    }
    const args = [path.join(GEN_DIR, 'publish.py'), '--config', p.config, '--out', p.out, '--faculty', p.faculty,
      '--rooms', p.rooms, '--cypher', p.cypher];
    if (remove) args.push('--remove');
    const { code, log } = await runPython(args, 120_000);
    if (code !== 0) throw new HttpError(400, log.split('\n').filter(Boolean).pop() || 'The timetable could not be prepared for the database.');
    const info = JSON.parse(log.split('\n').filter(Boolean).pop());
    const list = statements(await fs.readFile(p.cypher, 'utf8'));
    try {
      // one transaction: either the whole semester is stored, or nothing changes
      await change(async (run) => { for (const st of list) await run(st); });
    } catch (err) {
      throw dbProblem(err, remove ? 'take the timetable out' : 'store the timetable');
    }
    if (remove) {
      await fs.rm(p.published, { force: true });
      return { removed: true, semester_id: info.semester_id };
    }
    const published = {
      time: Date.now(), semester_id: info.semester_id, academic_year: cfg.academic_year, term: termOf(sem),
      sections: info.sections, classes: info.classes, grid: info.grid, generated: result.meta.generated
    };
    await writeFileSafe(p.published, JSON.stringify(published, null, 1) + '\n');
    return { published };
  });
}));

router.post('/report', localOnly, json, send(async (b, req) => {
  const p = paths(await semOf(req));
  if (!(await exists(path.join(p.out, 'timetable.json')))) throw new HttpError(400, 'Generate a timetable first.');
  return exclusive('report', async () => {
    const args = [path.join(GEN_DIR, 'make_report.py'), '--config', p.config, '--out', p.out, '--pdf', p.pdf];
    const { code, log } = await runPython(args, 180_000);
    return { ok: code === 0, exitCode: code, log };
  });
}));

const DOWNLOADS = {
  xlsx: (p) => [path.join(p.out, 'timetables.xlsx'), 'timetables.xlsx'],
  csv: (p) => [path.join(p.out, 'timetable.csv'), 'timetable.csv'],
  json: (p) => [path.join(p.out, 'timetable.json'), 'timetable.json'],
  html: (p) => [path.join(p.out, 'timetables.html'), 'timetables.html'],
  pdf: (p) => [p.pdf, path.basename(p.pdf)]
};
router.get('/download/:file', send(async (b, req, res) => {
  const pick = Object.prototype.hasOwnProperty.call(DOWNLOADS, req.params.file) ? DOWNLOADS[req.params.file] : null;
  if (!pick) throw new HttpError(404, 'Unknown file. Use xlsx, csv, json, html or pdf.');
  const [file, name] = pick(paths(await semOf(req)));
  if (!(await exists(file))) throw new HttpError(404, `${name} has not been made yet.`);
  res.set('Cache-Control', 'no-store');
  await new Promise((resolve, reject) => res.download(file, name, (err) => (err ? reject(err) : resolve())));
  return undefined;
}));

export default router;
