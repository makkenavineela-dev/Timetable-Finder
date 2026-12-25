// Tests of the Generate timetable endpoints (src/generator.js). They use a temporary generator folder
// (GENERATOR_DIR) with a copy of the settings, so the real generator/semesters are never touched,
// and no database (GENERATOR_NO_DB): no other semesters and no publishing.
// The run tests start Python with OR-Tools (pip install -r generator/requirements.txt).
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import http from 'node:http';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const tmp = await fs.mkdtemp(path.join(os.tmpdir(), 'tt-generator-'));
process.env.GENERATOR_DIR = tmp;
process.env.GENERATOR_PDF = path.join(tmp, 'report.pdf');
process.env.GENERATOR_NO_DB = '1';
const CONFIG = path.join(tmp, 'semesters', '2026-27', '6', 'config.json');

// a small version of the real settings: 2 clusters with 2 sections each, short time limit
const gen = path.resolve(here, '../../generator');
const real = JSON.parse(await fs.readFile(path.join(gen, 'semesters', '2026-27', '6', 'config.json'), 'utf8'));
const faculty = JSON.parse(await fs.readFile(path.join(gen, 'faculty.json'), 'utf8'));
const rooms = JSON.parse(await fs.readFile(path.join(gen, 'rooms.json'), 'utf8'));
const smallFile = { ...real, clusters: { A: ['E', 'F'], E: ['A', 'J'] }, generate_clusters: [], locks: [], blocked: [], teacher_locks: [], limits: { ...real.limits, time_limit_seconds: 20 } };
const small = { ...smallFile, faculty: faculty.faculty, rooms: rooms.rooms };
await fs.mkdir(path.dirname(CONFIG), { recursive: true });
await fs.writeFile(CONFIG, JSON.stringify(smallFile, null, 2));
await fs.writeFile(path.join(tmp, 'faculty.json'), JSON.stringify(faculty));
await fs.writeFile(path.join(tmp, 'rooms.json'), JSON.stringify(rooms));

const { createApp } = await import('../src/app.js');
const { cleanConfig } = await import('../src/generator.js');

let server, port;
before(async () => {
  await new Promise((resolve) => { server = createApp().listen(0, '127.0.0.1', () => { port = server.address().port; resolve(); }); });
});
after(async () => {
  server.close();
  await fs.rm(tmp, { recursive: true, force: true });
});

function call(method, urlPath, body, headers = {}) {
  return new Promise((resolve, reject) => {
    const data = body === undefined ? null : JSON.stringify(body);
    const req = http.request({
      host: '127.0.0.1', port, method, path: urlPath,
      headers: { ...(data ? { 'content-type': 'application/json', 'content-length': Buffer.byteLength(data) } : {}), ...headers }
    }, (res) => {
      let text = '';
      res.setEncoding('utf8');
      res.on('data', (c) => { text += c; });
      res.on('end', () => { let json = null; try { json = JSON.parse(text); } catch { /* not JSON */ } resolve({ status: res.statusCode, body: json, text, headers: res.headers }); });
    });
    req.on('error', reject);
    if (data) req.write(data);
    req.end();
  });
}
const clone = (x) => JSON.parse(JSON.stringify(x));

test('status says this computer may generate and there is no result yet', async () => {
  const r = await call('GET', '/api/generator/status');
  assert.equal(r.status, 200);
  assert.equal(r.body.allowed, true);
  assert.equal(r.body.running, null);
  assert.equal(r.body.hasResult, false);
});

test('the settings are served', async () => {
  const r = await call('GET', '/api/generator/config');
  assert.equal(r.status, 200);
  assert.deepEqual(r.body.clusters, small.clusters);
});

test('wrong settings are refused with every problem listed', () => {
  const bad = clone(small);
  bad.clusters = { A: ['E', 'F'], B: ['F'] };                 // F in two clusters
  bad.courses[0].L = 99;                                        // too many credits
  bad.fixed_common_slots[0].slots.push(['SUN', 4]);           // not a working day
  bad.locks = [{ section: '6Z', course: 'ML', type: 'P', day: 'MON', period: 7 }];   // no such section
  assert.throws(() => cleanConfig(bad), (err) => {
    assert.equal(err.status, 400);
    const all = err.details.join('\n');
    assert.match(all, /Section 6F is in cluster A and cluster B/);
    assert.match(all, /L: a whole number from 0 to 10/);
    assert.match(all, /SUN is not a working day/);
    assert.match(all, /there is no section 6Z/);
    return true;
  });
});

test('a lock on a type the course does not have is refused', () => {
  const bad = clone(small);
  bad.locks = [{ section: '6A', course: 'RMI', type: 'P', day: 'MON', period: 7 }];
  assert.throws(() => cleanConfig(bad), (err) => /has no practical/.test(err.details.join('\n')));
});

