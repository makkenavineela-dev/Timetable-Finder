// =====================================================================
// Cluster D, semester 5: 5D1 [5B], 5D2 [5I], 5D3 [5L], 5D4 [5S], 5D5 [5U]
// Generated from data/cluster_D_sem5.txt by tools/build_cypher_from_text.py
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
//   - 5D1 PE on MON 13:05 has no room in the timetable.
//   - Room 'ISE-SH': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5D1 PE on TUE 11:15 has no room in the timetable.
//   - 5D1: the Seminar / Workshop / Proctor Meet on THU is printed in the tea break (10:45-11:15), which is not a period, so it is left out.
//   - 5D1 PE on THU 11:15 has no room in the timetable.
//   - Room 'LAB-2': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5D2 PE on MON 13:05 has no room in the timetable.
//   - 5D2 PE on TUE 11:15 has no room in the timetable.
//   - Room 'BSN-PG LAB': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5D2 PE on THU 11:15 has no room in the timetable.
//   - Room 'LAB-SH': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - Room 'AIDS-LAB': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5D3 PE on MON 13:05 has no room in the timetable.
//   - 5D3 PE on TUE 11:15 has no room in the timetable.
//   - 5D3 PE on THU 11:15 has no room in the timetable.
//   - 5D4 PE on MON 13:05 has no room in the timetable.
//   - 5D4 PE on TUE 11:15 has no room in the timetable.
//   - 5D4 PE on THU 11:15 has no room in the timetable.
//   - Room 'LAB1-2': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - 5D5 PE on MON 13:05 has no room in the timetable.
//   - 5D5: the Seminar / Workshop / Proctor Meet on TUE is printed in the tea break (10:45-11:15), which is not a period, so it is left out.
//   - 5D5 PE on TUE 11:15 has no room in the timetable.
//   - 5D5 PE on THU 11:15 has no room in the timetable.
//   - Copied by hand from the timetable; course codes and L-T-P are the same as cluster E.
//   - PE is an elective slot (no teacher), Mini Project is not timetabled, CC LAB is the lab of the AE course. EVS (1-0-0) has no session in the PDF, so it has no class yet.
//   - Faculty are identified by the initials printed in the timetable; a teacher with the same initials in another cluster is the same person. Where only initials are given, the name is the initials.
//   - Rooms: numbers such as 403 or PJ-106 are placed in block PJ on the floor of the first digit; named rooms (LAB-SH, ISE-SH, 2F LAB 4, PG-EI1, ...) are kept as written in block OTHER.
//   - Schedules: 5D1 follows A, 5D2 follows A, 5D3 follows A, 5D4 follows A, 5D5 follows A. A: tea 10:45-11:15, lunch 14:00-14:55. B: tea 09:50-10:20, lunch 13:05-14:00. C: tea 09:50-10:20, lunch 14:00-14:55.
// =====================================================================


// ---------- 0. Clean-up of what this file replaces ----------

MATCH (cl:Class)-[:FOR_SECTION]->(s:Section)
WHERE s.id IN ['CSE-UG-2026-27-S5-5D1', 'CSE-UG-2026-27-S5-5D2', 'CSE-UG-2026-27-S5-5D3', 'CSE-UG-2026-27-S5-5D4', 'CSE-UG-2026-27-S5-5D5']
DETACH DELETE cl;

MATCH (s:Section)-[:HAS_ALLOTMENT]->(a:Allotment)
WHERE s.id IN ['CSE-UG-2026-27-S5-5D1', 'CSE-UG-2026-27-S5-5D2', 'CSE-UG-2026-27-S5-5D3', 'CSE-UG-2026-27-S5-5D4', 'CSE-UG-2026-27-S5-5D5']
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
MERGE (fc:FacultyCluster {id:'CSE-D'})
  SET fc.name = 'D'
MERGE (d)-[:HAS_FACULTY_CLUSTER]->(fc);


// ---------- 2. Sections, and the bell schedule (time grid) they follow ----------

