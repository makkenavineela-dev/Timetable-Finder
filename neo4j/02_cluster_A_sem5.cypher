// =====================================================================
// Cluster A, semester 5: 5A1 [5E], 5A2 [5F], 5A3 [5O], 5A4 [5P]
// Generated from data/cluster_A_sem5.txt by tools/build_cypher_from_text.py
// B.M.S. College of Engineering, Bangalore - 560019 - Department of Computer Science and Engineering
// September 2026 - December 2026, effective from 28/09/2026
//
// Run after 01_schema.cypher. All data files are loaded by:  cd backend  then  npm run load-data
//
// Block 0 is a clean-up. It deletes the classes, lab batches and allotments of the
// sections below, so that data loaded by an earlier version of this file cannot mix
// with this one. On an empty database it does nothing. Everything else uses MERGE
// and is safe to re-run.
//
// Decisions beyond what the sheets say:
//   - 5A1 PE on MON 13:05 has no room in the timetable.
//   - Room 'BSN-PG LAB': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5A1 PE on TUE 11:15 has no room in the timetable.
//   - Room 'LAB-SH': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5A1 PE on THU 11:15 has no room in the timetable.
//   - 5A2 PE on MON 13:05 has no room in the timetable.
//   - 5A2 PE on TUE 11:15 has no room in the timetable.
//   - 5A2 PE on THU 11:15 has no room in the timetable.
//   - 5A3 PE on MON 13:05 has no room in the timetable.
//   - 5A3 PE on TUE 11:15 has no room in the timetable.
//   - 5A3 PE on THU 11:15 has no room in the timetable.
//   - Room 'LAB1-2': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - Room 'CSBS-LAB': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5A4 PE on MON 13:05 has no room in the timetable.
//   - 5A4 PE on TUE 11:15 has no room in the timetable.
//   - 5A4: the Seminar / Workshop / Proctor Meet on WED is printed in the tea break (10:45-11:15), which is not a period, so it is left out.
//   - 5A4 PE on THU 11:15 has no room in the timetable.
//   - Copied by hand from the timetable; course codes and L-T-P are the same as cluster E.
//   - PE is an elective slot (no teacher), Mini Project is not timetabled, CC LAB is the lab of the AE course. EVS (1-0-0) has no session in the PDF, so it has no class yet.
//   - Faculty are identified by the initials printed in the timetable; a teacher with the same initials in another cluster is the same person. Where only initials are given, the name is the initials.
//   - Rooms: numbers such as 403 or PJ-106 are placed in block PJ on the floor of the first digit; named rooms (LAB-SH, ISE-SH, 2F LAB 4, PG-EI1, ...) are kept as written in block OTHER.
//   - Schedules: 5A1 follows A, 5A2 follows A, 5A3 follows A, 5A4 follows A. A: tea 10:45-11:15, lunch 14:00-14:55. B: tea 09:50-10:20, lunch 13:05-14:00. C: tea 09:50-10:20, lunch 14:00-14:55.
// =====================================================================


// ---------- 0. Clean-up of what this file replaces ----------

MATCH (cl:Class)-[:FOR_SECTION]->(s:Section)
WHERE s.id IN ['CSE-UG-2026-27-S5-5A1', 'CSE-UG-2026-27-S5-5A2', 'CSE-UG-2026-27-S5-5A3', 'CSE-UG-2026-27-S5-5A4']
DETACH DELETE cl;

MATCH (s:Section)-[:HAS_ALLOTMENT]->(a:Allotment)
WHERE s.id IN ['CSE-UG-2026-27-S5-5A1', 'CSE-UG-2026-27-S5-5A2', 'CSE-UG-2026-27-S5-5A3', 'CSE-UG-2026-27-S5-5A4']
OPTIONAL MATCH (a)-[:HAS_BATCH]->(b:Batch)
DETACH DELETE b, a;


// ---------- 1. College > Department > Program > Year > Semester > Cluster ----------

MERGE (col:College {id:'BMSCE'})
  SET col.name = 'B.M.S. College of Engineering', col.city = 'Bengaluru'
MERGE (d:Department {id:'CSE'})
  SET d.name = 'Computer Science and Engineering'
MERGE (col)-[:HAS_DEPARTMENT]->(d)
MERGE (p:Program {id:'CSE-UG'})
  SET p.name = 'UG', p.degree = 'B.E.'
MERGE (d)-[:OFFERS]->(p)
MERGE (ay:AcademicYear {id:'CSE-UG-2026-27'})
  SET ay.year = '2026-27'
