// =====================================================================
// Cluster C, semester 5: 5C1 [5C], 5C2 [5H], 5C3 [5M], 5C4 [5R]
// Generated from data/cluster_C_sem5.txt by tools/build_cypher_from_text.py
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
//   - 'LAB 503,504' is read as 2 separate rooms (LAB 503, LAB 504); the class is linked to each of them.
//   - 5C1 PE on MON 13:05 has no room in the timetable.
//   - 5C1 PE on TUE 11:15 has no room in the timetable.
//   - Room '2F LAB 4': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5C1 PE on THU 11:15 has no room in the timetable.
//   - Room 'MBA CR 1': block and floor are not given. Placed in a block called OTHER (floor 0) as a CLASSROOM. Correct this if you know where it is.
//   - 5C2 PE on MON 13:05 has no room in the timetable.
//   - 5C2 PE on TUE 11:15 has no room in the timetable.
//   - Room 'LAB-2': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5C2 PE on THU 11:15 has no room in the timetable.
//   - 5C3 PE on MON 13:05 has no room in the timetable.
//   - Room 'CSDS-LAB': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5C3 PE on TUE 11:15 has no room in the timetable.
//   - Room 'MEL CR 2': block and floor are not given. Placed in a block called OTHER (floor 0) as a CLASSROOM. Correct this if you know where it is.
//   - 5C3 PE on THU 11:15 has no room in the timetable.
//   - 5C4 PE on MON 13:05 has no room in the timetable.
//   - 5C4 PE on TUE 11:15 has no room in the timetable.
//   - 5C4 PE on THU 11:15 has no room in the timetable.
//   - Copied by hand from the timetable; course codes and L-T-P are the same as cluster E.
//   - PE is an elective slot (no teacher), Mini Project is not timetabled, CC LAB is the lab of the AE course. EVS (1-0-0) has no session in the PDF, so it has no class yet.
//   - Faculty are identified by the initials printed in the timetable; a teacher with the same initials in another cluster is the same person. Where only initials are given, the name is the initials.
//   - Rooms: numbers such as 403 or PJ-106 are placed in block PJ on the floor of the first digit; named rooms (LAB-SH, ISE-SH, 2F LAB 4, PG-EI1, ...) are kept as written in block OTHER.
//   - Schedules: 5C1 follows C, 5C2 follows C, 5C3 follows C, 5C4 follows A. A: tea 10:45-11:15, lunch 14:00-14:55. B: tea 09:50-10:20, lunch 13:05-14:00. C: tea 09:50-10:20, lunch 14:00-14:55.
// =====================================================================


// ---------- 0. Clean-up of what this file replaces ----------

MATCH (cl:Class)-[:FOR_SECTION]->(s:Section)
WHERE s.id IN ['CSE-UG-2026-27-S5-5C1', 'CSE-UG-2026-27-S5-5C2', 'CSE-UG-2026-27-S5-5C3', 'CSE-UG-2026-27-S5-5C4']
DETACH DELETE cl;

MATCH (s:Section)-[:HAS_ALLOTMENT]->(a:Allotment)
WHERE s.id IN ['CSE-UG-2026-27-S5-5C1', 'CSE-UG-2026-27-S5-5C2', 'CSE-UG-2026-27-S5-5C3', 'CSE-UG-2026-27-S5-5C4']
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
MERGE (fc:FacultyCluster {id:'CSE-C'})
  SET fc.name = 'C'
MERGE (d)-[:HAS_FACULTY_CLUSTER]->(fc);


// ---------- 2. Sections, and the bell schedule (time grid) they follow ----------

MATCH (sem:Semester {id:'CSE-UG-2026-27-S5'}), (fc:FacultyCluster {id:'CSE-C'})
UNWIND [['CSE-UG-2026-27-S5-5C1', '5C1', '5C', 'C'], ['CSE-UG-2026-27-S5-5C2', '5C2', '5H', 'C'], ['CSE-UG-2026-27-S5-5C3', '5C3', '5M', 'C'], ['CSE-UG-2026-27-S5-5C4', '5C4', '5R', 'A']] AS s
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

