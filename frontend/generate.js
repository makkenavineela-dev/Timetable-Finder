// The "Generate timetable" tab: enter sections, courses, labs, fixed PE periods, locked classes and rules,
// then run the CP-SAT generator (generator/generate.py) on the server and look at the result.
// Every semester has its own settings (generator/semesters/<n>/config.json); the faculty list and rooms are shared.
// A finished timetable is published to the database, and then other semesters of the same academic year keep its
// teachers and rooms free. This file loads before app.js and registers the tab;
// it uses app.js's helpers (window.TT_UI) when the tab is drawn.
(function () {
  'use strict';

  var UI, api, h;          // set when the tab is drawn
  var F = null;            // the settings as the forms edit them (see fromConfig / toConfig)
  var savedText = '';      // the saved settings, to tell whether something was changed
  var sem = '';            // the semester being edited ('6', '4', ...)
  var sems = [];           // GET /api/generator/semesters
  var status = null;       // GET /api/generator/status
  var result = null;       // the last timetable (GET /api/generator/result)
  var busy = null;         // 'fresh' | 'repair' | 'save' | 'report' while waiting for the server
  var busyStart = 0, timer = 0;
  var message = null;      // {ok, text, details, part}: shown at the top until another part of the form is opened
  var lastLog = '';
  var pick = { cluster: '', section: '' };   // what the result screen shows

  var PARTS = [
    ['sections', 'Sections and clusters'], ['courses', 'Subjects and labs'], ['fixed', 'Fixed PE periods'],
    ['faculty', 'Faculty'], ['rooms', 'Rooms'], ['locks', 'Locked classes'], ['schedule', 'Days and periods'], ['rules', 'Rules'], ['result', 'Result']
  ];
  var DAY_NAMES = { MON: 'Monday', TUE: 'Tuesday', WED: 'Wednesday', THU: 'Thursday', FRI: 'Friday', SAT: 'Saturday', SUN: 'Sunday' };
  var TYPE_NAMES = { L: 'Lecture', T: 'Tutorial', P: 'Lab', A: 'Activity', E: 'Fixed (PE)' };
  var TYPE_CLASS = { L: 'lec', T: 'c2', P: 'lab', E: 'pe', A: 'act' };

  /* ------------------------------------------------------------ settings <-> forms */
  function copy(x) { return JSON.parse(JSON.stringify(x)); }
  function splitList(text) {
    return String(text || '').toUpperCase().split(/[\s,;]+/).map(function (s) { return s.trim(); }).filter(Boolean);
  }
  // The forms keep clusters as rows and blocked sections as text; everything else as in config.json.
  function fromConfig(cfg) {
    var f = {};
    Object.keys(cfg).forEach(function (k) { if (k.charAt(0) !== '_') f[k] = copy(cfg[k]); });
    f.clusters = Object.keys(cfg.clusters || {}).map(function (k) { return { name: k, sections: cfg.clusters[k].join(', ') }; });
    f.blocked = (cfg.blocked || []).map(function (b) {
      return { sections: b.sections === 'ALL' ? 'ALL' : b.sections.join(', '), day: b.day, periods: b.periods.slice() };
    });
    ['courses', 'activities', 'fixed_common_slots', 'locks', 'breaks', 'faculty', 'teacher_locks', 'generate_clusters'].forEach(function (k) { f[k] = f[k] || []; });
    f.rules_on = f.rules_on || {};
    RULE_KEYS.forEach(function (k) { if (f.rules_on[k] === undefined) f.rules_on[k] = true; });
    f.teachers = Object.assign({ assign: true, lab_teachers: 2, max_periods_week: 16, max_periods_day: 5, max_courses: 3, day_load_target: 4 }, f.teachers || {});
    f.weights = Object.assign({ teacher_day_load_above: 3, teacher_load_spread: 2, lab_teacher_other_cluster: 5, teacher_different_subjects: 1,
      room_changes: 3, lab_changes: 1 }, f.weights || {});
    f.rooms = f.rooms || [];
    f.room_settings = Object.assign({ assign: true }, f.room_settings || {});
    f.academic_year = f.academic_year || '2026-27';
    // the forms keep a teacher's subjects as text
    f.faculty = f.faculty.map(function (x) { return { id: x.id, name: x.name, cluster: x.cluster, subjects: (x.subjects || []).join(', ') }; });
    // the forms keep a break's length in minutes; its times are worked out from the periods
    f.breaks = f.breaks.map(function (b) {
      var len = b.start && b.end ? toMin(b.end) - toMin(b.start) : 0;
      return { after: b.after, label: b.label, minutes: len > 0 ? len : 30, start: b.start, end: b.end };
    });
    retime(f);
    return f;
  }
  /* Bell schedule: every period is PERIOD_MIN minutes long. The day starts at period 1's start; periods follow each
     other, and a break after a period pushes the rest back by its minutes. */
  var PERIOD_MIN = 55;
  function toMin(t) { var m = /^(\d{1,2}):(\d{2})$/.exec(String(t || '')); return m ? Number(m[1]) * 60 + Number(m[2]) : NaN; }
  function hhmm(n) { return String(Math.floor(n / 60) % 24).padStart(2, '0') + ':' + String(n % 60).padStart(2, '0'); }
  function retime(f) {
    var t = toMin(f.periods.length ? f.periods[0].start : '');
    if (isNaN(t)) t = 8 * 60;
    f.periods.forEach(function (p, i) {
      p.n = i + 1;
      p.start = hhmm(t); t += PERIOD_MIN; p.end = hhmm(t);
      f.breaks.forEach(function (b) {
        if (Number(b.after) !== p.n || i === f.periods.length - 1) return;
        var len = Math.max(5, Number(b.minutes) || 0);
        b.start = hhmm(t); t += len; b.end = hhmm(t);
      });
    });
  }
  // Priority instead of a penalty number: the higher the priority, the more the program likes that day or period.
  var PRIORITIES = [[0, 'Highest'], [1, 'High'], [3, 'Medium'], [6, 'Low'], [10, 'Very low'], [12, 'Lowest'], [20, 'Only if needed']];
  function priorityPick(obj) {
    var opts = PRIORITIES.slice();
    var cur = Number(obj.penalty) || 0;
    if (!opts.some(function (o) { return o[0] === cur; })) opts.push([cur, 'Custom (' + cur + ')']);
    return choose(opts, cur, function (v) { obj.penalty = Number(v); });
  }
  var RULE_KEYS = ['section_max_periods_day', 'same_class_per_day', 'same_class_cap', 'labs_at_once', 'teacher_own_cluster',
    'lab_teachers_any_cluster', 'theory_teacher_in_lab', 'teacher_max_week', 'teacher_max_day', 'teacher_max_courses', 'teacher_subjects',
    'gap_period', 'single_class_day', 'day_load_above', 'same_course_twice_a_day', 'day_period_penalties',
    'teacher_day_load_above', 'teacher_load_spread', 'lab_teacher_other_cluster', 'teacher_different_subjects',
    'room_capacity', 'same_room', 'same_lab'];
  function toConfig(f) {
    var cfg = copy(f);
    cfg.faculty = f.faculty.map(function (x) {
      return { id: String(x.id || '').trim().toUpperCase(), name: x.name, cluster: String(x.cluster || '').trim().toUpperCase(), subjects: splitList(x.subjects) };
    });
    cfg.breaks = f.breaks.map(function (b) { return { after: Number(b.after), label: b.label, start: b.start, end: b.end }; });
    cfg.clusters = {};
    f.clusters.forEach(function (c) { cfg.clusters[String(c.name).trim().toUpperCase()] = splitList(c.sections); });
    cfg.blocked = f.blocked.map(function (b) {
      var all = String(b.sections).trim().toUpperCase() === 'ALL';
      return { sections: all ? 'ALL' : splitList(b.sections), day: b.day, periods: b.periods.slice().sort(function (a, c) { return a - c; }) };
    });
    return cfg;
  }
  function dirty() { return F && JSON.stringify(toConfig(F)) !== savedText; }
  function setSaved(cfg) { F = fromConfig(cfg); savedText = JSON.stringify(toConfig(F)); }

  /* ------------------------------------------------------------ what the settings mean */
  function sectionIds() {
    var out = [];
    F.clusters.forEach(function (c) { splitList(c.sections).forEach(function (x) { out.push((F.section_prefix || '') + x); }); });
    return out;
  }
  function workingDays() { return F.days.filter(function (d) { return d.working; }); }
  // Where each break goes, from the times (not the stored "after", which can be wrong in an old file):
  // {period n: break} for the period the break follows. A gap in the times with no break still gets a column.
  function breakMap(periods, breaks) {
    var out = {};
    periods.forEach(function (p, k) {
      var next = periods[k + 1];
      if (!next) return;
      var b = (breaks || []).find(function (x) { return x.start && x.end && p.end <= x.start && x.end <= next.start; });
      if (b || p.end !== next.start) out[p.n] = b || { label: '', start: p.end, end: next.start };
    });
    return out;
  }
  function breakAfter(n) { return breakMap(F.periods, F.breaks)[n]; }
  function classesOf(course, t) {
    var r = F.ltp_rules[t], credits = Number(course[t]) || 0;
    return r ? Math.floor(credits * r.periods_per_credit / r.periods_per_class) : 0;
  }
  function weeklyText(course) {
    var parts = [];
    ['L', 'T', 'P'].forEach(function (t) {
      var n = classesOf(course, t), len = F.ltp_rules[t] ? F.ltp_rules[t].periods_per_class : 1;
      if (n) parts.push(n + ' ' + TYPE_NAMES[t].toLowerCase() + (n > 1 ? 's' : '') + (len > 1 ? ' (' + len + ' periods)' : ''));
    });
    return parts.join(' + ') || 'nothing';
  }
  function periodsPerSection() {
    var total = 0;
    F.courses.forEach(function (c) {
      if (c.schedule === false) return;
      ['L', 'T', 'P'].forEach(function (t) { total += classesOf(c, t) * (F.ltp_rules[t] ? F.ltp_rules[t].periods_per_class : 1); });
    });
    F.activities.forEach(function (a) { total += (Number(a.classes) || 0) * (Number(a.length) || 1); });
    F.fixed_common_slots.forEach(function (g) { total += g.slots.length; });
    return total;
  }

  /* ------------------------------------------------------------ small form helpers */
  function markDirty() {
    var el = document.getElementById('g-dirty');
    if (el) {
      el.textContent = dirty() ? 'Unsaved changes' : 'All changes saved';
      el.className = 'pill ' + (dirty() ? 'warn' : 'ok');
    }
  }
  function redraw() { UI.render(); }
  // A text box bound to obj[key]. kind 'num' keeps whole numbers as numbers.
  function box(obj, key, attrs, kind, after) {
    var el = h('input', Object.assign({ value: obj[key] == null ? '' : obj[key], autocomplete: 'off' }, attrs || {}));
    el.addEventListener('input', function () {
      var v = el.value;
      if (kind === 'num') v = v.trim() === '' ? '' : (Number.isInteger(Number(v)) ? Number(v) : v);
      if (kind === 'upper') v = v.toUpperCase();
      obj[key] = v;
      markDirty();
      if (after) after();
    });
    if (kind === 'upper') el.addEventListener('change', function () { el.value = obj[key]; });
    return el;
  }
  function numBox(obj, key, min, max, attrs, after) {
    return box(obj, key, Object.assign({ type: 'number', min: min, max: max, step: 1, class: 'num' }, attrs || {}), 'num', after);
  }
  function check(obj, key, label, after) {
    var el = h('input', { type: 'checkbox', checked: obj[key] !== false });
    el.addEventListener('change', function () { obj[key] = el.checked; markDirty(); if (after) after(); });
    return label ? h('label', { class: 'check' }, el, ' ', label) : el;
  }
  function choose(options, current, onChange) {
    var s = h('select', {}, options.map(function (o) { return h('option', { value: o[0], selected: String(o[0]) === String(current) }, o[1]); }));
    s.addEventListener('change', function () { onChange(s.value); markDirty(); });
    return s;
  }
  function removeBtn(list, i) {
    return h('button', { type: 'button', class: 'btn small', title: 'Remove this row', 'aria-label': 'Remove this row', onclick: function () { list.splice(i, 1); redraw(); } }, '×');
  }
  function addBtn(text, onclick) { return h('button', { type: 'button', class: 'btn small', onclick: function () { onclick(); redraw(); } }, '+ ' + text); }
  function rows(headers, list) {
    return h('div', { class: 'scroll' }, h('table', { class: 'dt gform' },
      h('thead', {}, h('tr', {}, headers.map(function (x) { return h('th', { scope: 'col' }, x); }))),
      h('tbody', {}, list.map(function (r) { return h('tr', {}, r.map(function (c) { return h('td', {}, c); })); }))));
  }
  function dayOptions(all) { return (all ? F.days : workingDays()).map(function (d) { return [d.id, d.id + ' · ' + d.name]; }); }
  function periodOptions() { return F.periods.map(function (p) { return [p.n, 'P' + p.n + ' · ' + p.start + '–' + p.end]; }); }

  /* ------------------------------------------------------------ the parts of the form */
  function partSections() {
    var ids = sectionIds();
    return h('div', {},
      UI.panel('Semester', 'Section names are the prefix followed by the section letter, for example 6 + A = 6A. ' +
        'Semesters of the same academic year and term run at the same time, so they never share a teacher or room at one time.',
        h('div', { class: 'fields' },
          semPickers('-sec'),
          UI.field('Term', h('span', {}, Number(F.semester) % 2 === 0 ? 'Even (2, 4, 6, 8)' : 'Odd (1, 3, 5, 7)')),
          UI.field('Section name prefix', box(F, 'section_prefix', { size: 6 }, 'upper', markDirty)))),
      UI.panel('Clusters and their sections', 'Type the section letters of each cluster, separated by commas.',
        rows(['Cluster', 'Section letters', 'Sections', ''], F.clusters.map(function (c, i) {
          var count = h('span', { class: 'muted' }, String(splitList(c.sections).length));
          return [box(c, 'name', { size: 4, 'aria-label': 'Cluster name' }, 'upper'),
            box(c, 'sections', { class: 'wide', placeholder: 'E, F, O, P', 'aria-label': 'Section letters' }, null,
              function () { count.textContent = String(splitList(c.sections).length); }),
            count, removeBtn(F.clusters, i)];
        })),
        addBtn('Add cluster', function () { F.clusters.push({ name: '', sections: '' }); }),
        h('p', { class: 'note gap' }, ids.length + ' sections: ' + (ids.join(', ') || 'none yet'))));
  }

  function partCourses() {
    var avail = workingDays().length * F.periods.length;
    return h('div', {},
      UI.panel('Subjects (L-T-P)', 'L = one lecture of one period per credit. T and P = one 2-period tutorial or lab per credit ' +
        '(the whole section, all batches together). Untick "On timetable" for a subject that has no classes, such as a MOOC.',
        rows(['Code', 'Short', 'Name', 'L', 'T', 'P', 'On timetable', 'Each week', ''], F.courses.map(function (c, i) {
          var each = h('small', {}, weeklyText(c));
          var upd = function () { each.textContent = weeklyText(c); };
          return [box(c, 'code', { size: 12, placeholder: '23CS6PCMAL', 'aria-label': 'Course code' }, 'upper'),
            box(c, 'short', { size: 6, placeholder: 'ML', 'aria-label': 'Short name' }, 'upper'),
            box(c, 'name', { class: 'wide', placeholder: 'Machine Learning', 'aria-label': 'Course name' }),
            numBox(c, 'L', 0, 10, { 'aria-label': 'L credits' }, upd), numBox(c, 'T', 0, 10, { 'aria-label': 'T credits' }, upd),
            numBox(c, 'P', 0, 10, { 'aria-label': 'P credits' }, upd), check(c, 'schedule'), each, removeBtn(F.courses, i)];
        })),
        addBtn('Add subject', function () { F.courses.push({ code: '', short: '', name: '', L: 3, T: 0, P: 0, schedule: true }); })),
      UI.panel('Other periods every section gets', 'For example one Seminar / Workshop / Proctor Meet period a week. The program places them.',
        rows(['Short', 'Name', 'Per week', 'Periods each', ''], F.activities.map(function (a, i) {
          return [box(a, 'short', { size: 6, 'aria-label': 'Short name' }, 'upper'), box(a, 'label', { class: 'wide', 'aria-label': 'Name' }),
            numBox(a, 'classes', 0, 10, { 'aria-label': 'Per week' }), numBox(a, 'length', 1, 4, { 'aria-label': 'Periods each' }), removeBtn(F.activities, i)];
        })),
        addBtn('Add period', function () { F.activities.push({ code: '', short: '', label: '', classes: 1, length: 1 }); })),
      h('div', { class: 'box ok' }, h('p', {}, 'Each section needs ' + periodsPerSection() + ' periods a week (with the fixed PE periods). ' +
        'The week has ' + avail + ' periods (' + workingDays().length + ' days × ' + F.periods.length + ' periods).')));
  }

  function weekPicker(group, clash) {
    clash = clash || {};
    var used = {};
    F.fixed_common_slots.forEach(function (g) {
      if (g !== group) g.slots.forEach(function (s) { used[s[0] + '-' + s[1]] = g.short || 'another'; });
    });
    var head = [h('th', { class: 'rowh' }, '')];
    F.periods.forEach(function (p) {
      head.push(h('th', {}, 'P' + p.n, h('small', {}, p.start)));
      if (breakAfter(p.n)) head.push(h('th', { class: 'brk' }));
    });
    var body = workingDays().map(function (d) {
      var tr = [h('th', { class: 'rowh' }, d.id)];
      F.periods.forEach(function (p) {
        var key = d.id + '-' + p.n;
        var on = group.slots.some(function (s) { return s[0] === d.id && Number(s[1]) === p.n; });
        var other = used[key];
        var bad = on && clash[d.id];
        tr.push(h('td', { class: 'cell pick' + (on ? ' on' : '') + (other ? ' none' : '') + (bad ? ' clash' : '') },
          h('button', {
            type: 'button', disabled: !!other, 'aria-pressed': on ? 'true' : 'false',
            title: other ? 'Used by ' + other : (bad ? 'Clash: ' + clash[d.id] + ' ' + (group.short || 'fixed') + ' periods on ' + d.id + '. Click to remove' :
              on ? 'Click to remove' : 'Click to make this a ' + (group.short || 'fixed') + ' period'),
            onclick: function () {
              if (on) group.slots = group.slots.filter(function (s) { return !(s[0] === d.id && Number(s[1]) === p.n); });
              else group.slots.push([d.id, p.n]);
              redraw();
            }
          }, on ? (group.short || 'Fixed') : (other || ''))));
        if (breakAfter(p.n)) tr.push(h('td', { class: 'brk' }));
      });
      return h('tr', {}, tr);
    });
    return h('div', { class: 'scroll' }, h('table', { class: 'wk' }, h('thead', {}, h('tr', {}, head)), h('tbody', {}, body)));
  }

  // Days on which a fixed group has more periods than "Same class per day" allows: {day: count}
  function fixedClashDays(g) {
    if (F.rules_on.same_class_per_day === false) return {};
    var most = Number(F.limits.max_same_class_per_day) || 1, per = {}, out = {};
    g.slots.forEach(function (s) { per[s[0]] = (per[s[0]] || 0) + 1; });
    Object.keys(per).forEach(function (d) { if (per[d] > most) out[d] = per[d]; });
    return out;
  }
  function partFixed() {
    var groups = F.fixed_common_slots.map(function (g, i) {
      var clash = fixedClashDays(g), most = Number(F.limits.max_same_class_per_day) || 1;
      var days = Object.keys(clash);
      return h('section', { class: 'panel' },
        h('div', { class: 'fields' },
          UI.field('Short name', box(g, 'short', { size: 6 }, 'upper')),
          UI.field('Shown in the timetable as', box(g, 'label', { class: 'wide' })),
          h('label', { class: 'field grow' }, h('span', {}, 'Full name'), box(g, 'name', { class: 'wide' })),
          h('div', { class: 'field' }, h('span', {}, ' '), h('button', { type: 'button', class: 'btn small', onclick: function () { F.fixed_common_slots.splice(i, 1); redraw(); } }, 'Remove this group'))),
        h('p', { class: 'note gap' }, 'Click the periods. ' + g.slots.length + ' chosen: ' +
          (g.slots.map(function (s) { return s[0] + ' P' + s[1]; }).join(', ') || 'none')),
        days.length ? h('div', { class: 'box err', role: 'alert' }, h('p', {}, 'Clash: ' + days.map(function (d) { return clash[d] + ' ' + (g.short || 'fixed') + ' periods on ' + d; }).join(', ') +
          '. The rule "Same class per day" allows ' + most + ' a day, so a subject\'s classes go on different days. ' +
          'Move the extra periods to another day (or switch the rule off on the Rules page). Settings with a clash cannot be saved.')) : null,
        weekPicker(g, clash));
    });
    return h('div', {},
      h('p', { class: 'editnote' }, 'Fixed periods are the same for every section (for example the professional elective, so students of all sections can join). ' +
        'Nothing else is placed in them.'),
      groups,
      addBtn('Add a group of fixed periods', function () { F.fixed_common_slots.push({ code: '', short: '', label: '', name: '', slots: [] }); }));
  }

  var facPick = 'ALL';
  function partFaculty() {
    var clusterNames = F.clusters.map(function (c) { return String(c.name).trim().toUpperCase(); }).filter(Boolean);
    var counts = {};
    F.faculty.forEach(function (x) { counts[x.cluster] = (counts[x.cluster] || 0) + 1; });
    var shown = F.faculty.map(function (x, i) { return [x, i]; }).filter(function (p) { return facPick === 'ALL' || p[0].cluster === facPick; });
    var all = F.courses.filter(function (c) { return c.short; }).map(function (c) { return String(c.short).toUpperCase(); });
    var nameOf = {};
    F.courses.forEach(function (c) { if (c.short) nameOf[String(c.short).toUpperCase()] = c.name || ''; });
    // Checkboxes of the subjects: Any (nothing ticked), None (the teacher takes no class this semester: "NONE"),
    // or some subjects. Calls done(list) on every change.
    function subjectChecks(chosen, extra, done) {
      var none = chosen.indexOf('NONE') >= 0;
      var list = all.concat(extra.filter(function (s) { return s !== 'NONE' && all.indexOf(s) < 0; }));
      var anyBox = h('input', { type: 'checkbox', checked: !chosen.length });
      var noneBox = h('input', { type: 'checkbox', checked: none });
      var boxes = list.map(function (s) {
        var el = h('input', { type: 'checkbox', checked: !none && chosen.indexOf(s) >= 0, value: s });
        el.addEventListener('change', function () { if (el.checked) noneBox.checked = false; settle(); });
        return el;
      });
      function ticked() { return boxes.filter(function (x) { return x.checked; }).map(function (x) { return x.value; }); }
      function settle() { anyBox.checked = !noneBox.checked && !ticked().length; done(noneBox.checked ? ['NONE'] : ticked()); }
      anyBox.addEventListener('change', function () {
        if (anyBox.checked) { noneBox.checked = false; boxes.forEach(function (x) { x.checked = false; }); }
        settle();
      });
      noneBox.addEventListener('change', function () { if (noneBox.checked) boxes.forEach(function (x) { x.checked = false; }); settle(); });
      return h('div', { class: 'checks' }, h('label', { class: 'check', title: 'May take any subject' }, anyBox, ' Any'),
        h('label', { class: 'check', title: 'Takes no class this semester' }, noneBox, ' None'),
        boxes.map(function (el) { return h('label', { class: 'check', title: nameOf[el.value] || el.value }, el, ' ', el.value); }));
    }
    function subjectText(v) { return !v.length ? 'Any subject' : v.indexOf('NONE') >= 0 ? 'None (no classes)' : v.join(', '); }
    function subjectCell(x) {
      var mine = splitList(x.subjects);
      var label = h('span', {}, subjectText(mine));
      return h('details', { class: 'subj' }, h('summary', {}, label),
        subjectChecks(mine, mine, function (v) { x.subjects = v.join(', '); label.textContent = subjectText(v); markDirty(); }));
    }
    var bulk = [];
    var secs = sectionIds().sort().map(function (s) { return [s, s]; });
    var courseOpts = F.courses.filter(function (c) { return c.short && c.schedule !== false; }).map(function (c) { return [c.short, c.short]; });
    var teacherOpts = F.faculty.filter(function (x) { return x.id; }).map(function (x) { return [x.id, x.id + ' · ' + x.name + ' (' + x.cluster + ')']; });
    return h('div', {},
      h('p', { class: 'editnote' }, 'Teachers by cluster, from the faculty group list. A section\'s theory classes are taught by its own cluster\'s teachers; ' +
        'labs may take teachers from any cluster (both can be changed on the Rules page). Subjects: tick the subjects a teacher may take ' +
        '(from the Subjects and labs page), leave Any for any subject, or tick None for a teacher who takes no class this semester.'),
      h('div', { class: 'filters' }, UI.field('Cluster', UI.select('g-fac', [['ALL', 'All clusters (' + F.faculty.length + ')']].concat(clusterNames.map(function (c) {
        return [c, 'Cluster ' + c + ' (' + (counts[c] || 0) + ')'];
      })), facPick, function (v) { facPick = v; redraw(); }))),
      UI.panel('Subjects for all shown teachers', 'Tick subjects, then give them to every teacher in the list below (' + shown.length +
        (facPick === 'ALL' ? ', all clusters' : ', cluster ' + facPick) + '). To set one teacher, use the Subjects column instead.',
        subjectChecks([], [], function (v) { bulk = v; }),
        h('div', { class: 'checks gap' },
          h('button', { type: 'button', class: 'btn small', onclick: function () {
            shown.forEach(function (p) { p[0].subjects = bulk.join(', '); }); markDirty(); redraw();
          } }, 'Set for all ' + shown.length + ' (replace)'),
          h('button', { type: 'button', class: 'btn small', onclick: function () {
            if (!bulk.length) return;
            shown.forEach(function (p) {
              var mine = splitList(p[0].subjects);
              if (!mine.length) return;   // "any" already covers them
              if (bulk.indexOf('NONE') >= 0) { p[0].subjects = 'NONE'; return; }
              mine = mine.filter(function (s) { return s !== 'NONE'; });   // adding subjects to "none" gives just those
              bulk.forEach(function (s) { if (mine.indexOf(s) < 0) mine.push(s); });
              p[0].subjects = mine.join(', ');
            });
            markDirty(); redraw();
          } }, 'Add to all ' + shown.length))),
      UI.panel('Faculty', shown.length + ' teachers',
        rows(['Short id', 'Name', 'Cluster', 'Subjects', ''], shown.map(function (p) {
          var x = p[0];
          return [box(x, 'id', { size: 6, 'aria-label': 'Short id' }, 'upper'), box(x, 'name', { class: 'wide', 'aria-label': 'Name' }),
            choose(clusterNames.map(function (c) { return [c, c]; }), x.cluster, function (v) { x.cluster = v; }),
            subjectCell(x), removeBtn(F.faculty, p[1])];
        })),
        addBtn('Add teacher', function () { F.faculty.push({ id: '', name: '', cluster: facPick === 'ALL' ? (clusterNames[0] || '') : facPick, subjects: '' }); })),
      UI.panel('Teachers given by hand', 'The program always uses this teacher for that section\'s subject (theory or lab).',
        rows(['Section', 'Subject', 'Theory or lab', 'Teacher', ''], F.teacher_locks.map(function (l, i) {
          return [choose(secs, l.section, function (v) { l.section = v; }), choose(courseOpts, l.course, function (v) { l.course = v; }),
            choose([['theory', 'Theory'], ['lab', 'Lab']], l.kind, function (v) { l.kind = v; }),
            choose(teacherOpts, l.teacher, function (v) { l.teacher = v; }), removeBtn(F.teacher_locks, i)];
        })),
        addBtn('Give a teacher by hand', function () {
          F.teacher_locks.push({ section: secs.length ? secs[0][0] : '', course: courseOpts.length ? courseOpts[0][0] : '', kind: 'theory', teacher: teacherOpts.length ? teacherOpts[0][0] : '' });
        })));
  }

  function partLocks() {
    var secs = sectionIds().sort().map(function (s) { return [s, s]; });
    var subjects = F.courses.filter(function (c) { return c.schedule !== false && c.short; }).map(function (c) { return [c.short, c.short + ' · ' + (c.name || '')]; })
      .concat(F.activities.filter(function (a) { return a.short; }).map(function (a) { return [a.short, a.short + ' · ' + (a.label || '')]; }));
    function typesOf(short) {
      var a = F.activities.find(function (x) { return x.short === short; });
      if (a) return [['A', 'Activity']];
      var c = F.courses.find(function (x) { return x.short === short; });
      return ['L', 'T', 'P'].filter(function (t) { return c && Number(c[t]) > 0; }).map(function (t) { return [t, TYPE_NAMES[t]]; });
    }
    // a lock that points at something no longer there (a removed section, day or period) is shown as it will be saved
    function has(options, v) { return options.some(function (o) { return String(o[0]) === String(v); }); }
    var lockRows = F.locks.map(function (l, i) {
      if (!has(secs, l.section) && secs.length) l.section = secs[0][0];
      if (!has(subjects, l.course) && subjects.length) l.course = subjects[0][0];
      if (!has(dayOptions(), l.day) && workingDays().length) l.day = workingDays()[0].id;
      if (!has(periodOptions(), l.period) && F.periods.length) l.period = F.periods[0].n;
      var types = typesOf(l.course);
      if (!types.some(function (t) { return t[0] === l.type; }) && types.length) l.type = types[0][0];
      return [choose(secs, l.section, function (v) { l.section = v; }),
        choose(subjects, l.course, function (v) { l.course = v; redraw(); }),
        choose(types, l.type, function (v) { l.type = v; }),
        choose(dayOptions(), l.day, function (v) { l.day = v; }),
        choose(periodOptions(), l.period, function (v) { l.period = Number(v); }),
        removeBtn(F.locks, i)];
    });
    var blockRows = F.blocked.map(function (b, i) {
      var boxes = h('div', { class: 'checks' }, F.periods.map(function (p) {
        var el = h('input', { type: 'checkbox', checked: b.periods.indexOf(p.n) >= 0 });
        el.addEventListener('change', function () {
          b.periods = b.periods.filter(function (n) { return n !== p.n; });
          if (el.checked) b.periods.push(p.n);
          markDirty();
        });
        return h('label', { class: 'check' }, el, 'P' + p.n);
      }));
      return [box(b, 'sections', { size: 16, placeholder: 'ALL or 6A, 6B', 'aria-label': 'Sections' }, 'upper'),
        choose(dayOptions(true), b.day, function (v) { b.day = v; }), boxes, removeBtn(F.blocked, i)];
    });
    var first = secs.length ? secs[0][0] : '';
    var firstSubject = subjects.length ? subjects[0][0] : '';
    return h('div', {},
      UI.panel('Classes placed by hand', 'The program never moves these, and builds everything else around them. Period = the first period of the class.',
        rows(['Section', 'Subject', 'Type', 'Day', 'Period', ''], lockRows),
        addBtn('Add a locked class', function () {
          F.locks.push({ section: first, course: firstSubject, type: (typesOf(firstSubject)[0] || ['L'])[0], day: workingDays()[0].id, period: F.periods[0].n });
        })),
      UI.panel('Periods kept free', 'No class is placed in these periods. Type ALL for every section, or a list such as 6A, 6B.',
        rows(['Sections', 'Day', 'Periods', ''], blockRows),
        addBtn('Add free periods', function () { F.blocked.push({ sections: 'ALL', day: workingDays()[0].id, periods: [] }); })));
  }

  function partSchedule() {
    retime(F);
    function again() { retime(F); redraw(); }
    var dayStart = h('input', { type: 'time', value: F.periods.length ? F.periods[0].start : '08:00', 'aria-label': 'Day starts at' });
    dayStart.addEventListener('change', function () {
      if (isNaN(toMin(dayStart.value)) || !F.periods.length) return;
      F.periods[0].start = dayStart.value; markDirty(); again();
    });
    var afterOpts = F.periods.slice(0, -1).map(function (p) { return [p.n, 'P' + p.n + ' (ends ' + p.end + ')']; });
    return h('div', {},
      UI.panel('Days', 'Priority: how much the program likes to put classes on that day. Lower it to keep classes off a day unless needed.',
        rows(['Day', 'Name', 'Working day', 'Priority'], F.days.map(function (d) {
          return [h('b', {}, d.id), box(d, 'name', { size: 12, 'aria-label': 'Day name' }), check(d, 'working', null, redraw), priorityPick(d)];
        })),
        F.days.length < 7 ? addBtn('Add Sunday', function () { F.days.push({ id: 'SUN', name: 'Sunday', working: true, penalty: 20 }); }) : null),
      UI.panel('Periods (bell schedule)', 'Every class is ' + PERIOD_MIN + ' minutes. Set when the day starts; the times of every period and break follow from it. ' +
        'Priority: how much the program likes to use that period. Removing a period renumbers the ones after it.',
        h('div', { class: 'fields' }, UI.field('Day starts at', dayStart),
          UI.field('Each class', h('span', {}, PERIOD_MIN + ' minutes')),
          UI.field('Day ends at', h('span', {}, F.periods.length ? F.periods[F.periods.length - 1].end : '—'))),
        rows(['Period', 'Time', 'Priority', ''], F.periods.map(function (p, i) {
          return [h('b', {}, 'P' + p.n), p.start + ' – ' + p.end, priorityPick(p),
            h('button', { type: 'button', class: 'btn small', 'aria-label': 'Remove this period', onclick: function () {
              var first = F.periods[0].start;
              F.periods.splice(i, 1);
              if (F.periods.length) F.periods[0].start = first;
              F.breaks.forEach(function (b) { if (b.after > i + 1) b.after -= 1; });
              again();
            } }, '×')];
        })),
        addBtn('Add period', function () { F.periods.push({ n: F.periods.length + 1, start: '', end: '', penalty: 0 }); retime(F); })),
      UI.panel('Breaks', 'A break comes after a period and pushes the later periods back by its length. A 2-period lab or tutorial never crosses a break.',
        rows(['Name', 'Comes after', 'Minutes', 'Time', ''], F.breaks.map(function (b, i) {
          return [box(b, 'label', { size: 8, 'aria-label': 'Name' }),
            choose(afterOpts, b.after, function (v) { b.after = Number(v); again(); }),
            (function () {
              var el = numBox(b, 'minutes', 5, 240, { 'aria-label': 'Minutes' }, function () { if (Number(b.minutes) >= 5) { retime(F); markDirty(); } });
              el.addEventListener('change', again);   // show the new times once the box is left
              return el;
            })(),
            b.start + ' – ' + b.end, removeBtn(F.breaks, i)];
        })),
        addBtn('Add break', function () {
          F.breaks.push({ after: afterOpts.length ? afterOpts[0][0] : 1, label: 'BREAK', minutes: 15, start: '', end: '' }); retime(F);
        })));
  }

  var roomPick = 'ALL';
  function partRooms() {
    var shown = F.rooms.filter(function (r) { return roomPick === 'ALL' || r.type === roomPick; });
    var used = function (t) { return F.rooms.filter(function (r) { return r.type === t && r.use !== false; }).length; };
    function reload() {
      startBusy('rooms');
      api.generator.reloadRooms().then(function (r) {
        endBusy();
        F.rooms = r.rooms;
        savedText = JSON.stringify(toConfig(Object.assign({}, JSON.parse(savedText), { rooms: r.rooms })));
        message = { ok: true, text: r.rooms.length + ' rooms read from the database (Use ticks kept).', part: currentPart };
        redraw();
      }).catch(fail);
    }
    return h('div', {},
      h('p', { class: 'editnote' }, 'Classrooms and labs the generator may use, shared by every semester. A lecture or tutorial gets a classroom, a lab gets a lab; ' +
        'no room ever has two classes at once, and rooms used by other published semesters of the same academic year are kept free. Untick Use to keep a room out.'),
      UI.panel('Room settings', null, rows(['Setting', 'Value', ''], [
        [check(F.room_settings, 'assign', 'Assign rooms'), '', h('small', {}, 'untick to build the week without rooms')],
        ['In use', used('CLASSROOM') + ' classrooms, ' + used('LAB') + ' labs', h('button', { type: 'button', class: 'btn small', disabled: !!busy || !allowed() || !(status && status.database), onclick: reload },
          busy === 'rooms' ? 'Reading…' : 'Reload rooms from the database')]
      ])),
      h('div', { class: 'filters' }, UI.field('Show', UI.select('g-roomtype', [['ALL', 'All rooms (' + F.rooms.length + ')'], ['CLASSROOM', 'Classrooms'], ['LAB', 'Labs']], roomPick, function (v) { roomPick = v; redraw(); }))),
      UI.panel('Rooms', shown.length + ' rooms',
        rows(['Use', 'Room', 'Type', 'Block', 'Floor'], shown.map(function (r) {
          return [check(r, 'use', null, markDirty), h('b', {}, r.number), r.type === 'LAB' ? 'Lab' : 'Classroom', r.building, String(r.floor)];
        }))));
  }

  // Publish: store this semester's timetable in the database (the rest of the Timetable Finder shows it, and other
  // semesters of the same year keep its teachers and rooms free), or take it out again.
  function publishPanel(M, failed, stale) {
    var pub = status && status.published;
    var newer = pub && status.resultTime && status.resultTime > pub.time + 1000;
    function doPublish(remove) {
      var q = remove ? 'Take ' + semLabel(sem) + ' out of the Timetable Finder? Its classes are deleted from the database; the timetable stays here.'
        : 'Publish ' + semLabel(sem) + ' to the Timetable Finder? It replaces what was published for this semester before.';
      if (!window.confirm(q)) return;
      startBusy(remove ? 'unpublish' : 'publish');
      api.generator.publish(sem, remove).then(function (r) {
        return Promise.all([api.generator.status(sem), api.generator.semesters()]).then(function (x) {
          endBusy(); status = x[0]; sems = x[1];
          message = remove ? { ok: true, text: 'The ' + semLabel(sem) + ' was taken out of the Timetable Finder.', part: currentPart }
            : { ok: true, text: 'Published: ' + r.published.sections + ' sections and ' + r.published.classes + ' classes of ' + semLabel(sem) +
              ' are now in the Timetable Finder (Sections, Faculty and Rooms pages). Other semesters of ' + r.published.academic_year + ' keep these teachers and rooms free.', part: currentPart };
          redraw();
        });
      }).catch(fail);
    }
    var off = !!busy || !allowed() || !(status && status.database);
    return UI.panel('Timetable Finder', null,
      h('p', {}, pub ? UI_pill(newer ? 'warn' : 'ok', newer ? 'Published, but this timetable is newer' : 'Published')
        : UI_pill('warn', 'Not published'), ' ',
      pub ? 'The ' + semLabel(sem) + ' was stored on ' + new Date(pub.time).toLocaleString() + ' (' + pub.sections + ' sections, ' + pub.classes + ' classes).'
        : 'This timetable is only here. Publish it to show it in the Timetable Finder and to keep its teachers and rooms free for the other semesters of ' + M.academic_year + '.'),
      h('div', { class: 'checks' },
        h('button', { type: 'button', class: 'btn primary', disabled: off || failed.length > 0 || !!stale, onclick: function () { doPublish(false); },
          title: failed.length ? 'Some rules are broken' : (stale ? 'Generate the timetable again first' : '') },
        busy === 'publish' ? 'Publishing…' : (pub ? 'Publish again (replace)' : 'Publish to Timetable Finder')),
        pub ? h('button', { type: 'button', class: 'btn', disabled: off, onclick: function () { doPublish(true); } }, busy === 'unpublish' ? 'Removing…' : 'Take out of Timetable Finder') : null),
      status && !status.database ? h('p', { class: 'muted' }, 'The database is switched off for the generator, so publishing is not possible.') : null);
  }

  // "semester 6 of 2026-27" for a key such as "2026-27/6"
  function semLabel(key) { var k = String(key || '').split('/'); return 'semester ' + k[1] + ' of ' + k[0]; }

  // Year and semester pickers. Choosing a pair that has no settings yet creates it, copying the settings of the one
  // being edited (days, periods, rules, clusters, subjects; not the locks). Used at the top and on the Sections page.
  function semPickers(where) {
    var k = String(sem).split('/'), year = k[0], num = k[1];
    var years = {}, first = new Date().getFullYear() - 2;
    for (var y = first; y <= first + 6; y++) years[y + '-' + String((y + 1) % 100).padStart(2, '0')] = true;
    sems.forEach(function (x) { years[x.academic_year] = true; });
    var has = function (key) { return sems.some(function (x) { return x.key === key; }); };
    var info = function (key) { return sems.find(function (x) { return x.key === key; }); };
    function choose(y, n) {
      var key = y + '/' + n;
      if (key === sem) return;
      if (dirty() && !window.confirm('You have unsaved changes in ' + semLabel(sem) + '. Switch anyway (they are lost)?')) { redraw(); return; }
      if (has(key)) { switchTo(key); return; }
      if (!allowed()) { message = { ok: false, text: semLabel(key) + ' has no settings yet, and new ones can only be made on the computer that runs the server.', part: currentPart }; redraw(); return; }
      if (!window.confirm(semLabel(key) + ' has no settings yet. Make them now by copying the settings of ' + semLabel(sem) +
        ' (days, periods, rules, clusters and subjects; change the subjects afterwards)?')) { redraw(); return; }
      startBusy('add');
      api.generator.addSemester(y, n, sem).then(function (r) { endBusy(); switchTo(r.created); }).catch(fail);
    }
    var yearSel = UI.select('g-year' + (where || ''), Object.keys(years).sort().reverse().map(function (y) {
      var n = sems.filter(function (x) { return x.academic_year === y; }).length;
      return [y, y + (n ? ' (' + n + ' semester' + (n > 1 ? 's' : '') + ')' : '')];
    }), year, function (v) {
      // keep the semester number if that year has it, else its first semester, else the same number (new)
      var inYear = sems.filter(function (x) { return x.academic_year === v; });
      choose(v, inYear.some(function (x) { return x.number === num; }) || !inYear.length ? num : inYear[0].number);
    });
    var semSel = UI.select('g-semnum' + (where || ''), [1, 2, 3, 4, 5, 6, 7, 8].map(function (n) {
      var x = info(year + '/' + n);
      return [String(n), 'Semester ' + n + (x ? (x.published ? ' · published' : (x.hasResult ? ' · generated' : '')) : ' · new')];
    }), num, function (v) { choose(year, v); });
    return [UI.field('Academic year', yearSel), UI.field('Semester', semSel)];
  }

  // The semester being edited, its term and whether it is published.
  function semesterBar() {
    var cur = sems.find(function (x) { return x.key === sem; }) || {};
    var others = sems.filter(function (x) { return x.academic_year === cur.academic_year && x.term === cur.term && x.key !== sem; });
    return h('div', { class: 'filters genbar' }, semPickers(),
      h('span', { class: 'muted' }, (cur.term === 'EVEN' ? 'Even' : 'Odd') + ' term of ' + cur.academic_year + ' · ',
        cur.published ? UI_pill('ok', 'published') : UI_pill('warn', 'not published'),
        others.length ? ' · runs together with ' + others.map(function (x) { return 'semester ' + x.number + (x.published ? ' (published)' : ' (not published)'); }).join(', ') : ''));
  }
  function switchTo(n) {
    sem = n; F = null; result = null; status = null; message = null; lastLog = ''; pick = { cluster: '', section: '' };
    UI.go('generate', { s: n, p: currentPart === 'result' ? 'sections' : currentPart });
  }

  function partRules() {
    var L = F.limits, W = F.weights, T = F.teachers, R = F.rules_on;
    function line(label, control, note) { return [label, control, h('small', {}, note)]; }
    // a rule with its on/off switch
    function rule(key, label, control, note) { return [check(R, key, null, markDirty), label, control || '', h('small', {}, note)]; }
    var clusterNames = F.clusters.map(function (c) { return String(c.name).trim().toUpperCase(); }).filter(Boolean);
    var pickClusters = h('div', { class: 'checks' }, clusterNames.map(function (cl) {
      var el = h('input', { type: 'checkbox', checked: F.generate_clusters.indexOf(cl) >= 0 });
      el.addEventListener('change', function () {
        F.generate_clusters = F.generate_clusters.filter(function (x) { return x !== cl; });
        if (el.checked) F.generate_clusters.push(cl);
        F.generate_clusters.sort();
        markDirty();
      });
      return h('label', { class: 'check' }, el, 'Cluster ' + cl);
    }));
    return h('div', {},
      UI.panel('Which clusters to generate', 'Tick the clusters to build now. None ticked = all clusters (everything is built again). ' +
        'Clusters not ticked keep their last timetable, and their teachers and rooms stay free, so you can build one cluster at a time without clashes. ' +
        'Publish when every cluster is done: publishing stores all clusters of the semester together.',
        pickClusters),
      UI.panel('Hard rules (never broken)', 'Untick a rule to switch it off. Always kept, whatever you tick: no section and no teacher has two classes at once, ' +
        'every subject gets its L-T-P classes, the fixed PE periods, locked classes, 2-period classes never cross a break, never two classes in one room, ' +
        'and teachers and rooms used by other published semesters of the same academic year stay free.',
        rows(['On', 'Rule', 'Value', 'Meaning'], [
          rule('section_max_periods_day', 'Most periods a day', numBox(L, 'max_periods_per_day', 1, 14), 'per section'),
          rule('same_class_per_day', 'Same class per day', numBox(L, 'max_same_class_per_day', 1, 10), '1 = 3 lectures go on 3 different days'),
          rule('same_class_cap', 'Same class in one period: most sections', h('span', { class: 'checks', style: 'flex-wrap:nowrap;white-space:nowrap' },
            'L ', numBox(L.max_sections_same_class_per_period, 'L', 1, 100), ' T ', numBox(L.max_sections_same_class_per_period, 'T', 1, 100),
            ' P ', numBox(L.max_sections_same_class_per_period, 'P', 1, 100)), 'lecture, tutorial, lab of one subject at the same time'),
          rule('labs_at_once', 'Sections in labs at once', numBox(L, 'max_sections_in_labs_per_period', 1, 100), 'any lab, all sections'),
          rule('teacher_own_cluster', 'Theory teachers only from the section\'s own cluster', null, 'lectures and tutorials'),
          rule('lab_teachers_any_cluster', 'Lab teachers may come from any cluster', null, 'off = labs also only from the own cluster'),
          rule('theory_teacher_in_lab', 'The subject\'s theory teacher is one of its lab teachers', null, 'same section and subject'),
          rule('teacher_max_week', 'Teacher: most periods a week', numBox(T, 'max_periods_week', 1, 60), 'all sections together'),
          rule('teacher_max_day', 'Teacher: most periods a day', numBox(T, 'max_periods_day', 1, 14), ''),
          rule('teacher_max_courses', 'Teacher: most theory classes', numBox(T, 'max_courses', 1, 20), 'section-subjects, for example 6A ML + 6B ML = 2'),
          rule('teacher_subjects', 'Teachers only take their own subjects', null, 'the Subjects column of the faculty list (empty = any subject)'),
          rule('room_capacity', 'Enough free rooms in every period', null, 'no more lectures than free classrooms, no more labs than free labs')
        ])),
      UI.panel('Soft rules (avoided as much as possible)', 'Untick to switch off. Points for each time it happens; the program finds the week with the fewest points.',
        rows(['On', 'Avoid', 'Points', ''], [
          rule('gap_period', 'A free period between two classes', numBox(W, 'gap_period', 0, 1000), 'per free period, per section'),
          rule('single_class_day', 'A day with only one class', numBox(W, 'single_class_day', 0, 1000), 'per day'),
          rule('day_load_above', 'Section periods in a day above', h('span', { class: 'checks' }, numBox(W, 'day_load_target', 0, 14), ' → ', numBox(W, 'day_load_above', 0, 1000)), 'points per extra period'),
          rule('same_course_twice_a_day', 'The same subject twice in a day', numBox(W, 'same_course_twice_a_day', 0, 1000), 'for example a lecture and its lab'),
          rule('day_period_penalties', 'Day and period priorities', null, 'the priorities on the Days and periods page'),
          rule('teacher_day_load_above', 'Teacher periods in a day above', h('span', { class: 'checks' }, numBox(T, 'day_load_target', 0, 14), ' → ', numBox(W, 'teacher_day_load_above', 0, 1000)), 'points per extra period'),
          rule('teacher_load_spread', 'Uneven teacher load', numBox(W, 'teacher_load_spread', 0, 1000), 'per period of the busiest teacher'),
          rule('lab_teacher_other_cluster', 'A lab teacher from another cluster', numBox(W, 'lab_teacher_other_cluster', 0, 1000), 'per lab teacher'),
          rule('teacher_different_subjects', 'A teacher with many different subjects', numBox(W, 'teacher_different_subjects', 0, 1000), 'per subject a teacher takes'),
          rule('same_room', 'A section moving between classrooms', numBox(W, 'room_changes', 0, 1000), 'per classroom a section uses'),
          rule('same_lab', 'A subject\'s labs in different labs', numBox(W, 'lab_changes', 0, 1000), 'per lab room a section-subject uses'),
          ['', 'Moving a class or teacher (repair only)', numBox(W, 'changed_class_in_repair', 0, 1000), h('small', {}, 'per class moved from the last timetable')]
        ])),
      UI.panel('Teachers', null, rows(['Setting', 'Value', ''], [
        line(check(T, 'assign', 'Assign teachers'), '', 'untick to build the week without teachers'),
        line('Teachers in each lab', numBox(T, 'lab_teachers', 1, 4), 'per lab session')
      ])),
      UI.panel('Solver', null, rows(['Setting', 'Value', ''], [
        line('Time limit', numBox(L, 'time_limit_seconds', 5, 240), 'seconds (5 to 240); it stops earlier when the best week is proven'),
        line('CPU workers', numBox(L, 'workers', 1, 32), 'parallel searches')
      ])));
  }

  /* ------------------------------------------------------------ the result */
  function weekGrid(meta, classes, secId) {
    var brk = breakMap(meta.periods, meta.breaks);
    var head = [h('th', { class: 'rowh' }, secId)];
    meta.periods.forEach(function (p) {
      head.push(h('th', {}, p.start, h('small', {}, p.end)));
      if (brk[p.n]) head.push(h('th', { class: 'brk' }));
    });
    var mine = classes.filter(function (c) { return c.section === secId; });
    var names_ = {};
    (meta.teachers || []).forEach(function (t) { names_[t.id] = t.name + ' (cluster ' + t.cluster + ')'; });
    var roomNames_ = {};
    (meta.rooms || []).forEach(function (r) { roomNames_[r.id] = r.number; });
    var body = meta.days.map(function (d) {
      var tr = [h('th', { class: 'rowh' }, d.id)], skip = 0;
      meta.periods.forEach(function (p) {
        if (skip) skip--;
        else {
          var c = mine.find(function (x) { return x.day === d.id && x.periods[0] === p.n; });
          if (c) {
            var who = (c.teachers || []).join(', ');
            var where = (c.rooms || []).map(function (r) { return roomNames_[r] || r; }).join(', ');
            var names = (c.teachers || []).map(function (t) { return names_[t] ? t + ' = ' + names_[t] : t; }).join(', ');
            tr.push(h('td', { class: 'cell ' + TYPE_CLASS[c.type], colspan: c.periods.length, title: c.name + ' · ' + TYPE_NAMES[c.type] + ' ' + c.start + '–' + c.end + (where ? '\nRoom ' + where : '') + (names ? '\n' + names : '') + (c.locked ? ' · locked' : '') },
              h('b', {}, c.label), where ? h('small', { class: 'room' }, where) : null, who ? h('small', {}, who) : null, c.locked ? h('small', {}, 'locked') : null));
            skip = c.periods.length - 1;
          } else tr.push(h('td', { class: 'cell none' }));
        }
        if (brk[p.n]) tr.push(h('td', { class: 'brk' }));
      });
      return h('tr', {}, tr);
    });
    return h('div', { class: 'scroll' }, h('table', { class: 'wk' }, h('thead', {}, h('tr', {}, head)), h('tbody', {}, body)));
  }

  function partResult() {
    if (!result) return UI.panel('No timetable yet', 'Fill in the settings, then press "Generate new timetable".');
    var M = result.meta, s = M.solver;
    var clusters = Object.keys(M.clusters).sort();
    if (pick.cluster !== 'ALL' && clusters.indexOf(pick.cluster) < 0) pick.cluster = 'ALL';
    var inCluster = M.sections.filter(function (x) { return pick.cluster === 'ALL' || x.cluster === pick.cluster; })
      .sort(function (a, b) { return UI.byText(a.id, b.id); });
    if (pick.section !== 'ALL' && !inCluster.some(function (x) { return x.id === pick.section; })) pick.section = inCluster.length ? inCluster[0].id : 'ALL';
    var shown = pick.section === 'ALL' ? inCluster : inCluster.filter(function (x) { return x.id === pick.section; });
    var failed = M.checks.filter(function (c) { return !c.ok; });
    var stat = M.stats;
    var files = [['xlsx', 'Excel (one sheet per section)'], ['csv', 'CSV'], ['json', 'JSON'], ['html', 'Viewer page']];
    if (status && status.hasPdf) files.push(['pdf', 'Rules and algorithm PDF']);
    var stale = dirty() ? 'You have unsaved changes that are not in this timetable yet.'
      : (status && status.configTime && status.resultTime && status.configTime > status.resultTime + 1000
        ? 'The settings were changed after this timetable was made.' : null);
    return h('div', {},
      stale ? h('div', { class: 'box warn', role: 'status' }, h('p', {}, stale + ' Press "Generate new timetable" or "Repair last timetable" to update it.')) : null,
      publishPanel(M, failed, stale),
      UI.panel('Result', 'Generated ' + M.generated + ' · ' + M.sections.length + ' sections · ' + stat.classes + ' classes',
        h('p', {}, UI_pill(s.status === 'OPTIMAL' ? 'ok' : (s.status === 'FEASIBLE' ? 'warn' : 'busy'), s.status), ' ',
          s.status === 'OPTIMAL' ? 'This is the best possible week under these rules' : (s.status === 'FEASIBLE' ? 'A valid week; the time limit ended before the best one was proven' : ''),
          ' · ' + s.seconds + ' s · ' + s.objective + ' points (best possible ' + s.best_bound + ')'),
        h('p', {}, failed.length ? UI_pill('busy', failed.length + ' rule(s) broken') : UI_pill('ok', 'All ' + M.checks.length + ' hard rules OK'), ' ',
          'Free periods between classes: ' + stat.free_periods_between_classes + ' · Saturday periods: ' + stat.periods_on_saturday +
          ' · before 11:15: ' + stat.periods_before_11_15 + ' · last period: ' + stat.periods_after_16_45 + ' · most sections in labs at once: ' + stat.max_sections_in_labs_at_once +
          (stat.rooms_used != null ? ' · rooms used: ' + stat.rooms_used + ' · most classrooms for one section: ' + stat.most_classrooms_for_one_section : '')),
        (M.kept_clusters || []).length ? h('p', { class: 'muted' }, 'Kept from the last timetable: cluster ' + M.kept_clusters.join(', ') +
          ' (not ticked in this run). Their classes are unchanged, and their teachers and rooms were kept free for the clusters generated now.') : null,
        h('p', { class: 'muted' }, (M.busy_from || []).length
          ? 'Kept free: the teachers and rooms of ' + M.busy_from.join(', ') + ' (' + M.academic_year + ', published), so this semester never clashes with them.'
          : 'No other semester of ' + (M.academic_year || 'this year') + ' was published when this timetable was made, so nothing else had to be kept free.'),
        failed.length ? h('ul', {}, failed.map(function (c) { return h('li', {}, c.rule + ': ' + c.problems.join('; ')); })) : null,
        h('div', { class: 'downloads' }, h('span', { class: 'muted' }, 'Download:'), files.map(function (f) {
          return h('a', { class: 'pill kind dl', href: api.generator.downloadUrl(sem, f[0]), download: '' }, f[1]);
        }), h('button', { type: 'button', class: 'btn small', disabled: !!busy || !allowed(), onclick: buildReport }, busy === 'report' ? 'Building PDF…' : (status && status.hasPdf ? 'Rebuild PDF' : 'Build PDF')))),
      h('div', { class: 'filters' },
        UI.field('Cluster', UI.select('g-cluster', [['ALL', 'All clusters']].concat(clusters.map(function (c) { return [c, 'Cluster ' + c]; })), pick.cluster, function (v) { pick.cluster = v; pick.section = ''; redraw(); })),
        UI.field('Section', UI.select('g-section', [['ALL', pick.cluster === 'ALL' ? 'All sections' : 'All sections of the cluster']].concat(inCluster.map(function (x) { return [x.id, x.id + ' (' + x.cluster_code + ')']; })), pick.section, function (v) { pick.section = v; redraw(); }))),
      h('div', { class: 'legend' }, ['L', 'T', 'P', 'E', 'A'].map(function (t) { return h('span', {}, h('i', { class: TYPE_CLASS[t] }), TYPE_NAMES[t]); })),
      shown.map(function (x) { return UI.panel('Section ' + x.id, 'Cluster ' + x.cluster + ' · ' + x.cluster_code, weekGrid(M, result.classes, x.id)); }),
      (M.teachers || []).length ? h('details', { class: 'panel' }, h('summary', {}, 'Teachers (' + M.teachers.filter(function (t) { return t.periods; }).length + ' with classes)'),
        rows(['Id', 'Name', 'Cluster', 'Periods a week', 'Teaches'], M.teachers.filter(function (t) { return pick.cluster === 'ALL' || t.cluster === pick.cluster || t.teaches.some(function (s) { return inCluster.some(function (x) { return s.indexOf(x.id + ' ') === 0; }); }); })
          .map(function (t) { return [h('b', {}, t.id), t.name, t.cluster, String(t.periods), h('small', {}, t.teaches.join(', ') || '—')]; }))) : null,
      lastLog ? h('details', { class: 'panel log' }, h('summary', {}, 'What the generator printed'), h('pre', {}, lastLog)) : null);
  }
  function UI_pill(kind, text) { return h('span', { class: 'pill ' + kind }, text); }

  /* ------------------------------------------------------------ talking to the server */
  function allowed() { return status && status.allowed; }
  function tick() {
    var el = document.getElementById('g-timer');
    if (el) el.textContent = Math.round((Date.now() - busyStart) / 1000) + ' s';
  }
  function startBusy(kind) {
    busy = kind; busyStart = Date.now(); message = null;
    clearInterval(timer); timer = setInterval(tick, 1000);
    redraw();
  }
  function endBusy() { busy = null; clearInterval(timer); }
  function fail(err) {
    endBusy();
    message = { ok: false, text: err.message, details: err.details, part: currentPart };
    redraw();
  }
  function saveSettings() {
    startBusy('save');
    api.generator.saveConfig(sem, toConfig(F)).then(function (r) {
      endBusy(); setSaved(r.config);
      message = { ok: true, text: 'Settings of ' + semLabel(sem) + ' saved.', part: currentPart };
      redraw();
    }).catch(fail);
  }
  function generate(mode) {
    startBusy(mode);
    api.generator.run(sem, mode, toConfig(F)).then(function (r) {
      lastLog = r.log || '';
      return Promise.all([api.generator.config(sem), r.written ? api.generator.result(sem) : result, api.generator.status(sem)]).then(function (x) {
        endBusy(); setSaved(x[0]); result = x[1]; status = x[2];
        var line = (lastLog.match(/Solver: .*/) || [''])[0];
        if (r.ok) message = { ok: true, text: (mode === 'repair' ? 'Timetable repaired' : 'New timetable generated') + ' in ' + r.seconds + ' s. ' + line + ((lastLog.match(/classes moved since last timetable: \d+/) || [''])[0] ? ' · ' + lastLog.match(/classes moved since last timetable: \d+/)[0] : '') };
        else message = { ok: false, text: r.written ? 'A timetable was made, but some rules are broken. See the result.' : 'No timetable could be made with these settings.', details: lastLog.split('\n').filter(function (l) { return /FAIL|No timetable|needs|cannot|Lock|not a working|does not exist|Error/i.test(l); }).slice(0, 12) };
        message.part = r.written ? 'result' : currentPart;
        UI.go('generate', { s: sem, p: message.part });
      });
    }).catch(fail);
  }
  function buildReport() {
    startBusy('report');
    api.generator.report(sem).then(function (r) {
      lastLog = r.log || lastLog;
      return api.generator.status(sem).then(function (s) {
        endBusy(); status = s;
        message = r.ok ? { ok: true, text: 'PDF built. Use the "Rules and algorithm PDF" link to download it.', part: currentPart }
          : { ok: false, text: 'The PDF could not be built.', details: (r.log || '').split('\n').slice(-5), part: currentPart };
        redraw();
      });
    }).catch(fail);
  }
  function reset() { setSaved(JSON.parse(savedText)); message = null; redraw(); }

  /* ------------------------------------------------------------ the tab */
  var currentPart = 'sections';
  function actionBar() {
    var running = busy === 'fresh' || busy === 'repair';
    var limit = F.limits && F.limits.time_limit_seconds;
    var off = !!busy || !allowed();
    return h('div', { class: 'filters genbar' },
      h('button', { type: 'button', class: 'btn primary', disabled: off, onclick: function () { generate('fresh'); } }, busy === 'fresh' ? 'Generating…' : 'Generate new timetable'),
      h('button', { type: 'button', class: 'btn', disabled: off || !(status && status.hasResult), title: 'Keep the last timetable and move as few classes as possible', onclick: function () { generate('repair'); } }, busy === 'repair' ? 'Repairing…' : 'Repair last timetable'),
      h('button', { type: 'button', class: 'btn', disabled: off || !dirty(), onclick: saveSettings }, busy === 'save' ? 'Saving…' : 'Save settings'),
      h('button', { type: 'button', class: 'btn', disabled: !!busy || !dirty(), onclick: reset }, 'Undo changes'),
      h('span', { id: 'g-dirty', class: 'pill ' + (dirty() ? 'warn' : 'ok') }, dirty() ? 'Unsaved changes' : 'All changes saved'),
      running ? h('span', { class: 'muted' }, 'Working on it: ', h('b', { id: 'g-timer' }, Math.round((Date.now() - busyStart) / 1000) + ' s'), ' (at most about ' + limit + ' s)') : null);
  }

  function view(p) {
    UI = window.TT_UI; api = window.TT_API; h = UI.h;
    if (api.mode !== 'api' || !api.generator) {
      return h('div', { class: 'box err', role: 'alert' }, h('p', {}, 'Generating a timetable needs the server. Start start_timetable_finder.bat and open http://localhost:3100.'));
    }
    currentPart = PARTS.some(function (x) { return x[0] === p.p; }) ? p.p : (currentPart || 'sections');
    if (message && message.part !== currentPart) message = null;
    if (p.s && p.s !== sem) { sem = p.s; F = null; result = null; status = null; }
    // a newer drawing (for example after switching semester) may start before this one ends: then this one
    // must not put its semester's data back, so every step checks that the semester is still the same
    var mine = sem, STALE = {};
    function still() { if (sem !== mine) throw STALE; }
    return api.generator.semesters().then(function (list) {
      still();
      sems = list;
      if (!sems.some(function (x) { return x.key === sem; })) { sem = mine = ''; F = null; result = null; }
      return api.generator.status(sem);
    }).then(function (st) {
      still();
      status = st; sem = mine = st.sem;
      return Promise.all([F ? null : api.generator.config(sem), !result && status.hasResult ? api.generator.result(sem) : null]);
    }).then(function (x) {
      still();
      if (x[0]) setSaved(x[0]);
      if (x[1]) result = x[1];
    }).then(function () {
      var nav = h('nav', { class: 'subtabs', 'aria-label': 'Settings' }, PARTS.map(function (x) {
        return h('a', { href: '#/generate?s=' + sem + '&p=' + x[0], 'aria-current': x[0] === currentPart ? 'page' : null }, x[1]);
      }));
      var top = null;
      if (message) {
        top = h('div', { class: 'box ' + (message.ok ? 'ok' : 'err'), role: 'status' }, h('p', {}, message.text),
          message.details && message.details.length ? h('ul', {}, message.details.map(function (d) { return h('li', {}, d); })) : null);
      }
      var body = { sections: partSections, courses: partCourses, fixed: partFixed, faculty: partFaculty, rooms: partRooms, locks: partLocks, schedule: partSchedule, rules: partRules, result: partResult }[currentPart]();
      return h('div', {},
        h('p', { class: 'editnote' }, 'Builds a clash-free week for every section of one semester with the CP-SAT solver: times, teachers from the faculty list and rooms. ' +
          'Do one semester at a time: generate it, check it, and publish it to the Timetable Finder. The next semester of the same academic year then keeps ' +
          'those teachers and rooms free. "Repair" keeps the last timetable and moves only what must move.' +
          (allowed() ? '' : ' Generating only works on the computer that runs the server.')),
        semesterBar(), actionBar(), top, nav, body);
    }).catch(function (err) {
      if (err === STALE) return h('div', {});   // a newer drawing shows the right semester
      throw err;
    });
  }

  window.TT_EXTRA_VIEWS = (window.TT_EXTRA_VIEWS || []).concat([{ key: 'generate', label: 'Generate timetable', view: view, standalone: true }]);
})();