MERGE (p)-[:HAS_ACADEMIC_YEAR]->(ay)
MERGE (sem:Semester {id:'CSE-UG-2026-27-S5'})
  SET sem.number = 5, sem.term = 'ODD'
MERGE (ay)-[:HAS_SEMESTER]->(sem)
MERGE (fc:FacultyCluster {id:'CSE-A'})
  SET fc.name = 'A'
MERGE (d)-[:HAS_FACULTY_CLUSTER]->(fc);


// ---------- 2. Sections, and the bell schedule (time grid) they follow ----------

MATCH (sem:Semester {id:'CSE-UG-2026-27-S5'}), (fc:FacultyCluster {id:'CSE-A'})
UNWIND [['CSE-UG-2026-27-S5-5A1', '5A1', '5E', 'A'], ['CSE-UG-2026-27-S5-5A2', '5A2', '5F', 'A'], ['CSE-UG-2026-27-S5-5A3', '5A3', '5O', 'A'], ['CSE-UG-2026-27-S5-5A4', '5A4', '5P', 'A']] AS s
MATCH (g:TimeGrid {id: s[3]})
MERGE (sec:Section {id: s[0]})
  SET sec.name = s[1], sec.code = s[2], sec.wef = date('2026-09-28')
MERGE (sem)-[:HAS_SECTION]->(sec)
MERGE (fc)-[:HAS_SECTION]->(sec)
WITH sec, g
OPTIONAL MATCH (sec)-[old:FOLLOWS]->(other:TimeGrid) WHERE other <> g
DELETE old
WITH DISTINCT sec, g
MERGE (sec)-[:FOLLOWS]->(g);


// ---------- 3. Blocks, floors and rooms ----------
// Rooms that already exist keep their ids, so every file links to the same rooms.

MATCH (col:College {id:'BMSCE'})
UNWIND [['OTHER', 'Location not given'], ['PJ', 'PJ']] AS b
MERGE (bl:Building {id: b[0]})
  SET bl.name = b[1]
MERGE (col)-[:HAS_BUILDING]->(bl);