UNWIND [['PJ', 'PJ-F5', 5, 'PJ-LAB503', 'LAB 503', 'LAB'], ['PJ', 'PJ-F5', 5, 'PJ-LAB504', 'LAB 504', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-209', '209', 'CLASSROOM'], ['PJ', 'PJ-F1', 1, 'PJ-103', '103', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-2F-LAB-4', '2F LAB 4', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-208', '208', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-207', '207', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-MBA-CR-1', 'MBA CR 1', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-206', '206', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB-2', 'LAB-2', 'LAB'], ['PJ', 'PJ-F4', 4, 'PJ-404', '404', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-CSDS-LAB', 'CSDS-LAB', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-204', '204', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-MEL-CR-2', 'MEL CR 2', 'CLASSROOM'], ['PJ', 'PJ-F6', 6, 'PJ-601', '601', 'CLASSROOM'], ['PJ', 'PJ-F4', 4, 'PJ-LAB401', 'LAB 401', 'LAB']] AS r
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

UNWIND [['CSE-RGS', 'RGS', 'Prof. Rekha G S', 'CSE', true], ['CSE-LN', 'LN', 'Prof. Lakshmi Neelima', 'CSE', true], ['CSE-SP', 'SP', 'Dr. Seema Patil', 'CSE', true], ['CSE-LLB', 'LLB', 'Prof. Leelavathi B', 'CSE', true], ['CSE-GN', 'GN', 'Prof. Geetha N', 'CSE', true], ['CSE-TD', 'TD', 'Prof. Thejaswini D', 'CSE', true], ['CSE-ASK', 'ASK', 'Dr. Sarkunavathi A', 'CSE', true], ['CSE-PSV', 'PSV', null, 'CSE', true], ['CSE-AIS', 'AIS', null, 'CSE', true], ['CSE-SAR', 'SAR', null, 'CSE', true], ['CSE-MM', 'MM', 'Prof. Manasa M', 'CSE', true], ['CSE-AV', 'AV', null, 'CSE', true], ['CSE-STL', 'STL', null, 'CSE', true], ['CSE-SKV', 'SKV', null, 'CSE', true], ['CSE-AHK', 'AHK', 'Prof. Anita H K', 'CSE', true], ['CSE-MVM', 'MVM', null, 'CSE', true], ['CSE-PRS', 'PRS', 'Prof. Priya S', 'CSE', true], ['CSE-SA', 'SA', null, 'CSE', true], ['CSE-DSKS', 'DSKS', null, 'CSE', true], ['CSE-AG', 'AG', 'Prof. Akshatha G', 'CSE', true], ['CSE-STS', 'STS', null, 'CSE', true], ['CSE-SRN', 'SRN', null, 'CSE', true], ['CSE-SD', 'SD', 'Prof. Sushma D', 'CSE', true], ['CSE-RGV', 'RGV', 'Prof. Raghavendra', 'CSE', true], ['CSE-CSP', 'CSP', 'Prof. Chaitra S P', 'CSE', true], ['CSE-BRH', 'BRH', null, 'CSE', true], ['CSE-DSS', 'DSS', null, 'CSE', true], ['CSE-BSS', 'BSS', null, 'CSE', true], ['CSE-SRS', 'SRS', null, 'CSE', true], ['CSE-SAK', 'SAK', null, 'CSE', true]] AS f
MATCH (d:Department {id: f[3]})
MERGE (fac:Faculty {id: f[0]})
  SET fac.initials = f[1], fac.name = coalesce(f[2], fac.name, f[1])
MERGE (fac)-[:WORKS_IN]->(d)
WITH fac, f WHERE f[4]
MATCH (fc:FacultyCluster {id:'CSE-C'})
MERGE (fc)-[:HAS_FACULTY]->(fac);


// ---------- 6. Allotments: every course of the semester given to every section, with its teacher ----------

UNWIND [{id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5PCOOM', teacher: 'CSE-RGS'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5PCDEV', teacher: 'CSE-LN'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5PCAIN', teacher: 'CSE-SP'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5PCCON', teacher: 'CSE-LLB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5C1', course: '23CV5HSEVS', teacher: 'CSE-GN'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5BSBIS', teacher: 'CSE-TD'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5C1', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5PCOOM', teacher: 'CSE-AHK'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5PCDEV', teacher: 'CSE-TD'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5PCAIN', teacher: 'CSE-SP'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5PCCON', teacher: 'CSE-LLB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5C2', course: '23CV5HSEVS', teacher: 'CSE-MM'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5BSBIS', teacher: 'CSE-ASK'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5C2', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5PCOOM', teacher: 'CSE-RGS'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5PCDEV', teacher: 'CSE-TD'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5PCAIN', teacher: 'CSE-SD'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5PCCON', teacher: 'CSE-RGV'}, {id: 'CSE-UG-2026-27-S5-5C3-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5C3', course: '23CV5HSEVS', teacher: 'CSE-CSP'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5BSBIS', teacher: 'CSE-AG'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5C3', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5PCOOM', teacher: 'CSE-AHK'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5PCDEV', teacher: 'CSE-LN'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5PCAIN', teacher: 'CSE-SD'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5PCCON', teacher: 'CSE-PRS'}, {id: 'CSE-UG-2026-27-S5-5C4-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5C4', course: '23CV5HSEVS', teacher: 'CSE-ASK'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5BSBIS', teacher: 'CSE-AHK'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5C4', course: '23CS5PWMIP', teacher: null}] AS x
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