MATCH (sem:Semester {id:'CSE-UG-2026-27-S5'}), (fc:FacultyCluster {id:'CSE-D'})
UNWIND [['CSE-UG-2026-27-S5-5D1', '5D1', '5B', 'A'], ['CSE-UG-2026-27-S5-5D2', '5D2', '5I', 'A'], ['CSE-UG-2026-27-S5-5D3', '5D3', '5L', 'A'], ['CSE-UG-2026-27-S5-5D4', '5D4', '5S', 'A'], ['CSE-UG-2026-27-S5-5D5', '5D5', '5U', 'A']] AS s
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

UNWIND [['PJ', 'PJ-F1', 1, 'PJ-104', '104', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-ISE-SH', 'ISE-SH', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-214', '214', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-213', '213', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-215', '215', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB-2', 'LAB-2', 'LAB'], ['OTHER', 'OTHER-F0', 0, 'OTHER-BSN-PG-LAB', 'BSN-PG LAB', 'LAB'], ['PJ', 'PJ-F4', 4, 'PJ-406', '406', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB-SH', 'LAB-SH', 'LAB'], ['OTHER', 'OTHER-F0', 0, 'OTHER-AIDS-LAB', 'AIDS-LAB', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-210', '210', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-209', '209', 'CLASSROOM'], ['PJ', 'PJ-F5', 5, 'PJ-LAB501', 'LAB 501', 'LAB'], ['PJ', 'PJ-F6', 6, 'PJ-607', '607', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB1-2', 'LAB1-2', 'LAB'], ['PJ', 'PJ-F5', 5, 'PJ-502', '502', 'CLASSROOM'], ['PJ', 'PJ-F5', 5, 'PJ-LAB504', 'LAB 504', 'LAB'], ['PJ', 'PJ-F1', 1, 'PJ-102', '102', 'CLASSROOM'], ['PJ', 'PJ-F6', 6, 'PJ-605', '605', 'CLASSROOM']] AS r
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

UNWIND [['CSE-SPC', 'SPC', 'Dr. Swetha P C', 'CSE', true], ['CSE-KVN', 'KVN', 'Dr. Kayarvizhy N', 'CSE', true], ['CSE-SHK', 'SHK', 'Prof. Shruthi K', 'CSE', true], ['CSE-KSS', 'KSS', 'Dr. Shwetha K S', 'CSE', true], ['CSE-AP', 'AP', 'Prof. Amith Pradhan', 'CSE', true], ['CSE-NK', 'NK', 'Prof. Nishmitha K', 'CSE', true], ['CSE-RKB', 'RKB', null, 'CSE', true], ['CSE-SHR', 'SHR', 'Prof. Shwetha H R', 'CSE', true], ['CSE-SRN', 'SRN', null, 'CSE', true], ['CSE-VJK', 'VJK', 'Prof. Varshini J K', 'CSE', true], ['CSE-SAH', 'SAH', null, 'CSE', true], ['CSE-RGS', 'RGS', null, 'CSE', true], ['CSE-RAD', 'RAD', 'Prof. Radhika A D', 'CSE', true], ['CSE-VA', 'VA', 'Dr. Vanisri Arun', 'CSE', true], ['CSE-ARC', 'ARC', 'Prof. Antara R C', 'CSE', true], ['CSE-SMR', 'SMR', null, 'CSE', true], ['CSE-VAG', 'VAG', 'Prof. Vagdevi V', 'CSE', true], ['CSE-ANU', 'ANU', 'Prof. S Anusha', 'CSE', true], ['CSE-RP', 'RP', 'Prof. Rashmi Basavaraj Paruti', 'CSE', true], ['CSE-MNM', 'MNM', 'Prof. Mohan M', 'CSE', true], ['CSE-BPA', 'BPA', null, 'CSE', true], ['CSE-VAJ', 'VAJ', null, 'CSE', true], ['CSE-TFS', 'TFS', 'Prof. T Frinkly Sathanga Shanija', 'CSE', true], ['CSE-NRM', 'NRM', null, 'CSE', true], ['CSE-SNP', 'SNP', 'Prof. Sneha P', 'CSE', true], ['CSE-PMN', 'PMN', 'Prof. Pavithra M N', 'CSE', true], ['CSE-CR', 'CR', 'Dr. Chaitra R', 'CSE', true], ['CSE-ST', 'ST', 'Dr. Shobha T', 'CSE', true], ['CSE-RV', 'RV', 'Prof. Rohith Vaidya K', 'CSE', true], ['CSE-STL', 'STL', null, 'CSE', true], ['CSE-NAS', 'NAS', 'Prof. Navyashree S', 'CSE', true], ['CSE-SAK', 'SAK', null, 'CSE', true], ['CSE-PRS', 'PRS', null, 'CSE', true], ['CSE-STS', 'STS', 'Prof. Swetha S', 'CSE', true], ['CSE-SCS', 'SCS', null, 'CSE', true], ['CSE-ANS', 'ANS', null, 'CSE', true], ['CSE-MYG', 'MYG', null, 'CSE', true]] AS f
MATCH (d:Department {id: f[3]})
MERGE (fac:Faculty {id: f[0]})
  SET fac.initials = f[1], fac.name = coalesce(f[2], fac.name, f[1])
MERGE (fac)-[:WORKS_IN]->(d)
WITH fac, f WHERE f[4]
MATCH (fc:FacultyCluster {id:'CSE-D'})
MERGE (fc)-[:HAS_FACULTY]->(fac);


// ---------- 6. Allotments: every course of the semester given to every section, with its teacher ----------

UNWIND [{id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5PCOOM', teacher: 'CSE-SPC'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5PCDEV', teacher: 'CSE-KVN'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5PCAIN', teacher: 'CSE-SHK'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5PCCON', teacher: 'CSE-KSS'}, {id: 'CSE-UG-2026-27-S5-5D1-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5D1', course: '23CV5HSEVS', teacher: 'CSE-AP'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5BSBIS', teacher: 'CSE-NK'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5D1', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5PCOOM', teacher: 'CSE-SPC'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5PCDEV', teacher: 'CSE-KVN'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5PCAIN', teacher: 'CSE-RP'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5PCCON', teacher: 'CSE-KSS'}, {id: 'CSE-UG-2026-27-S5-5D2-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5D2', course: '23CV5HSEVS', teacher: 'CSE-MNM'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5BSBIS', teacher: 'CSE-NK'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5D2', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5PCOOM', teacher: 'CSE-PMN'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5PCDEV', teacher: 'CSE-CR'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5PCAIN', teacher: 'CSE-ST'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5PCCON', teacher: 'CSE-RV'}, {id: 'CSE-UG-2026-27-S5-5D3-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5D3', course: '23CV5HSEVS', teacher: 'CSE-CR'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5BSBIS', teacher: 'CSE-ANU'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5D3', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5PCOOM', teacher: 'CSE-PMN'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5PCDEV', teacher: 'CSE-CR'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5PCAIN', teacher: 'CSE-ST'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5PCCON', teacher: 'CSE-RV'}, {id: 'CSE-UG-2026-27-S5-5D4-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5D4', course: '23CV5HSEVS', teacher: 'CSE-RP'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5BSBIS', teacher: 'CSE-SHR'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5D4', course: '23CS5PWMIP', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5PCOOM', teacher: 'CSE-SHR'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCDEV', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5PCDEV', teacher: 'CSE-VA'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5PCAIN', teacher: 'CSE-SHK'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5PCCON', teacher: 'CSE-ANU'}, {id: 'CSE-UG-2026-27-S5-5D5-23CV5HSEVS', section: 'CSE-UG-2026-27-S5-5D5', course: '23CV5HSEVS', teacher: 'CSE-SNP'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5BSBIS', teacher: 'CSE-SPC'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5SPEXXX', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5SPEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5SAEXXX', teacher: null}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PWMIP', section: 'CSE-UG-2026-27-S5-5D5', course: '23CS5PWMIP', teacher: null}] AS x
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

UNWIND [{id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', name: 'B1', faculty: 'CSE-SHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', name: 'B2', faculty: 'CSE-RKB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', name: 'B3', faculty: 'CSE-SHR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', name: 'B4', faculty: 'CSE-SHR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', name: 'B1', faculty: 'CSE-KSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', name: 'B2', faculty: 'CSE-SRN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', name: 'B3', faculty: 'CSE-VJK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', name: 'B4', faculty: 'CSE-VJK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', name: 'B1', faculty: 'CSE-SPC', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', name: 'B2', faculty: 'CSE-SAH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', name: 'B3', faculty: 'CSE-RGS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', name: 'B4', faculty: 'CSE-RAD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX', name: 'B1', faculty: 'CSE-VA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX', name: 'B2', faculty: 'CSE-ARC', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS', name: 'B1', faculty: 'CSE-NK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS', name: 'B2', faculty: 'CSE-SMR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS', name: 'B3', faculty: 'CSE-VAG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS', name: 'B4', faculty: 'CSE-ANU', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', name: 'B1', faculty: 'CSE-KSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', name: 'B2', faculty: 'CSE-BPA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', name: 'B3', faculty: 'CSE-VAJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', name: 'B4', faculty: 'CSE-TFS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', name: 'B1', faculty: 'CSE-SPC', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', name: 'B2', faculty: 'CSE-SHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', name: 'B3', faculty: 'CSE-RP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', name: 'B4', faculty: 'CSE-NRM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS', name: 'B1', faculty: 'CSE-NK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS', name: 'B2', faculty: 'CSE-VAJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS', name: 'B3', faculty: 'CSE-SNP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS', name: 'B4', faculty: 'CSE-VJK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', name: 'B1', faculty: 'CSE-RP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', name: 'B2', faculty: 'CSE-NK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', name: 'B3', faculty: 'CSE-VAG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', name: 'B4', faculty: 'CSE-SHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX', name: 'B1', faculty: 'CSE-VJK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX', name: 'B2', faculty: 'CSE-VAG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', name: 'B1', faculty: 'CSE-PMN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', name: 'B2', faculty: 'CSE-ARC', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', name: 'B3', faculty: 'CSE-NK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', name: 'B4', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX', name: 'B1', faculty: 'CSE-VAG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX', name: 'B2', faculty: 'CSE-NAS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', name: 'B1', faculty: 'CSE-RV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', name: 'B2', faculty: 'CSE-SMR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', name: 'B3', faculty: 'CSE-SNP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', name: 'B4', faculty: 'CSE-MNM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', name: 'B1', faculty: 'CSE-ST', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', name: 'B2', faculty: 'CSE-RV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', name: 'B3', faculty: 'CSE-SHR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', name: 'B4', faculty: 'CSE-RAD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS', name: 'B1', faculty: 'CSE-ANU', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS', name: 'B2', faculty: 'CSE-NRM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS', name: 'B3', faculty: 'CSE-TFS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS', name: 'B4', faculty: 'CSE-PMN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', name: 'B1', faculty: 'CSE-RV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', name: 'B2', faculty: 'CSE-KSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', name: 'B3', faculty: 'CSE-RP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', name: 'B4', faculty: 'CSE-NK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS', name: 'B1', faculty: 'CSE-SHR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS', name: 'B2', faculty: 'CSE-SAK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS', name: 'B3', faculty: 'CSE-VA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS', name: 'B4', faculty: 'CSE-TFS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', name: 'B1', faculty: 'CSE-PMN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', name: 'B2', faculty: 'CSE-NK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', name: 'B3', faculty: 'CSE-PMN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', name: 'B4', faculty: 'CSE-NK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', name: 'B1', faculty: 'CSE-ST', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', name: 'B2', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', name: 'B3', faculty: 'CSE-VAJ', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', name: 'B4', faculty: 'CSE-TFS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX', name: 'B1', faculty: 'CSE-TFS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX', name: 'B2', faculty: 'CSE-STS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX-B1', allot: 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX', name: 'B1', faculty: 'CSE-RAD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX-B2', allot: 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX', name: 'B2', faculty: 'CSE-VAG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B1', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', name: 'B1', faculty: 'CSE-SHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B2', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', name: 'B2', faculty: 'CSE-RKB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B3', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', name: 'B3', faculty: 'CSE-SCS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B4', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', name: 'B4', faculty: 'CSE-VAG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B1', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', name: 'B1', faculty: 'CSE-SHR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B2', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', name: 'B2', faculty: 'CSE-ANS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B3', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', name: 'B3', faculty: 'CSE-MNM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B4', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', name: 'B4', faculty: 'CSE-SAK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-B1', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', name: 'B1', faculty: 'CSE-ANU', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-B2', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', name: 'B2', faculty: 'CSE-MYG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-B3', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', name: 'B3', faculty: 'CSE-RP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-B4', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', name: 'B4', faculty: 'CSE-RV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B1', allot: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS', name: 'B1', faculty: 'CSE-SPC', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B2', allot: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS', name: 'B2', faculty: 'CSE-TFS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B3', allot: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS', name: 'B3', faculty: 'CSE-MYG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B4', allot: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS', name: 'B4', faculty: 'CSE-BPA', type: 'LAB'}] AS x
MATCH (a:Allotment {id: x.allot}), (f:Faculty {id: x.faculty})
MERGE (b:Batch {id: x.id})
  SET b.name = x.name, b.type = x.type
MERGE (a)-[:HAS_BATCH]->(b)
MERGE (b)-[:ASSIGNED_TO]->(f);


// ---------- 8. Classes: lectures, tutorials, labs, elective slots and activities ----------
// type: L lecture, T tutorial, P lab, A activity. Periods are of the time grid each section follows.
// A lab is taken by every batch with its own faculty.


// 5D1 [5B] - 19 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-L-MON-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', type: 'L', slots: ['MON-P4'], rooms: ['PJ-104'], faculty: ['CSE-SPC'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCDEV-L-MON-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCDEV', type: 'L', slots: ['MON-P5'], rooms: ['PJ-104'], faculty: ['CSE-KVN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-P-MON-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-SHK', 'CSE-RKB', 'CSE-SHR'], batches: ['CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-L-TUE-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-214'], faculty: ['CSE-SHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-L-TUE-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-214'], faculty: ['CSE-KSS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-P-TUE-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-KSS', 'CSE-SRN', 'CSE-VJK'], batches: ['CSE-UG-2026-27-S5-5D1-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-L-WED-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', type: 'L', slots: ['WED-P4'], rooms: ['PJ-213'], faculty: ['CSE-SHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-L-WED-P5', name: 'CN', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', type: 'L', slots: ['WED-P5'], rooms: ['PJ-213'], faculty: ['CSE-KSS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-L-WED-P6', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', type: 'L', slots: ['WED-P6'], rooms: ['PJ-213'], faculty: ['CSE-SPC'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-P-WED-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-SPC', 'CSE-SAH', 'CSE-RGS', 'CSE-RAD'], batches: ['CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5D1-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCDEV-T-THU-P5', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCDEV', type: 'T', slots: ['THU-P5', 'THU-P6'], rooms: ['PJ-215'], faculty: ['CSE-KVN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX-P-THU-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-VA', 'CSE-ARC'], batches: ['CSE-UG-2026-27-S5-5D1-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5D1-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON-L-FRI-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCCON', type: 'L', slots: ['FRI-P4'], rooms: ['PJ-214'], faculty: ['CSE-KSS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCDEV-L-FRI-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCDEV', type: 'L', slots: ['FRI-P5'], rooms: ['PJ-214'], faculty: ['CSE-KVN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN-L-FRI-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5PCAIN', type: 'L', slots: ['FRI-P6'], rooms: ['PJ-214'], faculty: ['CSE-SHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-P-FRI-P7', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5D1', allot: 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS', type: 'P', slots: ['FRI-P7', 'FRI-P8'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-NK', 'CSE-SMR', 'CSE-VAG', 'CSE-ANU'], batches: ['CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5D1-23CS5BSBIS-B4']}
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


// 5D2 [5I] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-P-MON-P4', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', type: 'P', slots: ['MON-P4', 'MON-P5'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-KSS', 'CSE-BPA', 'CSE-VAJ', 'CSE-TFS'], batches: ['CSE-UG-2026-27-S5-5D2-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCDEV-L-MON-P7', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCDEV', type: 'L', slots: ['MON-P7'], rooms: ['PJ-213'], faculty: ['CSE-KVN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-L-TUE-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-215'], faculty: ['CSE-SPC'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCDEV-L-TUE-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCDEV', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-215'], faculty: ['CSE-KVN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-P-TUE-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', type: 'P', slots: ['TUE-P7', 'TUE-P8'], rooms: ['OTHER-BSN-PG-LAB'], faculty: ['CSE-SPC', 'CSE-SHK', 'CSE-RP', 'CSE-NRM'], batches: ['CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCDEV-T-WED-P4', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCDEV', type: 'T', slots: ['WED-P4', 'WED-P5'], rooms: ['PJ-214'], faculty: ['CSE-KVN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-L-WED-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', type: 'L', slots: ['WED-P6'], rooms: ['PJ-214'], faculty: ['CSE-RP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-L-WED-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', type: 'L', slots: ['WED-P7'], rooms: ['PJ-214'], faculty: ['CSE-KSS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-L-THU-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', type: 'L', slots: ['THU-P5'], rooms: ['PJ-214'], faculty: ['CSE-RP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-L-THU-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', type: 'L', slots: ['THU-P6'], rooms: ['PJ-214'], faculty: ['CSE-KSS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM-L-THU-P7', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCOOM', type: 'L', slots: ['THU-P7'], rooms: ['PJ-214'], faculty: ['CSE-SPC'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-P-FRI-P4', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS', type: 'P', slots: ['FRI-P4', 'FRI-P5'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-NK', 'CSE-VAJ', 'CSE-SNP', 'CSE-VJK'], batches: ['CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5D2-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON-L-FRI-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCCON', type: 'L', slots: ['FRI-P6'], rooms: ['PJ-406'], faculty: ['CSE-KSS'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-L-FRI-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', type: 'L', slots: ['FRI-P7'], rooms: ['PJ-214'], faculty: ['CSE-RP'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-A-FRI-P8', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5D2', allot: null, type: 'A', slots: ['FRI-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-P-SAT-P2', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN', type: 'P', slots: ['SAT-P2', 'SAT-P3'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-RP', 'CSE-NK', 'CSE-VAG', 'CSE-SHK'], batches: ['CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5D2-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX-P-SAT-P4', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5D2', allot: 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX', type: 'P', slots: ['SAT-P4', 'SAT-P5'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-VJK', 'CSE-VAG'], batches: ['CSE-UG-2026-27-S5-5D2-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5D2-23CS5SAEXXX-B2']}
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


// 5D3 [5L] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-P-MON-P4', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', type: 'P', slots: ['MON-P4', 'MON-P5'], rooms: ['OTHER-AIDS-LAB'], faculty: ['CSE-PMN', 'CSE-ARC', 'CSE-NK', 'CSE-STL'], batches: ['CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-L-MON-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', type: 'L', slots: ['MON-P7'], rooms: ['PJ-210'], faculty: ['CSE-ST'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-L-TUE-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-104'], faculty: ['CSE-ST'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCDEV-L-TUE-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCDEV', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-104'], faculty: ['CSE-CR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-L-TUE-P7', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', type: 'L', slots: ['TUE-P7'], rooms: ['PJ-209'], faculty: ['CSE-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-L-TUE-P8', name: 'CN', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', type: 'L', slots: ['TUE-P8'], rooms: ['PJ-209'], faculty: ['CSE-RV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM-L-WED-P4', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCOOM', type: 'L', slots: ['WED-P4'], rooms: ['PJ-210'], faculty: ['CSE-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCDEV-T-WED-P5', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCDEV', type: 'T', slots: ['WED-P5', 'WED-P6'], rooms: ['PJ-210'], faculty: ['CSE-CR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX-P-WED-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['PJ-LAB501'], faculty: ['CSE-VAG', 'CSE-NAS'], batches: ['CSE-UG-2026-27-S5-5D3-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5D3-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-A-THU-P5', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5D3', allot: null, type: 'A', slots: ['THU-P5'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCDEV-L-THU-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCDEV', type: 'L', slots: ['THU-P6'], rooms: ['PJ-607'], faculty: ['CSE-CR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-P-THU-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-RV', 'CSE-SMR', 'CSE-SNP', 'CSE-MNM'], batches: ['CSE-UG-2026-27-S5-5D3-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-L-FRI-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', type: 'L', slots: ['FRI-P5'], rooms: ['PJ-213'], faculty: ['CSE-ST'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-L-FRI-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', type: 'L', slots: ['FRI-P6'], rooms: ['PJ-213'], faculty: ['CSE-RV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-P-FRI-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN', type: 'P', slots: ['FRI-P7', 'FRI-P8'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-ST', 'CSE-RV', 'CSE-SHR', 'CSE-RAD'], batches: ['CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5D3-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-P-SAT-P2', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS', type: 'P', slots: ['SAT-P2', 'SAT-P3'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-ANU', 'CSE-NRM', 'CSE-TFS', 'CSE-PMN'], batches: ['CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5D3-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON-L-SAT-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5D3', allot: 'CSE-UG-2026-27-S5-5D3-23CS5PCCON', type: 'L', slots: ['SAT-P4'], rooms: ['PJ-209'], faculty: ['CSE-RV'], batches: []}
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


// 5D4 [5S] - 20 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-L-MON-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', type: 'L', slots: ['MON-P4'], rooms: ['PJ-215'], faculty: ['CSE-ST'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCDEV-L-MON-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCDEV', type: 'L', slots: ['MON-P5'], rooms: ['PJ-215'], faculty: ['CSE-CR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-P-MON-P7', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-RV', 'CSE-KSS', 'CSE-RP', 'CSE-NK'], batches: ['CSE-UG-2026-27-S5-5D4-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-L-TUE-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-213'], faculty: ['CSE-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-L-TUE-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-213'], faculty: ['CSE-RV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-L-TUE-P7', name: 'AI', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', type: 'L', slots: ['TUE-P7'], rooms: ['PJ-210'], faculty: ['CSE-ST'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-P-WED-P4', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS', type: 'P', slots: ['WED-P4', 'WED-P5'], rooms: ['OTHER-ISE-SH'], faculty: ['CSE-SHR', 'CSE-SAK', 'CSE-VA', 'CSE-TFS'], batches: ['CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5D4-23CS5BSBIS-B4']},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-L-WED-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', type: 'L', slots: ['WED-P6'], rooms: ['PJ-215'], faculty: ['CSE-RV'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-P-WED-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-PMN', 'CSE-NK'], batches: ['CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM-L-THU-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCOOM', type: 'L', slots: ['THU-P5'], rooms: ['PJ-104'], faculty: ['CSE-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-L-THU-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', type: 'L', slots: ['THU-P6'], rooms: ['PJ-104'], faculty: ['CSE-ST'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-P-THU-P7', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN', type: 'P', slots: ['THU-P7', 'THU-P8'], rooms: ['OTHER-LAB1-2'], faculty: ['CSE-ST', 'CSE-PRS', 'CSE-VAJ', 'CSE-TFS'], batches: ['CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5D4-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5D4-A-FRI-P4', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S5-5D4', allot: null, type: 'A', slots: ['FRI-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX-P-FRI-P5', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX', type: 'P', slots: ['FRI-P5', 'FRI-P6'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-TFS', 'CSE-STS'], batches: ['CSE-UG-2026-27-S5-5D4-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5D4-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCDEV-T-FRI-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCDEV', type: 'T', slots: ['FRI-P7', 'FRI-P8'], rooms: ['PJ-502'], faculty: ['CSE-CR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCDEV-L-SAT-P2', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCDEV', type: 'L', slots: ['SAT-P2'], rooms: ['PJ-210'], faculty: ['CSE-CR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON-L-SAT-P3', name: 'CN', section: 'CSE-UG-2026-27-S5-5D4', allot: 'CSE-UG-2026-27-S5-5D4-23CS5PCCON', type: 'L', slots: ['SAT-P3'], rooms: ['PJ-210'], faculty: ['CSE-RV'], batches: []}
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


// 5D5 [5U] - 19 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-L-MON-P4', name: 'AI', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', type: 'L', slots: ['MON-P4'], rooms: ['PJ-213'], faculty: ['CSE-SHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-L-MON-P5', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', type: 'L', slots: ['MON-P5'], rooms: ['PJ-213'], faculty: ['CSE-SHR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5SPEXXX-L-MON-P6', name: 'PE', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5SPEXXX', type: 'L', slots: ['MON-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX-P-MON-P7', name: 'CC Lab', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX', type: 'P', slots: ['MON-P7', 'MON-P8'], rooms: ['PJ-LAB504'], faculty: ['CSE-RAD', 'CSE-VAG'], batches: ['CSE-UG-2026-27-S5-5D5-23CS5SAEXXX-B1', 'CSE-UG-2026-27-S5-5D5-23CS5SAEXXX-B2']},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5SPEXXX-L-TUE-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5SPEXXX', type: 'L', slots: ['TUE-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCDEV-L-TUE-P5', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCDEV', type: 'L', slots: ['TUE-P5'], rooms: ['PJ-210'], faculty: ['CSE-VA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-L-TUE-P6', name: 'AI', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', type: 'L', slots: ['TUE-P6'], rooms: ['PJ-210'], faculty: ['CSE-SHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-L-WED-P4', name: 'CN', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', type: 'L', slots: ['WED-P4'], rooms: ['PJ-102'], faculty: ['CSE-ANU'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-P-WED-P5', name: 'AI Lab', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', type: 'P', slots: ['WED-P5', 'WED-P6'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-SHK', 'CSE-RKB', 'CSE-SCS', 'CSE-VAG'], batches: ['CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B1', 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B2', 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B3', 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-B4']},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-P-WED-P7', name: 'OOM Lab', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', type: 'P', slots: ['WED-P7', 'WED-P8'], rooms: ['PJ-LAB504'], faculty: ['CSE-SHR', 'CSE-ANS', 'CSE-MNM', 'CSE-SAK'], batches: ['CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B1', 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B2', 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B3', 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-B4']},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5SPEXXX-L-THU-P4', name: 'PE', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5SPEXXX', type: 'L', slots: ['THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN-L-THU-P5', name: 'AI', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCAIN', type: 'L', slots: ['THU-P5'], rooms: ['PJ-605'], faculty: ['CSE-SHK'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCDEV-L-THU-P6', name: 'DEV', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCDEV', type: 'L', slots: ['THU-P6'], rooms: ['PJ-605'], faculty: ['CSE-VA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-L-THU-P7', name: 'CN', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', type: 'L', slots: ['THU-P7'], rooms: ['PJ-210'], faculty: ['CSE-ANU'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-P-FRI-P4', name: 'CN Lab', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', type: 'P', slots: ['FRI-P4', 'FRI-P5'], rooms: ['PJ-LAB504'], faculty: ['CSE-ANU', 'CSE-MYG', 'CSE-RP', 'CSE-RV'], batches: ['CSE-UG-2026-27-S5-5D5-23CS5PCCON-B1', 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-B2', 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-B3', 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-B4']},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON-L-FRI-P6', name: 'CN', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCCON', type: 'L', slots: ['FRI-P6'], rooms: ['PJ-210'], faculty: ['CSE-ANU'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCDEV-T-FRI-P7', name: 'DEV Tutorial', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCDEV', type: 'T', slots: ['FRI-P7', 'FRI-P8'], rooms: ['PJ-210'], faculty: ['CSE-VA'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM-L-SAT-P3', name: 'OOM', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5PCOOM', type: 'L', slots: ['SAT-P3'], rooms: ['PJ-215'], faculty: ['CSE-SHR'], batches: []},
  {id: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-P-SAT-P4', name: 'BIS Lab', section: 'CSE-UG-2026-27-S5-5D5', allot: 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS', type: 'P', slots: ['SAT-P4', 'SAT-P5'], rooms: ['OTHER-LAB-2'], faculty: ['CSE-SPC', 'CSE-TFS', 'CSE-MYG', 'CSE-BPA'], batches: ['CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B1', 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B2', 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B3', 'CSE-UG-2026-27-S5-5D5-23CS5BSBIS-B4']}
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