test('fixed periods break "same class per day" only when the rule is on', () => {
  const bad = clone(small);
  bad.fixed_common_slots[0].slots = [['TUE', 4], ['WED', 4], ['WED', 5], ['WED', 6], ['THU', 4], ['FRI', 6]];
  assert.throws(() => cleanConfig(bad), (err) => /Fixed periods PE: 3 on WED/.test(err.details.join('\n')));
  bad.rules_on = { ...bad.rules_on, same_class_per_day: false };
  assert.doesNotThrow(() => cleanConfig(bad));
});

test('locks that cannot fit are explained before the solver runs', () => {
  const bad = clone(small);
  bad.fixed_common_slots[0].slots = [['WED', 4], ['THU', 6], ['FRI', 6]];
  bad.blocked = [{ sections: ['6A'], day: 'TUE', periods: [6] }];
  bad.locks = [
    { section: '6A', course: 'ML', type: 'P', day: 'MON', period: 6 },    // 2-period lab across lunch
    { section: '6A', course: 'BDA', type: 'L', day: 'WED', period: 4 },   // on a PE period
    { section: '6A', course: 'BDA', type: 'L', day: 'TUE', period: 6 },   // on a period kept free
    { section: '6E', course: 'CC', type: 'T', day: 'MON', period: 4 },    // 11:15-13:05
    { section: '6E', course: 'RMI', type: 'L', day: 'MON', period: 5 },   // overlaps the tutorial
    { section: '6F', course: 'RMI', type: 'L', day: 'MON', period: 4 },
    { section: '6F', course: 'RMI', type: 'L', day: 'MON', period: 7 }    // second RMI lecture on Monday
  ];
  assert.throws(() => cleanConfig(bad), (err) => {
    const all = err.details.join('\n');
    assert.match(all, /would run across LUNCH/);
    assert.match(all, /WED P4 is a fixed PE period/);
    assert.match(all, /TUE P6 is kept free for 6A/);
    assert.match(all, /MON P5 already has the locked CC tutorial/);
    assert.match(all, /6F RMI lecture: more than 1 locked on MON/);
    return true;
  });
});

test('a week too small for the classes is explained', () => {
  const bad = clone(small);
  bad.limits = { ...bad.limits, max_periods_per_day: 3 };
  assert.throws(() => cleanConfig(bad), (err) => /at most 3 a day × 6 days = 18 are allowed/.test(err.details.join('\n')));
  const blocked = clone(small);
  blocked.blocked = ['MON', 'TUE', 'WED', 'THU', 'FRI'].map((day) => ({ sections: ['6J'], day, periods: [1, 2, 3, 4, 5, 6, 7, 8, 9] }));
  assert.throws(() => cleanConfig(blocked), (err) => /Section 6J needs \d+ periods a week, but only \d+ are left after its periods kept free/.test(err.details.join('\n')));
});

test('saving from another website is refused', async () => {
  const r = await call('POST', '/api/generator/config', small, { origin: 'http://evil.example' });
  assert.equal(r.status, 403);
});

test('saving keeps the explanation lines of the file', async () => {
  const changed = clone(small);
  changed.limits.max_periods_per_day = 7;
  const r = await call('POST', '/api/generator/config', changed);
  assert.equal(r.status, 200, JSON.stringify(r.body));
  const file = JSON.parse(await fs.readFile(CONFIG, 'utf8'));
  assert.equal(file.limits.max_periods_per_day, 7);
  assert.equal(file._readme, real._readme);
  assert.deepEqual(Object.keys(file).slice(0, 3), Object.keys(real).slice(0, 3));
  // small lists stay on one line, so the file stays readable
  const text = await fs.readFile(CONFIG, 'utf8');
  assert.equal(file.faculty, undefined, 'the faculty list is kept in faculty.json, shared by every semester');
  assert.equal(JSON.parse(await fs.readFile(path.join(tmp, 'faculty.json'), 'utf8')).faculty.length, faculty.faculty.length);
  assert.match(text, /"clusters": \{"A": \["E", "F"\], "E": \["A", "J"\]\}/);
  assert.ok(text.split('\n').length < 400, `config.json has ${text.split('\n').length} lines`);
});

test('repair before any timetable exists explains what to do', async () => {
  const r = await call('POST', '/api/generator/run', { mode: 'repair' });
  assert.equal(r.status, 400);
  assert.match(r.body.error, /Generate a new timetable first/);
});