UNWIND [{id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', name: 'B1', faculty: 'CSE-SP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', name: 'B2', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', name: 'B3', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', name: 'B4', faculty: 'CSE-LN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', name: 'B1', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', name: 'B2', faculty: 'CSE-PSV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', name: 'B3', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', name: 'B4', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX', name: 'B1', faculty: 'CSE-SAR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX', name: 'B2', faculty: 'CSE-RGS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', name: 'B1', faculty: 'CSE-RGS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', name: 'B2', faculty: 'CSE-LN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', name: 'B3', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', name: 'B4', faculty: 'CSE-MM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS', name: 'B1', faculty: 'CSE-TD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS', name: 'B2', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS', name: 'B3', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS', name: 'B4', faculty: 'CSE-SKV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', name: 'B1', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', name: 'B2', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', name: 'B3', faculty: 'CSE-MVM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', name: 'B4', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX', name: 'B1', faculty: 'CSE-SA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX', name: 'B2', faculty: 'CSE-LN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', name: 'B1', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', name: 'B2', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', name: 'B3', faculty: 'CSE-DSKS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', name: 'B4', faculty: 'CSE-MM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', name: 'B1', faculty: 'CSE-SP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', name: 'B2', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', name: 'B3', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', name: 'B4', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS', name: 'B1', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS', name: 'B2', faculty: 'CSE-STS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS', name: 'B3', faculty: 'CSE-TD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS', name: 'B4', faculty: 'CSE-SRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', name: 'B1', faculty: 'CSE-RGS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', name: 'B2', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', name: 'B3', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', name: 'B4', faculty: 'CSE-BRH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', name: 'B1', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', name: 'B2', faculty: 'CSE-DSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', name: 'B3', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', name: 'B4', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS', name: 'B1', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS', name: 'B2', faculty: 'CSE-BSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS', name: 'B3', faculty: 'CSE-SKV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS', name: 'B4', faculty: 'CSE-GN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX', name: 'B1', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX', name: 'B2', faculty: 'CSE-SA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', name: 'B1', faculty: 'CSE-SD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', name: 'B2', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', name: 'B3', faculty: 'CSE-SKV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', name: 'B4', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', name: 'B1', faculty: 'CSE-SD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', name: 'B2', faculty: 'CSE-SRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', name: 'B3', faculty: 'CSE-TD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', name: 'B4', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS', name: 'B1', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS', name: 'B2', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS', name: 'B3', faculty: 'CSE-CSP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS', name: 'B4', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', name: 'B1', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', name: 'B2', faculty: 'CSE-MVM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', name: 'B3', faculty: 'CSE-PSV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', name: 'B4', faculty: 'CSE-SAK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX', name: 'B1', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX', name: 'B2', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', name: 'B1', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', name: 'B2', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', name: 'B3', faculty: 'CSE-SD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', name: 'B4', faculty: 'CSE-SKV', type: 'LAB'}] AS x
MATCH (a:Allotment {id: x.allot}), (f:Faculty {id: x.faculty})
MERGE (b:Batch {id: x.id})
  SET b.name = x.name, b.type = x.type
MERGE (a)-[:HAS_BATCH]->(b)
MERGE (b)-[:ASSIGNED_TO]->(f);


// ---------- 8. Classes: lectures, tutorials, labs, elective slots and activities ----------
// type: L lecture, T tutorial, P lab, A activity. Periods are of the time grid each section follows.
// A lab is taken by every batch with its own faculty.


