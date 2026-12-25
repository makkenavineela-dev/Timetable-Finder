// =====================================================================
// Cluster B, semester 5: 5B1 [5D], 5B2 [5G], 5B3 [5N], 5B4 [5Q], 5B5 [5V]
// Generated from data/cluster_B_sem5.txt by tools/build_cypher_from_text.py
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
//   - 5B1 PE on MON 13:05 has no room in the timetable.
//   - Room 'LAB-3': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5B1 PE on TUE 11:15 has no room in the timetable.
//   - 5B1 PE on THU 11:15 has no room in the timetable.
//   - Room 'LAB1-2': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5B2 PE on MON 13:05 has no room in the timetable.
//   - 5B2 PE on TUE 11:15 has no room in the timetable.
//   - 5B2 PE on THU 11:15 has no room in the timetable.
//   - 5B3 PE on MON 13:05 has no room in the timetable.
//   - 5B3 PE on TUE 11:15 has no room in the timetable.
//   - 5B3 PE on THU 11:15 has no room in the timetable.
//   - 5B4 PE on MON 13:05 has no room in the timetable.
//   - 5B4 PE on TUE 11:15 has no room in the timetable.
//   - 5B4 PE on THU 11:15 has no room in the timetable.
//   - Room 'CSDS-LAB2': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5B5 PE on MON 13:05 has no room in the timetable.
//   - 5B5: the Seminar / Workshop / Proctor Meet on TUE is printed in the tea break (10:45-11:15), which is not a period, so it is left out.
//   - 5B5 PE on TUE 11:15 has no room in the timetable.
//   - Room 'LAB-1': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5B5 PE on THU 11:15 has no room in the timetable.
//   - Copied by hand from the timetable; course codes and L-T-P are the same as cluster E.
//   - PE is an elective slot (no teacher), Mini Project is not timetabled, CC LAB is the lab of the AE course. EVS (1-0-0) has no session in the PDF, so it has no class yet.
//   - Faculty are identified by the initials printed in the timetable; a teacher with the same initials in another cluster is the same person. Where only initials are given, the name is the initials.
//   - Rooms: numbers such as 403 or PJ-106 are placed in block PJ on the floor of the first digit; named rooms (LAB-SH, ISE-SH, 2F LAB 4, PG-EI1, ...) are kept as written in block OTHER.
//   - Schedules: 5B1 follows A, 5B2 follows A, 5B3 follows A, 5B4 follows A, 5B5 follows A. A: tea 10:45-11:15, lunch 14:00-14:55. B: tea 09:50-10:20, lunch 13:05-14:00. C: tea 09:50-10:20, lunch 14:00-14:55.
// =====================================================================


// ---------- 0. Clean-up of what this file replaces ----------

MATCH (cl:Class)-[:FOR_SECTION]->(s:Section)
WHERE s.id IN ['CSE-UG-2026-27-S5-5B1', 'CSE-UG-2026-27-S5-5B2', 'CSE-UG-2026-27-S5-5B3', 'CSE-UG-2026-27-S5-5B4', 'CSE-UG-2026-27-S5-5B5']
DETACH DELETE cl;

MATCH (s:Section)-[:HAS_ALLOTMENT]->(a:Allotment)
WHERE s.id IN ['CSE-UG-2026-27-S5-5B1', 'CSE-UG-2026-27-S5-5B2', 'CSE-UG-2026-27-S5-5B3', 'CSE-UG-2026-27-S5-5B4', 'CSE-UG-2026-27-S5-5B5']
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
MERGE (fc:FacultyCluster {id:'CSE-B'})
  SET fc.name = 'B'
MERGE (d)-[:HAS_FACULTY_CLUSTER]->(fc);


// ---------- 2. Sections, and the bell schedule (time grid) they follow ----------

MATCH (sem:Semester {id:'CSE-UG-2026-27-S5'}), (fc:FacultyCluster {id:'CSE-B'})
UNWIND [['CSE-UG-2026-27-S5-5B1', '5B1', '5D', 'A'], ['CSE-UG-2026-27-S5-5B2', '5B2', '5G', 'A'], ['CSE-UG-2026-27-S5-5B3', '5B3', '5N', 'A'], ['CSE-UG-2026-27-S5-5B4', '5B4', '5Q', 'A'], ['CSE-UG-2026-27-S5-5B5', '5B5', '5V', 'A']] AS s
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