test('generate builds a timetable that keeps every rule', { timeout: 120_000 }, async () => {
  const r = await call('POST', '/api/generator/run', { mode: 'fresh', config: small });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.equal(r.body.ok, true, r.body.log);
  const res = await call('GET', '/api/generator/result');
  assert.equal(res.status, 200);
  assert.equal(res.body.meta.sections.length, 4);
  assert.ok(res.body.meta.checks.every((c) => c.ok), JSON.stringify(res.body.meta.checks.filter((c) => !c.ok)));
  // every lecture, tutorial and lab got a room of the right kind
  const kind = Object.fromEntries(rooms.rooms.map((x) => [x.id, x.type]));
  for (const c of res.body.classes.filter((x) => ['L', 'T', 'P'].includes(x.type))) {
    assert.equal(kind[c.rooms[0]], c.type === 'P' ? 'LAB' : 'CLASSROOM', `${c.section} ${c.label}`);
  }
  assert.ok(['OPTIMAL', 'FEASIBLE'].includes(res.body.meta.solver.status));
  const xlsx = await call('GET', '/api/generator/download/xlsx');
  assert.equal(xlsx.status, 200);
  assert.match(xlsx.headers['content-disposition'], /timetables\.xlsx/);
});

test('repair keeps a locked class where it was put', { timeout: 120_000 }, async () => {
  const cfg = clone(small);
  cfg.locks = [{ section: '6A', course: 'ML', type: 'P', day: 'SAT', period: 4 }];
  const r = await call('POST', '/api/generator/run', { mode: 'repair', config: cfg });
  assert.equal(r.body.ok, true, r.body.log);
  const res = await call('GET', '/api/generator/result');
  const lab = res.body.classes.find((c) => c.section === '6A' && c.short === 'ML' && c.type === 'P');
  assert.deepEqual([lab.day, lab.periods[0], lab.locked], ['SAT', 4, true]);
});

test('an unknown download is refused', async () => {
  const r = await call('GET', '/api/generator/download/config');
  assert.equal(r.status, 404);
});

test('a break is placed by its times, and a break between no periods is refused', () => {
  const moved = clone(small);
  moved.breaks = moved.breaks.map((b) => ({ ...b, after: b.label === 'TEA' ? 5 : b.after }));
  assert.equal(cleanConfig(moved).breaks.find((b) => b.label === 'TEA').after, 3);
  const bad = clone(small);
  bad.breaks = [...bad.breaks, { after: 1, label: 'X', start: '08:10', end: '08:20' }];
  assert.throws(() => cleanConfig(bad), (err) => /Break X \(08:10.08:20\) is not between two periods/.test(err.details.join('\n')));
});

test('semesters: listed, a new one copies the settings, and each keeps its own', async () => {
  const list = await call('GET', '/api/generator/semesters');
  assert.deepEqual(list.body.map((x) => x.number), ['6']);
  assert.deepEqual(list.body.map((x) => x.key), ['2026-27/6']);
  const made = await call('POST', '/api/generator/semesters', { year: '2026-27', number: '4', from: '2026-27/6' });
  assert.equal(made.status, 200, JSON.stringify(made.body));
  const four = await call('GET', '/api/generator/config?sem=4');
  assert.equal(four.body.semester, '4');
  assert.equal(four.body.section_prefix, '4');
  assert.equal(four.body.faculty.length, faculty.faculty.length, 'the faculty list is shared');
  const wrong = await call('POST', '/api/generator/config?sem=4', { ...small, semester: '6' });
  assert.equal(wrong.status, 400);
  const term = (await call('GET', '/api/generator/semesters')).body.find((x) => x.number === '4').term;
  assert.equal(term, 'EVEN');
  assert.equal((await call('GET', '/api/generator/status?sem=9')).status, 404);
  // another academic year is another semester, with its own settings
  const next = await call('POST', '/api/generator/semesters', { year: '2027-28', number: '6', from: '2026-27/6' });
  assert.equal(next.status, 200, JSON.stringify(next.body));
  assert.equal((await call('GET', '/api/generator/config?sem=2027-28/6')).body.academic_year, '2027-28');
  assert.equal((await call('GET', '/api/generator/status?sem=6')).status, 404, 'semester 6 is now in two years: the year must be given');
  const moved = await call('POST', '/api/generator/config?sem=2026-27/6', { ...small, academic_year: '2027-28' });
  assert.equal(moved.status, 400);
  assert.equal((await call('POST', '/api/generator/semesters', { year: '2026-28', number: '2', from: '2026-27/6' })).status, 400);
});

test('publishing needs the database', async () => {
  const r = await call('POST', '/api/generator/publish?sem=2026-27/6', {});
  assert.equal(r.status, 400);
  assert.match(r.body.error, /database is switched off/);
});