// 5C1 [5C] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-P-C-MON-P4', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', type: 'P', slots: ['C-MON-P4', 'C-MON-P5'], rooms: ['PJ-LAB503', 'PJ-LAB504'], faculty: ['CSE-SP', 'CSE-ASK', 'CSE-LN'], batches: ['CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5SPEXXX-L-C-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5SPEXXX', type: 'L', slots: ['C-MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCDEV-T-C-MON-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCDEV', type: 'T', slots: ['C-MON-P7', 'C-MON-P8'], rooms: ['PJ-209'], faculty: ['CSE-LN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-A-C-TUE-P3', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5C1', allot: null, type: 'A', slots: ['C-TUE-P3'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5SPEXXX-L-C-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5SPEXXX', type: 'L', slots: ['C-TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-L-C-TUE-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', type: 'L', slots: ['C-TUE-P5'], rooms: ['PJ-209'], faculty: ['CSE-RGS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-L-C-TUE-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', type: 'L', slots: ['C-TUE-P6'], rooms: ['PJ-209'], faculty: ['CSE-LLB'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-P-C-TUE-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', type: 'P', slots: ['C-TUE-P7', 'C-TUE-P8'], rooms: ['PJ-LAB503', 'PJ-LAB504'], faculty: ['CSE-LLB', 'CSE-PSV', 'CSE-ASK', 'CSE-AIS'], batches: ['CSE-UG-2026-27-S5-5C1-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-L-C-WED-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', type: 'L', slots: ['C-WED-P4'], rooms: ['PJ-103'], faculty: ['CSE-RGS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX-P-C-WED-P5', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX', type: 'P', slots: ['C-WED-P5', 'C-WED-P6'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-SAR', 'CSE-RGS'], batches: ['CSE-UG-2026-27-S5-5C1-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5C1-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-L-C-WED-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', type: 'L', slots: ['C-WED-P7'], rooms: ['PJ-209'], faculty: ['CSE-SP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-L-C-THU-P3', name: 'AI', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', type: 'L', slots: ['C-THU-P3'], rooms: ['PJ-209'], faculty: ['CSE-SP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5SPEXXX-L-C-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5SPEXXX', type: 'L', slots: ['C-THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCDEV-L-C-THU-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCDEV', type: 'L', slots: ['C-THU-P5'], rooms: ['PJ-209'], faculty: ['CSE-LN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-L-C-THU-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', type: 'L', slots: ['C-THU-P6'], rooms: ['PJ-209'], faculty: ['CSE-LLB'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN-L-C-FRI-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCAIN', type: 'L', slots: ['C-FRI-P4'], rooms: ['PJ-103'], faculty: ['CSE-SP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-P-C-FRI-P5', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM', type: 'P', slots: ['C-FRI-P5', 'C-FRI-P6'], rooms: ['PJ-LAB503', 'PJ-LAB504'], faculty: ['CSE-RGS', 'CSE-LN', 'CSE-ASK', 'CSE-MM'], batches: ['CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5C1-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON-L-C-FRI-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCCON', type: 'L', slots: ['C-FRI-P7'], rooms: ['PJ-208'], faculty: ['CSE-LLB'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5PCDEV-L-C-SAT-P3', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5PCDEV', type: 'L', slots: ['C-SAT-P3'], rooms: ['PJ-207'], faculty: ['CSE-LN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-P-C-SAT-P4', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5C1', allot: 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS', type: 'P', slots: ['C-SAT-P4', 'C-SAT-P5'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-TD', 'CSE-AV', 'CSE-STL', 'CSE-SKV'], batches: ['CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5C1-23CS5BSBIS-B4']}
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