UNWIND [['PJ', 'PJ-F4', 4, 'PJ-404', '404', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-BSN-PG-LAB', 'BSN-PG LAB', 'LAB'], ['PJ', 'PJ-F1', 1, 'PJ-106', '106', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB-SH', 'LAB-SH', 'LAB'], ['PJ', 'PJ-F4', 4, 'PJ-405', '405', 'CLASSROOM'], ['PJ', 'PJ-F4', 4, 'PJ-403', '403', 'CLASSROOM'], ['PJ', 'PJ-F5', 5, 'PJ-LAB504', 'LAB 504', 'LAB'], ['PJ', 'PJ-F4', 4, 'PJ-LAB402', 'LAB 402', 'LAB'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB1-2', 'LAB1-2', 'LAB'], ['OTHER', 'OTHER-F0', 0, 'OTHER-CSBS-LAB', 'CSBS-LAB', 'LAB'], ['PJ', 'PJ-F5', 5, 'PJ-LAB502', 'LAB 502', 'LAB'], ['PJ', 'PJ-F6', 6, 'PJ-607', '607', 'CLASSROOM'], ['PJ', 'PJ-F1', 1, 'PJ-104', '104', 'CLASSROOM']] AS r
MATCH (bl:Building {id: r[0]})
MERGE (fl:Floor {id: r[1]})
  SET fl.number = r[2]
MERGE (bl)-[:HAS_FLOOR]->(fl)
MERGE (room:Room {id: r[3]})
  SET room.number = r[4], room.type = r[5]
MERGE (fl)-[:HAS_ROOM]->(room);


// ---------- 4. Courses with their L-T-P ----------

MATCH (sem:Semester {id:'CSE-UG-2026-27-S5'})
UNWIND [['23CS5PCOOM', 'Object Oriented Modelling', 'OOM', 'PC', '2-0-1', 'REGULAR'], ['23CS5PCDEV', 'Data Exploration and Visualization', 'DEV', 'PC', '2-1-0', 'REGULAR'], ['23CS5PCAIN', 'Artificial Intelligence', 'AI', 'PC', '3-0-1', 'REGULAR'], ['23CS5PCCON', 'Computer Networks', 'CN', 'PC', '3-0-1', 'REGULAR'], ['23CV5HSEVS', 'Environmental Studies', 'EVS', 'HS', '1-0-0', 'REGULAR'], ['23CS5BSBIS', 'Bio Inspired Systems', 'BIS', 'BS', '0-0-1', 'REGULAR'], ['23CS5SPEXXX', 'Professional Elective', 'PE', 'PE', '3-0-0', 'ELECTIVE_SLOT'], ['23CS5SAEXXX', 'Ability Enhancement Course', 'CC', 'AE', '0-0-1', 'REGULAR'], ['23CS5PWMIP', 'Mini Project', 'MIP', 'PW', '0-0-1', 'NONE']] AS c
WITH sem, c, [x IN split(c[4], '-') | toInteger(x)] AS ltp
MERGE (course:Course {code: c[0]})
  SET course.name = c[1], course.short = c[2], course.category = c[3], course.LTP = c[4],
      course.credits = ltp[0] + ltp[1] + ltp[2], course.scheduling = c[5]
MERGE (sem)-[:HAS_COURSE]->(course);

UNWIND [['23CS5PCOOM', '2-0-1'], ['23CS5PCDEV', '2-1-0'], ['23CS5PCAIN', '3-0-1'], ['23CS5PCCON', '3-0-1'], ['23CV5HSEVS', '1-0-0'], ['23CS5BSBIS', '0-0-1'], ['23CS5SPEXXX', '3-0-0'], ['23CS5SAEXXX', '0-0-1'], ['23CS5PWMIP', '0-0-1']] AS c
MATCH (course:Course {code: c[0]})
WITH course, [x IN split(c[1], '-') | toInteger(x)] AS ltp
UNWIND [['L', ltp[0]], ['T', ltp[1]], ['P', ltp[2]]] AS part
WITH course, part WHERE part[1] > 0
MATCH (l:LTP {code: part[0]})
MERGE (course)-[r:HAS_LTP]->(l)
  SET r.credits = part[1], r.periodsPerWeek = part[1] * l.periodsPerCredit,
      r.classesPerWeek = part[1] * l.periodsPerCredit / l.periodsPerClass;


// ---------- 5. Faculty (initials only where the file gives no name) ----------

UNWIND [['CSE-SSD', 'SSD', 'Prof. Sonika Sharma D', 'CSE', true], ['CSE-VBM', 'VBM', 'Prof. Vikranth B M', 'CSE', true], ['CSE-UV', 'UV', 'Dr. Umadevi V', 'CSE', true], ['CSE-NV', 'NV', 'Dr. Nandhini Vineeth', 'CSE', true], ['CSE-SAK', 'SAK', 'Prof. Sandhya A Kulkarni', 'CSE', true], ['CSE-PA', 'PA', 'Prof. Pooja Ahuja S', 'CSE', true], ['CSE-AIS', 'AIS', null, 'CSE', true], ['CSE-RMS', 'RMS', 'Prof. Rachana M S', 'CSE', true], ['CSE-AG', 'AG', null, 'CSE', true], ['CSE-RK', 'RK', null, 'CSE', true], ['CSE-DPS', 'DPS', 'Prof. Deepika S', 'CSE', true], ['CSE-RKM', 'RKM', 'Prof. Ramya K M', 'CSE', true], ['CSE-KBK', 'KBK', null, 'CSE', true], ['CSE-ANP', 'ANP', null, 'CSE', true], ['CSE-PS', 'PS', null, 'CSE', true], ['CSE-CSR', 'CSR', null, 'CSE', true], ['CSE-HS', 'HS', 'Dr. Shashikala', 'CSE', true], ['CSE-RSH', 'RSH', 'Prof. Rashmi H', 'CSE', true], ['CSE-GAN', 'GAN', null, 'CSE', true], ['CSE-AP', 'AP', 'Prof. Amith Pradhan', 'CSE', true], ['CSE-PN', 'PN', 'Prof. Praveen N', 'CSE', true], ['CSE-BJ', 'BJ', null, 'CSE', true], ['CSE-MS', 'MS', null, 'CSE', true], ['CSE-DK', 'DK', null, 'CSE', true], ['CSE-APS', 'APS', null, 'CSE', true], ['CSE-RZ', 'RZ', 'Prof. Rezni', 'CSE', true], ['CSE-SAH', 'SAH', null, 'CSE', true], ['CSE-SRN', 'SRN', null, 'CSE', true], ['CSE-KOS', 'KOS', null, 'CSE', true]] AS f
MATCH (d:Department {id: f[3]})
MERGE (fac:Faculty {id: f[0]})
  SET fac.initials = f[1], fac.name = coalesce(f[2], fac.name, f[1])
MERGE (fac)-[:WORKS_IN]->(d)
WITH fac, f WHERE f[4]
MATCH (fc:FacultyCluster {id:'CSE-A'})
MERGE (fc)-[:HAS_FACULTY]->(fac);


// ---------- 6. Allotments: every course of the semester given to every section, with its teacher ----------

UNWIND [{id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5PCOOM', teacher: 'CSE-SSD'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5PCDEV', teacher: 'CSE-VBM'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5PCAIN', teacher: 'CSE-UV'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5PCCON', teacher: 'CSE-NV'}, {id: 'CSE-UG-2026-27-S5-5A1-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5A1', course: '23CV5HSEVS', teacher: 'CSE-SSD'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5BSBIS', teacher: 'CSE-SAK'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5A1', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5PCOOM', teacher: 'CSE-SSD'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5PCDEV', teacher: 'CSE-VBM'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5PCAIN', teacher: 'CSE-PA'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5PCCON', teacher: 'CSE-HS'}, {id: 'CSE-UG-2026-27-S5-5A2-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5A2', course: '23CV5HSEVS', teacher: 'CSE-RSH'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5BSBIS', teacher: 'CSE-PA'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5A2', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5PCOOM', teacher: 'CSE-DPS'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5PCDEV', teacher: 'CSE-AP'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5PCAIN', teacher: 'CSE-RSH'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5PCCON', teacher: 'CSE-RKM'}, {id: 'CSE-UG-2026-27-S5-5A3-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5A3', course: '23CV5HSEVS', teacher: 'CSE-RZ'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5BSBIS', teacher: 'CSE-PN'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5A3', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5PCOOM', teacher: 'CSE-DPS'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5PCDEV', teacher: 'CSE-RMS'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5PCAIN', teacher: 'CSE-RSH'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5PCCON', teacher: 'CSE-RKM'}, {id: 'CSE-UG-2026-27-S5-5A4-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5A4', course: '23CV5HSEVS', teacher: 'CSE-PA'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5BSBIS', teacher: 'CSE-RSH'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5A4', course: '23CS5PWMIP', teacher: null}] AS x
MATCH (sec:Section {id: x.section}), (c:Course {code: x.course})
MERGE (a:Allotment {id: x.id})
MERGE (sec)-[:HAS_ALLOTMENT]->(a)
MERGE (a)-[:OF_COURSE]->(c)
WITH a, x
OPTIONAL MATCH (f:Faculty {id: x.teacher})
FOREACH (_ IN CASE WHEN f IS NULL THEN [] ELSE [1] END |
  MERGE (f)-[r:TEACHES]->(a)
    SET r.role = 'COURSE_TEACHER');


// ---------- 7. Lab batches and the faculty of each batch ----------

UNWIND [{id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', name: 'B1', faculty: 'CSE-PA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', name: 'B2', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', name: 'B3', faculty: 'CSE-RMS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', name: 'B4', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', name: 'B1', faculty: 'CSE-SSD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', name: 'B2', faculty: 'CSE-RK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', name: 'B3', faculty: 'CSE-RK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', name: 'B4', faculty: 'CSE-DPS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', name: 'B1', faculty: 'CSE-RKM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', name: 'B2', faculty: 'CSE-RK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', name: 'B3', faculty: 'CSE-KBK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', name: 'B4', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX', name: 'B1', faculty: 'CSE-PS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX', name: 'B2', faculty: 'CSE-CSR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS', name: 'B1', faculty: 'CSE-SAK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS', name: 'B2', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS', name: 'B3', faculty: 'CSE-RMS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS', name: 'B4', faculty: 'CSE-DPS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', name: 'B1', faculty: 'CSE-PA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', name: 'B2', faculty: 'CSE-CSR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', name: 'B3', faculty: 'CSE-GAN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', name: 'B4', faculty: 'CSE-AP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', name: 'B1', faculty: 'CSE-HS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', name: 'B2', faculty: 'CSE-PN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', name: 'B3', faculty: 'CSE-RKM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', name: 'B4', faculty: 'CSE-BJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX', name: 'B1', faculty: 'CSE-MS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX', name: 'B2', faculty: 'CSE-AP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', name: 'B1', faculty: 'CSE-SSD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', name: 'B2', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', name: 'B3', faculty: 'CSE-DPS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', name: 'B4', faculty: 'CSE-DK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS', name: 'B1', faculty: 'CSE-RMS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS', name: 'B2', faculty: 'CSE-APS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS', name: 'B3', faculty: 'CSE-GAN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS', name: 'B4', faculty: 'CSE-PA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX', name: 'B1', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX', name: 'B2', faculty: 'CSE-SAH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', name: 'B1', faculty: 'CSE-RSH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', name: 'B2', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', name: 'B3', faculty: 'CSE-GAN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', name: 'B4', faculty: 'CSE-AP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', name: 'B1', faculty: 'CSE-DPS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', name: 'B2', faculty: 'CSE-GAN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', name: 'B3', faculty: 'CSE-PA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', name: 'B4', faculty: 'CSE-SSD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', name: 'B1', faculty: 'CSE-RKM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', name: 'B2', faculty: 'CSE-PN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', name: 'B3', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', name: 'B4', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS', name: 'B1', faculty: 'CSE-GAN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS', name: 'B2', faculty: 'CSE-PN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS', name: 'B3', faculty: 'CSE-GAN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS', name: 'B4', faculty: 'CSE-APS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', name: 'B1', faculty: 'CSE-RKM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', name: 'B2', faculty: 'CSE-APS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', name: 'B3', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', name: 'B4', faculty: 'CSE-DPS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS', name: 'B1', faculty: 'CSE-RSH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS', name: 'B2', faculty: 'CSE-KBK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS', name: 'B3', faculty: 'CSE-APS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS', name: 'B4', faculty: 'CSE-PN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX', name: 'B1', faculty: 'CSE-SSD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX', name: 'B2', faculty: 'CSE-ANP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', name: 'B1', faculty: 'CSE-DPS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', name: 'B2', faculty: 'CSE-DPS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', name: 'B3', faculty: 'CSE-SRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', name: 'B4', faculty: 'CSE-RK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', name: 'B1', faculty: 'CSE-RSH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', name: 'B2', faculty: 'CSE-APS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', name: 'B3', faculty: 'CSE-KOS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', name: 'B4', faculty: 'CSE-KOS', type: 'LAB'}] AS x
MATCH (a:Allotment {id: x.allot}), (f:Faculty {id: x.faculty})
MERGE (b:Batch {id: x.id})
  SET b.name = x.name, b.type = x.type
MERGE (a)-[:HAS_BATCH]->(b)
MERGE (b)-[:ASSIGNED_TO]->(f);


// ---------- 8. Classes: lectures, tutorials, labs, elective slots and activities ----------
// type: L lecture, T tutorial, P lab, A activity. Periods are of the time grid each section follows.
// A lab is taken by every batch with its own faculty.


// 5A1 [5E] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-L-MON-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', type: 'L', slots: ['MON-P5'], rooms: ['PJ-404'], faculty: ['CSE-NV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-P-MON-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['OTHER-BSN-PG-LAB'], faculty: ['CSE-PA', 'CSE-AIS', 'CSE-RMS', 'CSE-AG'], batches: ['CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-L-TUE-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-106'], faculty: ['CSE-UV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-L-TUE-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-106'], faculty: ['CSE-NV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-P-TUE-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-SSD', 'CSE-RK', 'CSE-DPS'], batches: ['CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCDEV-L-WED-P4', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCDEV', type: 'L', slots: ['WED-P4'], rooms: ['PJ-405'], faculty: ['CSE-VBM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-L-WED-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', type: 'L', slots: ['WED-P5'], rooms: ['PJ-405'], faculty: ['CSE-NV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-L-WED-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', type: 'L', slots: ['WED-P6'], rooms: ['PJ-405'], faculty: ['CSE-UV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-P-WED-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCCON', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-RKM', 'CSE-RK', 'CSE-KBK', 'CSE-ANP'], batches: ['CSE-UG-2026-27-S5-5A1-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5A1-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-A-THU-P5', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5A1', allot: null, type: 'A', slots: ['THU-P5'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-L-THU-P6', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', type: 'L', slots: ['THU-P6'], rooms: ['PJ-106'], faculty: ['CSE-SSD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCDEV-T-THU-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCDEV', type: 'T', slots: ['THU-P7', 'THU-P8'], rooms: ['PJ-403'], faculty: ['CSE-VBM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCDEV-L-FRI-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCDEV', type: 'L', slots: ['FRI-P5'], rooms: ['PJ-403'], faculty: ['CSE-VBM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN-L-FRI-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCAIN', type: 'L', slots: ['FRI-P6'], rooms: ['PJ-403'], faculty: ['CSE-UV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX-P-FRI-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX', type: 'P', slots: ['FRI-P7', 'FRI-P8'], rooms: ['PJ-LAB504'], faculty: ['CSE-PS', 'CSE-CSR'], batches: ['CSE-UG-2026-27-S5-5A1-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5A1-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM-L-SAT-P3', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5PCOOM', type: 'L', slots: ['SAT-P3'], rooms: ['PJ-404'], faculty: ['CSE-SSD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-P-SAT-P4', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5A1', allot: 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS', type: 'P', slots: ['SAT-P4', 'SAT-P5'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-SAK', 'CSE-ANP', 'CSE-RMS', 'CSE-DPS'], batches: ['CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5A1-23CS5BSBIS-B4']}
] AS x
MATCH (sec:Section {id: x.section}), (lt:LTP {code: x.type})
MERGE (cl:Class {id: x.id})
  SET cl.name = x.name
MERGE (cl)-[:OF_TYPE]->(lt)
MERGE (cl)-[:FOR_SECTION]->(sec)
WITH x, cl
OPTIONAL MATCH (a:Allotment {id: x.allot})
FOREACH (_ IN CASE WHEN a IS NULL THEN [] ELSE [1] END | MERGE (a)-[:HAS_CLASS]->(cl))
WITH x, cl
CALL (x, cl) { UNWIND x.slots AS s MATCH (t:TimeSlot {id: s}) MERGE (cl)-[:AT_TIME]->(t) }
CALL (x, cl) { UNWIND x.rooms AS r MATCH (rm:Room {id: r}) MERGE (cl)-[:IN_ROOM]->(rm) }
CALL (x, cl) { UNWIND x.faculty AS f MATCH (fa:Faculty {id: f}) MERGE (cl)-[:TAUGHT_BY]->(fa) }
CALL (x, cl) { UNWIND x.batches AS b MATCH (bt:Batch {id: b}) MERGE (cl)-[:FOR_BATCH]->(bt) };


// 5A2 [5F] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5A2-A-MON-P4', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5A2', allot: null, type: 'A', slots: ['MON-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-L-MON-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', type: 'L', slots: ['MON-P5'], rooms: ['PJ-106'], faculty: ['CSE-PA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCDEV-T-MON-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCDEV', type: 'T', slots: ['MON-P7', 'MON-P8'], rooms: ['PJ-405'], faculty: ['CSE-VBM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCDEV-L-TUE-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCDEV', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-403'], faculty: ['CSE-VBM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-L-TUE-P6', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-403'], faculty: ['CSE-SSD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-P-TUE-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['PJ-LAB504'], faculty: ['CSE-PA', 'CSE-CSR', 'CSE-GAN', 'CSE-AP'], batches: ['CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-P-WED-P5', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', type: 'P', slots: ['WED-P5', 'WED-P6'], rooms: ['PJ-LAB402'], faculty: ['CSE-HS', 'CSE-PN', 'CSE-RKM', 'CSE-BJ'], batches: ['CSE-UG-2026-27-S5-5A2-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-L-WED-P7', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', type: 'L', slots: ['WED-P7'], rooms: ['PJ-404'], faculty: ['CSE-SSD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-L-WED-P8', name: 'AI', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', type: 'L', slots: ['WED-P8'], rooms: ['PJ-404'], faculty: ['CSE-PA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCDEV-L-THU-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCDEV', type: 'L', slots: ['THU-P5'], rooms: ['PJ-404'], faculty: ['CSE-VBM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-L-THU-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', type: 'L', slots: ['THU-P6'], rooms: ['PJ-404'], faculty: ['CSE-HS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX-P-THU-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['PJ-LAB504'], faculty: ['CSE-MS', 'CSE-AP'], batches: ['CSE-UG-2026-27-S5-5A2-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5A2-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-P-FRI-P5', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM', type: 'P', slots: ['FRI-P5', 'FRI-P6'], rooms: ['PJ-LAB402'], faculty: ['CSE-SSD', 'CSE-ANP', 'CSE-DPS', 'CSE-DK'], batches: ['CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5A2-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-L-FRI-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', type: 'L', slots: ['FRI-P7'], rooms: ['PJ-403'], faculty: ['CSE-HS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN-L-FRI-P8', name: 'AI', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCAIN', type: 'L', slots: ['FRI-P8'], rooms: ['PJ-403'], faculty: ['CSE-PA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON-L-SAT-P3', name: 'CN', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5PCCON', type: 'L', slots: ['SAT-P3'], rooms: ['PJ-403'], faculty: ['CSE-HS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-P-SAT-P4', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5A2', allot: 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS', type: 'P', slots: ['SAT-P4', 'SAT-P5'], rooms: ['OTHER-BSN-PG-LAB'], faculty: ['CSE-RMS', 'CSE-APS', 'CSE-GAN', 'CSE-PA'], batches: ['CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5A2-23CS5BSBIS-B4']}
] AS x
MATCH (sec:Section {id: x.section}), (lt:LTP {code: x.type})
MERGE (cl:Class {id: x.id})
  SET cl.name = x.name
MERGE (cl)-[:OF_TYPE]->(lt)
MERGE (cl)-[:FOR_SECTION]->(sec)
WITH x, cl
OPTIONAL MATCH (a:Allotment {id: x.allot})
FOREACH (_ IN CASE WHEN a IS NULL THEN [] ELSE [1] END | MERGE (a)-[:HAS_CLASS]->(cl))
WITH x, cl
CALL (x, cl) { UNWIND x.slots AS s MATCH (t:TimeSlot {id: s}) MERGE (cl)-[:AT_TIME]->(t) }
CALL (x, cl) { UNWIND x.rooms AS r MATCH (rm:Room {id: r}) MERGE (cl)-[:IN_ROOM]->(rm) }
CALL (x, cl) { UNWIND x.faculty AS f MATCH (fa:Faculty {id: f}) MERGE (cl)-[:TAUGHT_BY]->(fa) }
CALL (x, cl) { UNWIND x.batches AS b MATCH (bt:Batch {id: b}) MERGE (cl)-[:FOR_BATCH]->(bt) };


// 5A3 [5O] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-L-MON-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', type: 'L', slots: ['MON-P5'], rooms: ['PJ-403'], faculty: ['CSE-RSH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX-P-MON-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-ANP', 'CSE-SAH'], batches: ['CSE-UG-2026-27-S5-5A3-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5A3-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCDEV-T-TUE-P5', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCDEV', type: 'T', slots: ['TUE-P5', 'TUE-P6'], rooms: ['PJ-405'], faculty: ['CSE-AP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-L-TUE-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', type: 'L', slots: ['TUE-P7'], rooms: ['PJ-405'], faculty: ['CSE-RKM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-L-WED-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', type: 'L', slots: ['WED-P4'], rooms: ['PJ-403'], faculty: ['CSE-DPS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-L-WED-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', type: 'L', slots: ['WED-P5'], rooms: ['PJ-403'], faculty: ['CSE-DPS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-L-WED-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', type: 'L', slots: ['WED-P6'], rooms: ['PJ-403'], faculty: ['CSE-RSH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-P-WED-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['OTHER-BSN-PG-LAB'], faculty: ['CSE-RSH', 'CSE-AG', 'CSE-GAN', 'CSE-AP'], batches: ['CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-L-THU-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', type: 'L', slots: ['THU-P5'], rooms: ['PJ-403'], faculty: ['CSE-RKM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN-L-THU-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCAIN', type: 'L', slots: ['THU-P6'], rooms: ['PJ-403'], faculty: ['CSE-RSH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-P-THU-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-DPS', 'CSE-GAN', 'CSE-PA', 'CSE-SSD'], batches: ['CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5A3-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-L-FRI-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', type: 'L', slots: ['FRI-P4'], rooms: ['PJ-405'], faculty: ['CSE-RKM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCDEV-L-FRI-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCDEV', type: 'L', slots: ['FRI-P5'], rooms: ['PJ-405'], faculty: ['CSE-AP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-A-FRI-P6', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5A3', allot: null, type: 'A', slots: ['FRI-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-P-FRI-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCCON', type: 'P', slots: ['FRI-P7', 'FRI-P8'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-RKM', 'CSE-PN', 'CSE-ANP'], batches: ['CSE-UG-2026-27-S5-5A3-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5A3-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-P-SAT-P2', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS', type: 'P', slots: ['SAT-P2', 'SAT-P3'], rooms: ['OTHER-LAB1-2'], faculty: ['CSE-GAN', 'CSE-PN', 'CSE-APS'], batches: ['CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5A3-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5A3-23CS5PCDEV-L-SAT-P4', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A3', allot: 'CSE-UG-2026-27-S5-5A3-23CS5PCDEV', type: 'L', slots: ['SAT-P4'], rooms: ['PJ-403'], faculty: ['CSE-AP'], batches: []}
] AS x
MATCH (sec:Section {id: x.section}), (lt:LTP {code: x.type})
MERGE (cl:Class {id: x.id})
  SET cl.name = x.name
MERGE (cl)-[:OF_TYPE]->(lt)
MERGE (cl)-[:FOR_SECTION]->(sec)
WITH x, cl
OPTIONAL MATCH (a:Allotment {id: x.allot})
FOREACH (_ IN CASE WHEN a IS NULL THEN [] ELSE [1] END | MERGE (a)-[:HAS_CLASS]->(cl))
WITH x, cl
CALL (x, cl) { UNWIND x.slots AS s MATCH (t:TimeSlot {id: s}) MERGE (cl)-[:AT_TIME]->(t) }
CALL (x, cl) { UNWIND x.rooms AS r MATCH (rm:Room {id: r}) MERGE (cl)-[:IN_ROOM]->(rm) }
CALL (x, cl) { UNWIND x.faculty AS f MATCH (fa:Faculty {id: f}) MERGE (cl)-[:TAUGHT_BY]->(fa) }
CALL (x, cl) { UNWIND x.batches AS b MATCH (bt:Batch {id: b}) MERGE (cl)-[:FOR_BATCH]->(bt) };


// 5A4 [5P] - 19 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-P-MON-P4', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', type: 'P', slots: ['MON-P4', 'MON-P5'], rooms: ['OTHER-CSBS-LAB'], faculty: ['CSE-RKM', 'CSE-APS', 'CSE-ANP', 'CSE-DPS'], batches: ['CSE-UG-2026-27-S5-5A4-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-L-MON-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', type: 'L', slots: ['MON-P7'], rooms: ['PJ-404'], faculty: ['CSE-RSH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-L-MON-P8', name: 'CN', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', type: 'L', slots: ['MON-P8'], rooms: ['PJ-404'], faculty: ['CSE-RKM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-L-TUE-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-404'], faculty: ['CSE-RKM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCDEV-L-TUE-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCDEV', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-404'], faculty: ['CSE-RMS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-P-TUE-P7', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['PJ-LAB502'], faculty: ['CSE-RSH', 'CSE-KBK', 'CSE-APS', 'CSE-PN'], batches: ['CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5A4-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-L-WED-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', type: 'L', slots: ['WED-P4'], rooms: ['PJ-607'], faculty: ['CSE-RSH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX-P-WED-P5', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX', type: 'P', slots: ['WED-P5', 'WED-P6'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-SSD', 'CSE-ANP'], batches: ['CSE-UG-2026-27-S5-5A4-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5A4-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCDEV-T-WED-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCDEV', type: 'T', slots: ['WED-P7', 'WED-P8'], rooms: ['PJ-405'], faculty: ['CSE-RMS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-P-THU-P5', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', type: 'P', slots: ['THU-P5', 'THU-P6'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-DPS', 'CSE-SRN', 'CSE-RK'], batches: ['CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-L-THU-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', type: 'L', slots: ['THU-P7'], rooms: ['PJ-404'], faculty: ['CSE-RSH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON-L-THU-P8', name: 'CN', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCCON', type: 'L', slots: ['THU-P8'], rooms: ['PJ-404'], faculty: ['CSE-RKM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-L-FRI-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', type: 'L', slots: ['FRI-P4'], rooms: ['PJ-104'], faculty: ['CSE-DPS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-P-FRI-P5', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN', type: 'P', slots: ['FRI-P5', 'FRI-P6'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-RSH', 'CSE-APS', 'CSE-KOS'], batches: ['CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5A4-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCDEV-L-FRI-P7', name: 'DEV', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCDEV', type: 'L', slots: ['FRI-P7'], rooms: ['PJ-106'], faculty: ['CSE-RMS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM-L-FRI-P8', name: 'OOM', section: 'CSE-UG-2026-27-S5-5A4', allot: 'CSE-UG-2026-27-S5-5A4-23CS5PCOOM', type: 'L', slots: ['FRI-P8'], rooms: ['PJ-106'], faculty: ['CSE-DPS'], batches: []}
] AS x
MATCH (sec:Section {id: x.section}), (lt:LTP {code: x.type})
MERGE (cl:Class {id: x.id})
  SET cl.name = x.name
MERGE (cl)-[:OF_TYPE]->(lt)
MERGE (cl)-[:FOR_SECTION]->(sec)
WITH x, cl
OPTIONAL MATCH (a:Allotment {id: x.allot})
FOREACH (_ IN CASE WHEN a IS NULL THEN [] ELSE [1] END | MERGE (a)-[:HAS_CLASS]->(cl))
WITH x, cl
CALL (x, cl) { UNWIND x.slots AS s MATCH (t:TimeSlot {id: s}) MERGE (cl)-[:AT_TIME]->(t) }
CALL (x, cl) { UNWIND x.rooms AS r MATCH (rm:Room {id: r}) MERGE (cl)-[:IN_ROOM]->(rm) }
CALL (x, cl) { UNWIND x.faculty AS f MATCH (fa:Faculty {id: f}) MERGE (cl)-[:TAUGHT_BY]->(fa) }
CALL (x, cl) { UNWIND x.batches AS b MATCH (bt:Batch {id: b}) MERGE (cl)-[:FOR_BATCH]->(bt) };