UNWIND [['PJ', 'PJ-F2', 2, 'PJ-201', '201', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB-3', 'LAB-3', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-205', '205', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-206', '206', 'CLASSROOM'], ['PJ', 'PJ-F5', 5, 'PJ-LAB501', 'LAB 501', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-204', '204', 'CLASSROOM'], ['PJ', 'PJ-F1', 1, 'PJ-102', '102', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB1-2', 'LAB1-2', 'LAB'], ['PJ', 'PJ-F5', 5, 'PJ-LAB502', 'LAB 502', 'LAB'], ['PJ', 'PJ-F6', 6, 'PJ-604', '604', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-CSDS-LAB2', 'CSDS-LAB2', 'LAB'], ['PJ', 'PJ-F3', 3, 'PJ-303', '303', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB-1', 'LAB-1', 'LAB']] AS r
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

UNWIND [['CSE-SVA', 'SVA', 'Prof. Sheetal V A', 'CSE', true], ['CSE-ARP', 'ARP', 'Prof. Arpitha', 'CSE', true], ['CSE-SWS', 'SWS', 'Prof. Swathi Sridharan', 'CSE', true], ['CSE-PJR', 'PJR', 'Dr. P Jayarekha', 'CSE', true], ['CSE-VBM', 'VBM', 'Prof. Vikranth B M', 'CSE', true], ['CSE-SYT', 'SYT', 'Prof. Sowmya T', 'CSE', true], ['CSE-RM', 'RM', 'Prof. Rajeshwari Madli', 'CSE', true], ['CSE-MMP', 'MMP', null, 'CSE', true], ['CSE-PGP', 'PGP', 'Prof. Prajwala Gowda P Patil', 'CSE', true], ['CSE-FAS', 'FAS', null, 'CSE', true], ['CSE-YGM', 'YGM', 'Prof. Yashaswini G M', 'CSE', true], ['CSE-MRP', 'MRP', null, 'CSE', true], ['CSE-KTJ', 'KTJ', null, 'CSE', true], ['CSE-AHM', 'AHM', null, 'CSE', true], ['CSE-MNH', 'MNH', 'Prof. Muthurani N H', 'CSE', true], ['CSE-PRS', 'PRS', null, 'CSE', true], ['CSE-PK', 'PK', 'Prof. Prashanth K', 'CSE', true], ['CSE-MRN', 'MRN', null, 'CSE', true], ['CSE-SGG', 'SGG', null, 'CSE', true], ['CSE-MAT', 'MAT', 'Prof. Mary Anitha T', 'CSE', true], ['CSE-MJ', 'MJ', 'Prof. Megha J', 'CSE', true], ['CSE-PCH', 'PCH', 'Dr. Priyanka Chandrashekhar', 'CSE', true], ['CSE-ASC', 'ASC', 'Dr. Amith Shekhar', 'CSE', true], ['CSE-BSS', 'BSS', null, 'CSE', true], ['CSE-VS', 'VS', null, 'CSE', true], ['CSE-PCV', 'PCV', null, 'CSE', true], ['CSE-STL', 'STL', null, 'CSE', true], ['CSE-AMS', 'AMS', null, 'CSE', true], ['CSE-KBK', 'KBK', 'Prof. Kiranashree', 'CSE', true], ['CSE-SDS', 'SDS', 'Prof. Shreevatsa D S', 'CSE', true], ['CSE-KOS', 'KOS', 'Prof. Srividhya', 'CSE', true], ['CSE-ASG', 'ASG', 'Prof. Ananya S G', 'CSE', true], ['CSE-SVH', 'SVH', null, 'CSE', true]] AS f
MATCH (d:Department {id: f[3]})
MERGE (fac:Faculty {id: f[0]})
  SET fac.initials = f[1], fac.name = coalesce(f[2], fac.name, f[1])
MERGE (fac)-[:WORKS_IN]->(d)
WITH fac, f WHERE f[4]
MATCH (fc:FacultyCluster {id:'CSE-B'})
MERGE (fc)-[:HAS_FACULTY]->(fac);


// ---------- 6. Allotments: every course of the semester given to every section, with its teacher ----------

UNWIND [{id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5PCOOM', teacher: 'CSE-SVA'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5PCDEV', teacher: 'CSE-ARP'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5PCAIN', teacher: 'CSE-SWS'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5PCCON', teacher: 'CSE-PJR'}, {id: 'CSE-UG-2026-27-S5-5B1-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5B1', course: '23CV5HSEVS', teacher: 'CSE-VBM'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5BSBIS', teacher: 'CSE-SYT'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5B1', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5PCOOM', teacher: 'CSE-SVA'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5PCDEV', teacher: 'CSE-ARP'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5PCAIN', teacher: 'CSE-SWS'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5PCCON', teacher: 'CSE-YGM'}, {id: 'CSE-UG-2026-27-S5-5B2-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5B2', course: '23CV5HSEVS', teacher: 'CSE-PK'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5BSBIS', teacher: 'CSE-SWS'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5B2', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5PCOOM', teacher: 'CSE-MJ'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5PCDEV', teacher: 'CSE-MNH'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5PCAIN', teacher: 'CSE-PCH'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5PCCON', teacher: 'CSE-RM'}, {id: 'CSE-UG-2026-27-S5-5B3-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5B3', course: '23CV5HSEVS', teacher: 'CSE-PGP'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5BSBIS', teacher: 'CSE-ASC'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5B3', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5PCOOM', teacher: 'CSE-MJ'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5PCDEV', teacher: 'CSE-KBK'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5PCAIN', teacher: 'CSE-PCH'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5PCCON', teacher: 'CSE-RM'}, {id: 'CSE-UG-2026-27-S5-5B4-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5B4', course: '23CV5HSEVS', teacher: 'CSE-SDS'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5BSBIS', teacher: 'CSE-PCH'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5B4', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5PCOOM', teacher: 'CSE-MAT'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5PCDEV', teacher: 'CSE-KBK'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5PCAIN', teacher: 'CSE-KOS'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5PCCON', teacher: 'CSE-YGM'}, {id: 'CSE-UG-2026-27-S5-5B5-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5B5', course: '23CV5HSEVS', teacher: 'CSE-ARP'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5BSBIS', teacher: 'CSE-ASG'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5B5', course: '23CS5PWMIP', teacher: null}] AS x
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

UNWIND [{id: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS', name: 'B1', faculty: 'CSE-SYT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS', name: 'B2', faculty: 'CSE-RM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS', name: 'B3', faculty: 'CSE-MMP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS', name: 'B4', faculty: 'CSE-PGP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', name: 'B1', faculty: 'CSE-SVA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', name: 'B2', faculty: 'CSE-SYT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', name: 'B3', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', name: 'B4', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', name: 'B1', faculty: 'CSE-YGM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', name: 'B2', faculty: 'CSE-MRP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', name: 'B3', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', name: 'B4', faculty: 'CSE-AHM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX', name: 'B1', faculty: 'CSE-MNH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX', name: 'B2', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', name: 'B1', faculty: 'CSE-SWS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', name: 'B2', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', name: 'B3', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', name: 'B4', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX', name: 'B1', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX', name: 'B2', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS', name: 'B1', faculty: 'CSE-SWS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS', name: 'B2', faculty: 'CSE-MMP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS', name: 'B3', faculty: 'CSE-MRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS', name: 'B4', faculty: 'CSE-SGG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', name: 'B1', faculty: 'CSE-YGM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', name: 'B2', faculty: 'CSE-RM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', name: 'B3', faculty: 'CSE-MAT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', name: 'B4', faculty: 'CSE-MRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', name: 'B1', faculty: 'CSE-SWS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', name: 'B2', faculty: 'CSE-MJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', name: 'B3', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', name: 'B4', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', name: 'B1', faculty: 'CSE-SVA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', name: 'B2', faculty: 'CSE-MJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', name: 'B3', faculty: 'CSE-SGG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', name: 'B4', faculty: 'CSE-SGG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', name: 'B1', faculty: 'CSE-MJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', name: 'B2', faculty: 'CSE-SVA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', name: 'B3', faculty: 'CSE-BSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', name: 'B4', faculty: 'CSE-YGM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX', name: 'B1', faculty: 'CSE-VS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX', name: 'B2', faculty: 'CSE-PCV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', name: 'B1', faculty: 'CSE-RM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', name: 'B2', faculty: 'CSE-AHM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', name: 'B3', faculty: 'CSE-MRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', name: 'B4', faculty: 'CSE-MRP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', name: 'B1', faculty: 'CSE-PCH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', name: 'B2', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', name: 'B3', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', name: 'B4', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS', name: 'B1', faculty: 'CSE-PCH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS', name: 'B2', faculty: 'CSE-AMS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS', name: 'B3', faculty: 'CSE-RM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS', name: 'B4', faculty: 'CSE-VS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', name: 'B1', faculty: 'CSE-PCH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', name: 'B2', faculty: 'CSE-MRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', name: 'B3', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', name: 'B4', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', name: 'B1', faculty: 'CSE-RM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', name: 'B2', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', name: 'B3', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', name: 'B4', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', name: 'B1', faculty: 'CSE-MJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', name: 'B2', faculty: 'CSE-MAT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', name: 'B3', faculty: 'CSE-RM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', name: 'B4', faculty: 'CSE-YGM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS', name: 'B1', faculty: 'CSE-AMS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS', name: 'B2', faculty: 'CSE-MJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS', name: 'B3', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS', name: 'B4', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX', name: 'B1', faculty: 'CSE-KTJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX', name: 'B2', faculty: 'CSE-MAT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS', name: 'B1', faculty: 'CSE-ASG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS', name: 'B2', faculty: 'CSE-SGG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS', name: 'B3', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS', name: 'B4', faculty: 'CSE-SVH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', name: 'B1', faculty: 'CSE-YGM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', name: 'B2', faculty: 'CSE-SVH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', name: 'B3', faculty: 'CSE-MAT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', name: 'B4', faculty: 'CSE-MAT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', name: 'B1', faculty: 'CSE-MAT', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', name: 'B2', faculty: 'CSE-SWS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', name: 'B3', faculty: 'CSE-SVH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', name: 'B4', faculty: 'CSE-ARP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX', name: 'B1', faculty: 'CSE-SGG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX', name: 'B2', faculty: 'CSE-MRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', name: 'B1', faculty: 'CSE-KOS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', name: 'B2', faculty: 'CSE-SWS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', name: 'B3', faculty: 'CSE-FAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', name: 'B4', faculty: 'CSE-FAS', type: 'LAB'}] AS x
MATCH (a:Allotment {id: x.allot}), (f:Faculty {id: x.faculty})
MERGE (b:Batch {id: x.id})
  SET b.name = x.name, b.type = x.type
MERGE (a)-[:HAS_BATCH]->(b)
MERGE (b)-[:ASSIGNED_TO]->(f);


// ---------- 8. Classes: lectures, tutorials, labs, elective slots and activities ----------
// type: L lecture, T tutorial, P lab, A activity. Periods are of the time grid each section follows.
// A lab is taken by every batch with its own faculty.


// 5B1 [5D] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCDEV-L-MON-P4', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCDEV', type: 'L', slots: ['MON-P4'], rooms: ['PJ-201'], faculty: ['CSE-ARP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-L-MON-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', type: 'L', slots: ['MON-P5'], rooms: ['PJ-201'], faculty: ['CSE-SVA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-P-MON-P7', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-SYT', 'CSE-RM', 'CSE-MMP', 'CSE-PGP'], batches: ['CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5B1-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-L-TUE-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-205'], faculty: ['CSE-PJR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-L-TUE-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-205'], faculty: ['CSE-SWS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCDEV-L-TUE-P7', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCDEV', type: 'L', slots: ['TUE-P7'], rooms: ['PJ-206'], faculty: ['CSE-ARP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-L-TUE-P8', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', type: 'L', slots: ['TUE-P8'], rooms: ['PJ-206'], faculty: ['CSE-SVA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-P-WED-P5', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM', type: 'P', slots: ['WED-P5', 'WED-P6'], rooms: ['PJ-LAB501'], faculty: ['CSE-SVA', 'CSE-SYT', 'CSE-FAS'], batches: ['CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5B1-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-L-WED-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', type: 'L', slots: ['WED-P7'], rooms: ['PJ-205'], faculty: ['CSE-PJR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-L-WED-P8', name: 'AI', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', type: 'L', slots: ['WED-P8'], rooms: ['PJ-205'], faculty: ['CSE-SWS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-P-THU-P5', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', type: 'P', slots: ['THU-P5', 'THU-P6'], rooms: ['PJ-LAB501'], faculty: ['CSE-YGM', 'CSE-MRP', 'CSE-KTJ', 'CSE-AHM'], batches: ['CSE-UG-2026-27-S5-5B1-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON-L-THU-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCCON', type: 'L', slots: ['THU-P7'], rooms: ['PJ-204'], faculty: ['CSE-PJR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-A-FRI-P4', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5B1', allot: null, type: 'A', slots: ['FRI-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX-P-FRI-P5', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX', type: 'P', slots: ['FRI-P5', 'FRI-P6'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-MNH', 'CSE-PRS'], batches: ['CSE-UG-2026-27-S5-5B1-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5B1-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCDEV-T-FRI-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCDEV', type: 'T', slots: ['FRI-P7', 'FRI-P8'], rooms: ['PJ-206'], faculty: ['CSE-ARP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-L-SAT-P3', name: 'AI', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', type: 'L', slots: ['SAT-P3'], rooms: ['PJ-102'], faculty: ['CSE-SWS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-P-SAT-P4', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5B1', allot: 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN', type: 'P', slots: ['SAT-P4', 'SAT-P5'], rooms: ['OTHER-LAB1-2'], faculty: ['CSE-SWS', 'CSE-KTJ', 'CSE-FAS'], batches: ['CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5B1-23CS5PCAIN-B4']}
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


// 5B2 [5G] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX-P-MON-P4', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX', type: 'P', slots: ['MON-P4', 'MON-P5'], rooms: ['PJ-LAB502'], faculty: ['CSE-FAS', 'CSE-KTJ'], batches: ['CSE-UG-2026-27-S5-5B2-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5B2-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCDEV-T-MON-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCDEV', type: 'T', slots: ['MON-P7', 'MON-P8'], rooms: ['PJ-205'], faculty: ['CSE-ARP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-L-TUE-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-201'], faculty: ['CSE-YGM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-L-TUE-P6', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-201'], faculty: ['CSE-SVA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-P-TUE-P7', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-SWS', 'CSE-MMP', 'CSE-MRN', 'CSE-SGG'], batches: ['CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5B2-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-L-WED-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', type: 'L', slots: ['WED-P4'], rooms: ['PJ-206'], faculty: ['CSE-YGM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-A-WED-P5', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5B2', allot: null, type: 'A', slots: ['WED-P5'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCDEV-L-WED-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCDEV', type: 'L', slots: ['WED-P6'], rooms: ['PJ-206'], faculty: ['CSE-ARP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-L-THU-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', type: 'L', slots: ['THU-P5'], rooms: ['PJ-205'], faculty: ['CSE-SVA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-L-THU-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', type: 'L', slots: ['THU-P6'], rooms: ['PJ-205'], faculty: ['CSE-SWS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-P-THU-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-YGM', 'CSE-RM', 'CSE-MAT', 'CSE-MRN'], batches: ['CSE-UG-2026-27-S5-5B2-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-L-FRI-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', type: 'L', slots: ['FRI-P4'], rooms: ['PJ-604'], faculty: ['CSE-SWS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON-L-FRI-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCCON', type: 'L', slots: ['FRI-P5'], rooms: ['PJ-604'], faculty: ['CSE-YGM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-L-FRI-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', type: 'L', slots: ['FRI-P6'], rooms: ['PJ-604'], faculty: ['CSE-SWS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-P-FRI-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN', type: 'P', slots: ['FRI-P7', 'FRI-P8'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-SWS', 'CSE-MJ', 'CSE-KTJ'], batches: ['CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5B2-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCDEV-L-SAT-P3', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCDEV', type: 'L', slots: ['SAT-P3'], rooms: ['PJ-201'], faculty: ['CSE-ARP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-P-SAT-P4', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5B2', allot: 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM', type: 'P', slots: ['SAT-P4', 'SAT-P5'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-SVA', 'CSE-MJ', 'CSE-SGG'], batches: ['CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5B2-23CS5PCOOM-B4']}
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


// 5B3 [5N] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-L-MON-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', type: 'L', slots: ['MON-P4'], rooms: ['PJ-206'], faculty: ['CSE-RM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-L-MON-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', type: 'L', slots: ['MON-P5'], rooms: ['PJ-206'], faculty: ['CSE-MJ'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-P-MON-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['OTHER-LAB1-2'], faculty: ['CSE-MJ', 'CSE-SVA', 'CSE-BSS', 'CSE-YGM'], batches: ['CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX-P-TUE-P5', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX', type: 'P', slots: ['TUE-P5', 'TUE-P6'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-VS', 'CSE-PCV'], batches: ['CSE-UG-2026-27-S5-5B3-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5B3-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM-L-TUE-P7', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCOOM', type: 'L', slots: ['TUE-P7'], rooms: ['PJ-205'], faculty: ['CSE-MJ'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-L-TUE-P8', name: 'AI', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', type: 'L', slots: ['TUE-P8'], rooms: ['PJ-205'], faculty: ['CSE-PCH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-A-WED-P4', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5B3', allot: null, type: 'A', slots: ['WED-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-P-WED-P5', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', type: 'P', slots: ['WED-P5', 'WED-P6'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-RM', 'CSE-AHM', 'CSE-MRN', 'CSE-MRP'], batches: ['CSE-UG-2026-27-S5-5B3-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCDEV-T-WED-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCDEV', type: 'T', slots: ['WED-P7', 'WED-P8'], rooms: ['PJ-201'], faculty: ['CSE-MNH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCDEV-L-THU-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCDEV', type: 'L', slots: ['THU-P5'], rooms: ['PJ-102'], faculty: ['CSE-MNH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-L-THU-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', type: 'L', slots: ['THU-P6'], rooms: ['PJ-102'], faculty: ['CSE-RM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-P-THU-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['PJ-LAB502'], faculty: ['CSE-PCH', 'CSE-KTJ', 'CSE-STL'], batches: ['CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-L-FRI-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', type: 'L', slots: ['FRI-P4'], rooms: ['PJ-205'], faculty: ['CSE-PCH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-P-FRI-P5', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS', type: 'P', slots: ['FRI-P5', 'FRI-P6'], rooms: ['PJ-LAB501'], faculty: ['CSE-PCH', 'CSE-AMS', 'CSE-RM', 'CSE-VS'], batches: ['CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5B3-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON-L-FRI-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCCON', type: 'L', slots: ['FRI-P7'], rooms: ['PJ-201'], faculty: ['CSE-RM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCDEV-L-SAT-P4', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCDEV', type: 'L', slots: ['SAT-P4'], rooms: ['PJ-206'], faculty: ['CSE-MNH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN-L-SAT-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5B3', allot: 'CSE-UG-2026-27-S5-5B3-23CS5PCAIN', type: 'L', slots: ['SAT-P5'], rooms: ['PJ-206'], faculty: ['CSE-PCH'], batches: []}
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


// 5B4 [5Q] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-L-MON-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', type: 'L', slots: ['MON-P4'], rooms: ['PJ-102'], faculty: ['CSE-PCH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCDEV-L-MON-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCDEV', type: 'L', slots: ['MON-P5'], rooms: ['PJ-102'], faculty: ['CSE-KBK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-P-MON-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['PJ-LAB502'], faculty: ['CSE-PCH', 'CSE-MRN', 'CSE-KTJ'], batches: ['CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-L-TUE-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-206'], faculty: ['CSE-RM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-L-TUE-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-206'], faculty: ['CSE-PCH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-P-TUE-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['OTHER-LAB1-2'], faculty: ['CSE-RM', 'CSE-STL', 'CSE-FAS'], batches: ['CSE-UG-2026-27-S5-5B4-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-L-WED-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', type: 'L', slots: ['WED-P4'], rooms: ['PJ-204'], faculty: ['CSE-MJ'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCDEV-T-WED-P5', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCDEV', type: 'T', slots: ['WED-P5', 'WED-P6'], rooms: ['PJ-204'], faculty: ['CSE-KBK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-P-WED-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-MJ', 'CSE-MAT', 'CSE-RM', 'CSE-YGM'], batches: ['CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-P-THU-P5', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS', type: 'P', slots: ['THU-P5', 'THU-P6'], rooms: ['OTHER-LAB-3'], faculty: ['CSE-AMS', 'CSE-MJ', 'CSE-STL', 'CSE-FAS'], batches: ['CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5B4-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM-L-THU-P7', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCOOM', type: 'L', slots: ['THU-P7'], rooms: ['PJ-201'], faculty: ['CSE-MJ'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-L-FRI-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', type: 'L', slots: ['FRI-P4'], rooms: ['PJ-102'], faculty: ['CSE-RM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX-P-FRI-P5', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX', type: 'P', slots: ['FRI-P5', 'FRI-P6'], rooms: ['OTHER-CSDS-LAB2'], faculty: ['CSE-KTJ', 'CSE-MAT'], batches: ['CSE-UG-2026-27-S5-5B4-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5B4-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN-L-FRI-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCAIN', type: 'L', slots: ['FRI-P7'], rooms: ['PJ-205'], faculty: ['CSE-PCH'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON-L-SAT-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCCON', type: 'L', slots: ['SAT-P4'], rooms: ['PJ-102'], faculty: ['CSE-RM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-23CS5PCDEV-L-SAT-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B4', allot: 'CSE-UG-2026-27-S5-5B4-23CS5PCDEV', type: 'L', slots: ['SAT-P5'], rooms: ['PJ-102'], faculty: ['CSE-KBK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B4-A-SAT-P6', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5B4', allot: null, type: 'A', slots: ['SAT-P6'], rooms: [], faculty: [], batches: []}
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


// 5B5 [5V] - 19 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-L-MON-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', type: 'L', slots: ['MON-P4'], rooms: ['PJ-205'], faculty: ['CSE-YGM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-L-MON-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', type: 'L', slots: ['MON-P5'], rooms: ['PJ-205'], faculty: ['CSE-KOS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-P-MON-P7', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['PJ-LAB501'], faculty: ['CSE-ASG', 'CSE-SGG', 'CSE-FAS', 'CSE-SVH'], batches: ['CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5B5-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-L-TUE-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-204'], faculty: ['CSE-KOS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCDEV-L-TUE-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCDEV', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-204'], faculty: ['CSE-KBK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-P-TUE-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['PJ-LAB501'], faculty: ['CSE-YGM', 'CSE-SVH', 'CSE-MAT'], batches: ['CSE-UG-2026-27-S5-5B5-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-P-WED-P4', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', type: 'P', slots: ['WED-P4', 'WED-P5'], rooms: ['PJ-LAB502'], faculty: ['CSE-MAT', 'CSE-SWS', 'CSE-SVH', 'CSE-ARP'], batches: ['CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-L-WED-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', type: 'L', slots: ['WED-P6'], rooms: ['PJ-303'], faculty: ['CSE-YGM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX-P-WED-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['OTHER-LAB-1'], faculty: ['CSE-SGG', 'CSE-MRN'], batches: ['CSE-UG-2026-27-S5-5B5-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5B5-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-L-THU-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', type: 'L', slots: ['THU-P5'], rooms: ['PJ-201'], faculty: ['CSE-MAT'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCDEV-L-THU-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCDEV', type: 'L', slots: ['THU-P6'], rooms: ['PJ-201'], faculty: ['CSE-KBK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-P-THU-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['PJ-LAB501'], faculty: ['CSE-KOS', 'CSE-SWS', 'CSE-FAS'], batches: ['CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN-L-FRI-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCAIN', type: 'L', slots: ['FRI-P4'], rooms: ['PJ-204'], faculty: ['CSE-KOS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCDEV-T-FRI-P5', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCDEV', type: 'T', slots: ['FRI-P5', 'FRI-P6'], rooms: ['PJ-204'], faculty: ['CSE-KBK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON-L-FRI-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCCON', type: 'L', slots: ['FRI-P7'], rooms: ['PJ-102'], faculty: ['CSE-YGM'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM-L-FRI-P8', name: 'OOM', section: 'CSE-UG-2026-27-S5-5B5', allot: 'CSE-UG-2026-27-S5-5B5-23CS5PCOOM', type: 'L', slots: ['FRI-P8'], rooms: ['PJ-102'], faculty: ['CSE-MAT'], batches: []}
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