// 5C2 [5H] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCDEV-L-C-MON-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCDEV', type: 'L', slots: ['C-MON-P5'], rooms: ['OTHER-MBA-CR-1'], faculty: ['CSE-TD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5SPEXXX-L-C-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5SPEXXX', type: 'L', slots: ['C-MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-P-C-MON-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', type: 'P', slots: ['C-MON-P7', 'C-MON-P8'], rooms: ['PJ-LAB503', 'PJ-LAB504'], faculty: ['CSE-AHK', 'CSE-MVM', 'CSE-PRS'], batches: ['CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-L-C-TUE-P3', name: 'CN', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', type: 'L', slots: ['C-TUE-P3'], rooms: ['PJ-206'], faculty: ['CSE-LLB'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5SPEXXX-L-C-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5SPEXXX', type: 'L', slots: ['C-TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-L-C-TUE-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', type: 'L', slots: ['C-TUE-P5'], rooms: ['PJ-207'], faculty: ['CSE-SP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCDEV-L-C-TUE-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCDEV', type: 'L', slots: ['C-TUE-P6'], rooms: ['PJ-207'], faculty: ['CSE-TD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX-P-C-TUE-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX', type: 'P', slots: ['C-TUE-P7', 'C-TUE-P8'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-SA', 'CSE-LN'], batches: ['CSE-UG-2026-27-S5-5C2-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5C2-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5C2-A-C-WED-P4', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5C2', allot: null, type: 'A', slots: ['C-WED-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-L-C-WED-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', type: 'L', slots: ['C-WED-P5'], rooms: ['PJ-208'], faculty: ['CSE-SP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-L-C-WED-P6', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', type: 'L', slots: ['C-WED-P6'], rooms: ['PJ-208'], faculty: ['CSE-AHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-P-C-WED-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', type: 'P', slots: ['C-WED-P7', 'C-WED-P8'], rooms: ['PJ-LAB503', 'PJ-LAB504'], faculty: ['CSE-LLB', 'CSE-PRS', 'CSE-DSKS', 'CSE-MM'], batches: ['CSE-UG-2026-27-S5-5C2-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-L-C-THU-P3', name: 'CN', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', type: 'L', slots: ['C-THU-P3'], rooms: ['PJ-404'], faculty: ['CSE-LLB'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5SPEXXX-L-C-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5SPEXXX', type: 'L', slots: ['C-THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-P-C-THU-P5', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', type: 'P', slots: ['C-THU-P5', 'C-THU-P6'], rooms: ['PJ-LAB503', 'PJ-LAB504'], faculty: ['CSE-SP', 'CSE-AG', 'CSE-ASK'], batches: ['CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCDEV-T-C-THU-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCDEV', type: 'T', slots: ['C-THU-P7', 'C-THU-P8'], rooms: ['PJ-207'], faculty: ['CSE-TD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM-L-C-FRI-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCOOM', type: 'L', slots: ['C-FRI-P4'], rooms: ['PJ-208'], faculty: ['CSE-AHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON-L-C-FRI-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCCON', type: 'L', slots: ['C-FRI-P5'], rooms: ['PJ-208'], faculty: ['CSE-LLB'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN-L-C-FRI-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5PCAIN', type: 'L', slots: ['C-FRI-P6'], rooms: ['PJ-208'], faculty: ['CSE-SP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-P-C-FRI-P7', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5C2', allot: 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS', type: 'P', slots: ['C-FRI-P7', 'C-FRI-P8'], rooms: ['PJ-LAB503'], faculty: ['CSE-ASK', 'CSE-STS', 'CSE-TD', 'CSE-SRN'], batches: ['CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5C2-23CS5BSBIS-B4']}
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


// 5C3 [5M] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-L-C-MON-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', type: 'L', slots: ['C-MON-P4'], rooms: ['PJ-103'], faculty: ['CSE-RGS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-L-C-MON-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', type: 'L', slots: ['C-MON-P5'], rooms: ['PJ-103'], faculty: ['CSE-SD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5SPEXXX-L-C-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5SPEXXX', type: 'L', slots: ['C-MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-P-C-MON-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', type: 'P', slots: ['C-MON-P7', 'C-MON-P8'], rooms: ['OTHER-CSDS-LAB'], faculty: ['CSE-RGS', 'CSE-ASK', 'CSE-STL', 'CSE-BRH'], batches: ['CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM-L-C-TUE-P3', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCOOM', type: 'L', slots: ['C-TUE-P3'], rooms: ['PJ-204'], faculty: ['CSE-RGS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5SPEXXX-L-C-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5SPEXXX', type: 'L', slots: ['C-TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCDEV-L-C-TUE-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCDEV', type: 'L', slots: ['C-TUE-P5'], rooms: ['OTHER-MEL-CR-2'], faculty: ['CSE-TD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-L-C-TUE-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', type: 'L', slots: ['C-TUE-P6'], rooms: ['OTHER-MEL-CR-2'], faculty: ['CSE-SD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-P-C-TUE-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', type: 'P', slots: ['C-TUE-P7', 'C-TUE-P8'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-PRS', 'CSE-DSS', 'CSE-AV'], batches: ['CSE-UG-2026-27-S5-5C3-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5C3-A-C-WED-P3', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5C3', allot: null, type: 'A', slots: ['C-WED-P3'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCDEV-L-C-WED-P4', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCDEV', type: 'L', slots: ['C-WED-P4'], rooms: ['PJ-601'], faculty: ['CSE-TD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-P-C-WED-P5', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS', type: 'P', slots: ['C-WED-P5', 'C-WED-P6'], rooms: ['PJ-LAB503', 'PJ-LAB504'], faculty: ['CSE-AG', 'CSE-BSS', 'CSE-SKV', 'CSE-GN'], batches: ['CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5C3-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-L-C-WED-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', type: 'L', slots: ['C-WED-P7'], rooms: ['PJ-208'], faculty: ['CSE-SD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5SPEXXX-L-C-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5SPEXXX', type: 'L', slots: ['C-THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-L-C-THU-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', type: 'L', slots: ['C-THU-P5'], rooms: ['PJ-208'], faculty: ['CSE-RGV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-L-C-THU-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', type: 'L', slots: ['C-THU-P6'], rooms: ['PJ-208'], faculty: ['CSE-RGV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX-P-C-THU-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX', type: 'P', slots: ['C-THU-P7', 'C-THU-P8'], rooms: ['PJ-LAB401'], faculty: ['CSE-AHK', 'CSE-SA'], batches: ['CSE-UG-2026-27-S5-5C3-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5C3-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON-L-C-FRI-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCCON', type: 'L', slots: ['C-FRI-P4'], rooms: ['PJ-209'], faculty: ['CSE-RGV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCDEV-T-C-FRI-P5', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCDEV', type: 'T', slots: ['C-FRI-P5', 'C-FRI-P6'], rooms: ['PJ-209'], faculty: ['CSE-TD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-P-C-FRI-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5C3', allot: 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN', type: 'P', slots: ['C-FRI-P7', 'C-FRI-P8'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-SD', 'CSE-AIS', 'CSE-SKV', 'CSE-AV'], batches: ['CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5C3-23CS5PCAIN-B4']}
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


// 5C4 [5R] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-L-MON-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', type: 'L', slots: ['MON-P4'], rooms: ['PJ-207'], faculty: ['CSE-PRS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-L-MON-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', type: 'L', slots: ['MON-P5'], rooms: ['PJ-207'], faculty: ['CSE-AHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-P-MON-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-SD', 'CSE-SRS', 'CSE-TD', 'CSE-LLB'], batches: ['CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCDEV-T-TUE-P5', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCDEV', type: 'T', slots: ['TUE-P5', 'TUE-P6'], rooms: ['PJ-208'], faculty: ['CSE-LN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-L-TUE-P7', name: 'OOM', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', type: 'L', slots: ['TUE-P7'], rooms: ['PJ-207'], faculty: ['CSE-AHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCDEV-L-WED-P4', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCDEV', type: 'L', slots: ['WED-P4'], rooms: ['PJ-209'], faculty: ['CSE-LN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-L-WED-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', type: 'L', slots: ['WED-P5'], rooms: ['PJ-209'], faculty: ['CSE-PRS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-L-WED-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', type: 'L', slots: ['WED-P6'], rooms: ['PJ-209'], faculty: ['CSE-SD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-P-WED-P7', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-AHK', 'CSE-AV', 'CSE-CSP', 'CSE-AIS'], batches: ['CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5C4-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-P-THU-P5', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM', type: 'P', slots: ['THU-P5', 'THU-P6'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-AHK', 'CSE-MVM', 'CSE-PSV', 'CSE-SAK'], batches: ['CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5C4-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-L-THU-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', type: 'L', slots: ['THU-P7'], rooms: ['PJ-209'], faculty: ['CSE-SD'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCDEV-L-THU-P8', name: 'DEV', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCDEV', type: 'L', slots: ['THU-P8'], rooms: ['PJ-209'], faculty: ['CSE-LN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-A-FRI-P4', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5C4', allot: null, type: 'A', slots: ['FRI-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX-P-FRI-P5', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX', type: 'P', slots: ['FRI-P5', 'FRI-P6'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-AIS', 'CSE-AHK'], batches: ['CSE-UG-2026-27-S5-5C4-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5C4-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-L-FRI-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', type: 'L', slots: ['FRI-P7'], rooms: ['PJ-209'], faculty: ['CSE-PRS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-P-SAT-P2', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCCON', type: 'P', slots: ['SAT-P2', 'SAT-P3'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-PRS', 'CSE-AHK', 'CSE-SD', 'CSE-SKV'], batches: ['CSE-UG-2026-27-S5-5C4-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5C4-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN-L-SAT-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5C4', allot: 'CSE-UG-2026-27-S5-5C4-23CS5PCAIN', type: 'L', slots: ['SAT-P4'], rooms: ['PJ-207'], faculty: ['CSE-SD'], batches: []}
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
