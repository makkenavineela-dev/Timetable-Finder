// =====================================================================
// Cluster C, semester 3: 3C1 [3C], 3C2 [3H], 3C3 [3M], 3C4 [3R]
// Generated from data/cluster_C_sem3.txt by tools/build_cypher_from_text.py
// B.M.S. College of Engineering, Bangalore - 560019 - Department of Computer Science and Engineering
// September 2026 - December 2026, effective from 21/09/2026
//
// Run after 01_schema.cypher. All data files are loaded by:  cd backend  then  npm run load-data
//
// Block 0 is a clean-up. It deletes the classes, lab batches and allotments of the
// sections below, so that data loaded by an earlier version of this file cannot mix
// with this one. On an empty database it does nothing. Everything else uses MERGE
// and is safe to re-run.
//
// Decisions beyond what the sheets say:
//   - Room 'PG 6016': block and floor are not given. Placed in a block called OTHER (floor 0) as a CLASSROOM. Correct this if you know where it is.
//   - Room 'LAB-SH': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - Room '603A': block and floor are not given. Placed in a block called OTHER (floor 0) as a CLASSROOM. Correct this if you know where it is.
//   - Room '2F LAB 4': block, floor and type are not given. Placed in a block called OTHER (floor 0) as a LAB, because a lab session is held there. Correct this if you know where it is.
//   - Room 'PG 7001': block and floor are not given. Placed in a block called OTHER (floor 0) as a CLASSROOM. Correct this if you know where it is.
//   - Copied by hand from the timetable; course codes and L-T-P are the same as cluster E.
//   - DMS_T is the DMS tutorial (two periods). DIP-MATH (A)/(B) is the diploma-students' mathematics class, stored as an activity without course, room or teacher, like in cluster E. OOP LAB is the lab of OOP. Mathematics teachers have no initials in the timetable; theirs are made from the name (department MA).
//   - Faculty are identified by the initials printed in the timetable; a teacher with the same initials in another cluster is the same person. Where only initials are given, the name is the initials.
//   - Rooms: numbers such as 403 or PJ-106 are placed in block PJ on the floor of the first digit; named rooms (LAB-SH, ISE-SH, 2F LAB 4, PG-EI1, ...) are kept as written in block OTHER.
//   - Schedules: 3C1 follows B, 3C2 follows B, 3C3 follows B, 3C4 follows B. A: tea 10:45-11:15, lunch 14:00-14:55. B: tea 09:50-10:20, lunch 13:05-14:00. C: tea 09:50-10:20, lunch 14:00-14:55.
// =====================================================================


// ---------- 0. Clean-up of what this file replaces ----------

MATCH (cl:Class)-[:FOR_SECTION]->(s:Section)
WHERE s.id IN ['CSE-UG-2026-27-S3-3C1', 'CSE-UG-2026-27-S3-3C2', 'CSE-UG-2026-27-S3-3C3', 'CSE-UG-2026-27-S3-3C4']
DETACH DELETE cl;

MATCH (s:Section)-[:HAS_ALLOTMENT]->(a:Allotment)
WHERE s.id IN ['CSE-UG-2026-27-S3-3C1', 'CSE-UG-2026-27-S3-3C2', 'CSE-UG-2026-27-S3-3C3', 'CSE-UG-2026-27-S3-3C4']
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
MERGE (sem:Semester {id:'CSE-UG-2026-27-S3'})
  SET sem.number = 3, sem.term = 'ODD'
MERGE (ay)-[:HAS_SEMESTER]->(sem)
MERGE (fc:FacultyCluster {id:'CSE-C'})
  SET fc.name = 'C'
MERGE (d)-[:HAS_FACULTY_CLUSTER]->(fc);

MATCH (col:College {id:'BMSCE'})
UNWIND [['MA', 'Mathematics']] AS x
MERGE (d:Department {id: x[0]})
  SET d.name = x[1]
MERGE (col)-[:HAS_DEPARTMENT]->(d);


// ---------- 2. Sections, and the bell schedule (time grid) they follow ----------

MATCH (sem:Semester {id:'CSE-UG-2026-27-S3'}), (fc:FacultyCluster {id:'CSE-C'})
UNWIND [['CSE-UG-2026-27-S3-3C1', '3C1', '3C', 'B'], ['CSE-UG-2026-27-S3-3C2', '3C2', '3H', 'B'], ['CSE-UG-2026-27-S3-3C3', '3C3', '3M', 'B'], ['CSE-UG-2026-27-S3-3C4', '3C4', '3R', 'B']] AS s
MATCH (g:TimeGrid {id: s[3]})
MERGE (sec:Section {id: s[0]})
  SET sec.name = s[1], sec.code = s[2], sec.wef = date('2026-09-21')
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

UNWIND [['OTHER', 'OTHER-F0', 0, 'OTHER-PG-6016', 'PG 6016', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-208', '208', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-207', '207', 'CLASSROOM'], ['PJ', 'PJ-F5', 5, 'PJ-LAB504', 'LAB 504', 'LAB'], ['OTHER', 'OTHER-F0', 0, 'OTHER-LAB-SH', 'LAB-SH', 'LAB'], ['PJ', 'PJ-F5', 5, 'PJ-LAB503', 'LAB 503', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-205', '205', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-603A', '603A', 'CLASSROOM'], ['PJ', 'PJ-F2', 2, 'PJ-216', '216', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-2F-LAB-4', '2F LAB 4', 'LAB'], ['PJ', 'PJ-F2', 2, 'PJ-209', '209', 'CLASSROOM'], ['OTHER', 'OTHER-F0', 0, 'OTHER-PG-7001', 'PG 7001', 'CLASSROOM'], ['PJ', 'PJ-F5', 5, 'PJ-507', '507', 'CLASSROOM']] AS r
MATCH (bl:Building {id: r[0]})
MERGE (fl:Floor {id: r[1]})
  SET fl.number = r[2]
MERGE (bl)-[:HAS_FLOOR]->(fl)
MERGE (room:Room {id: r[3]})
  SET room.number = r[4], room.type = r[5]
MERGE (fl)-[:HAS_ROOM]->(room);


// ---------- 4. Courses with their L-T-P ----------

MATCH (sem:Semester {id:'CSE-UG-2026-27-S3'})
UNWIND [['26CS3IPDST', 'Data Structures', 'DS', 'IP', '3-0-1', 'REGULAR'], ['26CS3IPDBM', 'Database Management Systems', 'DBMS', 'IP', '3-0-1', 'REGULAR'], ['26CS3PCDLC', 'Digital Logic and Computer Organization', 'DLC', 'PC', '3-0-0', 'REGULAR'], ['26CS3PCOOP', 'Object Oriented Programming', 'OOP', 'PC', '3-0-1', 'REGULAR'], ['26MA3BSDMS', 'Discrete Mathematics and Statistics', 'DMS', 'BS', '3-1-0', 'REGULAR'], ['26CS3AEFSD', 'Full Stack Development', 'FSD', 'AE', '0-0-1', 'REGULAR'], ['26CS3SDXX', 'Skill Lab-1', 'Skill Lab-1', 'SD', '0-0-1', 'NONE'], ['26CS3NCXXX', 'NCMC', 'NCMC', 'NC', '0-0-0', 'NONE']] AS c
WITH sem, c, [x IN split(c[4], '-') | toInteger(x)] AS ltp
MERGE (course:Course {code: c[0]})
  SET course.name = c[1], course.short = c[2], course.category = c[3], course.LTP = c[4],
      course.credits = ltp[0] + ltp[1] + ltp[2], course.scheduling = c[5]
MERGE (sem)-[:HAS_COURSE]->(course);

UNWIND [['26CS3IPDST', '3-0-1'], ['26CS3IPDBM', '3-0-1'], ['26CS3PCDLC', '3-0-0'], ['26CS3PCOOP', '3-0-1'], ['26MA3BSDMS', '3-1-0'], ['26CS3AEFSD', '0-0-1'], ['26CS3SDXX', '0-0-1'], ['26CS3NCXXX', '0-0-0']] AS c
MATCH (course:Course {code: c[0]})
WITH course, [x IN split(c[1], '-') | toInteger(x)] AS ltp
UNWIND [['L', ltp[0]], ['T', ltp[1]], ['P', ltp[2]]] AS part
WITH course, part WHERE part[1] > 0
MATCH (l:LTP {code: part[0]})
MERGE (course)-[r:HAS_LTP]->(l)
  SET r.credits = part[1], r.periodsPerWeek = part[1] * l.periodsPerCredit,
      r.classesPerWeek = part[1] * l.periodsPerCredit / l.periodsPerClass;


// ---------- 5. Faculty (initials only where the file gives no name) ----------

UNWIND [['CSE-SA', 'SA', 'Prof. Syed Akram', 'CSE', true], ['CSE-RCK', 'RCK', 'Dr. Raghavendra C K', 'CSE', true], ['CSE-SRS', 'SRS', 'Prof. Surabhi S', 'CSE', true], ['CSE-SAR', 'SAR', 'Prof. Shravya A R', 'CSE', true], ['MA-VBT', 'VBT', 'Prof. Vivan B T', 'MA', false], ['CSE-LN', 'LN', 'Prof. Lakshmi Neelima', 'CSE', true], ['CSE-MVM', 'MVM', 'Prof. Megavalli M', 'CSE', true], ['CSE-AV', 'AV', 'Prof. Anusha V', 'CSE', true], ['CSE-AIS', 'AIS', null, 'CSE', true], ['CSE-AG', 'AG', 'Prof. Akshatha G', 'CSE', true], ['CSE-DSS', 'DSS', 'Prof. Divyashree S', 'CSE', true], ['CSE-SKV', 'SKV', 'Prof. Sandip K V', 'CSE', true], ['CSE-MM', 'MM', 'Prof. Manasa M', 'CSE', true], ['CSE-ASK', 'ASK', null, 'CSE', true], ['CSE-RGS', 'RGS', null, 'CSE', true], ['CSE-PSV', 'PSV', 'Prof. Priyanka S V', 'CSE', true], ['CSE-AHK', 'AHK', null, 'CSE', true], ['CSE-LLB', 'LLB', null, 'CSE', true], ['CSE-GN', 'GN', 'Prof. Geetha N', 'CSE', true], ['CSE-VHT', 'VHT', 'Prof. Vishwanath', 'CSE', true], ['MA-PMN', 'PMN', 'Dr. Pooja M N', 'MA', false], ['CSE-SD', 'SD', 'Prof. Sushma D', 'CSE', true], ['CSE-PRS', 'PRS', null, 'CSE', true], ['CSE-SAH', 'SAH', null, 'CSE', true], ['MA-AH', 'AH', 'Dr. Ambika Hejib', 'MA', false], ['CSE-TD', 'TD', 'Prof. Thejaswini D', 'CSE', true], ['CSE-CSP', 'CSP', null, 'CSE', true], ['MA-LHA', 'LHA', 'Ms. Likhita H A', 'MA', false], ['CSE-STL', 'STL', null, 'CSE', true]] AS f
MATCH (d:Department {id: f[3]})
MERGE (fac:Faculty {id: f[0]})
  SET fac.initials = f[1], fac.name = coalesce(f[2], fac.name, f[1])
MERGE (fac)-[:WORKS_IN]->(d)
WITH fac, f WHERE f[4]
MATCH (fc:FacultyCluster {id:'CSE-C'})
MERGE (fc)-[:HAS_FACULTY]->(fac);


// ---------- 6. Allotments: every course of the semester given to every section, with its teacher ----------

UNWIND [{id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', section: 'CSE-UG-2026-27-S3-3C1', course: '26CS3IPDST', teacher: 'CSE-SA'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', section: 'CSE-UG-2026-27-S3-3C1', course: '26CS3IPDBM', teacher: 'CSE-RCK'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCDLC', section: 'CSE-UG-2026-27-S3-3C1', course: '26CS3PCDLC', teacher: 'CSE-SRS'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', section: 'CSE-UG-2026-27-S3-3C1', course: '26CS3PCOOP', teacher: 'CSE-SAR'}, {id: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS', section: 'CSE-UG-2026-27-S3-3C1', course: '26MA3BSDMS', teacher: 'MA-VBT'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD', section: 'CSE-UG-2026-27-S3-3C1', course: '26CS3AEFSD', teacher: 'CSE-LN'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3SDXX', section: 'CSE-UG-2026-27-S3-3C1', course: '26CS3SDXX', teacher: 'CSE-MVM'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3NCXXX', section: 'CSE-UG-2026-27-S3-3C1', course: '26CS3NCXXX', teacher: null}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', section: 'CSE-UG-2026-27-S3-3C2', course: '26CS3IPDST', teacher: 'CSE-GN'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', section: 'CSE-UG-2026-27-S3-3C2', course: '26CS3IPDBM', teacher: 'CSE-DSS'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCDLC', section: 'CSE-UG-2026-27-S3-3C2', course: '26CS3PCDLC', teacher: 'CSE-VHT'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', section: 'CSE-UG-2026-27-S3-3C2', course: '26CS3PCOOP', teacher: 'CSE-MM'}, {id: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS', section: 'CSE-UG-2026-27-S3-3C2', course: '26MA3BSDMS', teacher: 'MA-PMN'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD', section: 'CSE-UG-2026-27-S3-3C2', course: '26CS3AEFSD', teacher: 'CSE-MVM'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3SDXX', section: 'CSE-UG-2026-27-S3-3C2', course: '26CS3SDXX', teacher: 'CSE-SD'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3NCXXX', section: 'CSE-UG-2026-27-S3-3C2', course: '26CS3NCXXX', teacher: null}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', section: 'CSE-UG-2026-27-S3-3C3', course: '26CS3IPDST', teacher: 'CSE-SKV'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', section: 'CSE-UG-2026-27-S3-3C3', course: '26CS3IPDBM', teacher: 'CSE-DSS'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCDLC', section: 'CSE-UG-2026-27-S3-3C3', course: '26CS3PCDLC', teacher: 'CSE-SRS'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', section: 'CSE-UG-2026-27-S3-3C3', course: '26CS3PCOOP', teacher: 'CSE-AV'}, {id: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS', section: 'CSE-UG-2026-27-S3-3C3', course: '26MA3BSDMS', teacher: 'MA-AH'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD', section: 'CSE-UG-2026-27-S3-3C3', course: '26CS3AEFSD', teacher: 'CSE-TD'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3SDXX', section: 'CSE-UG-2026-27-S3-3C3', course: '26CS3SDXX', teacher: 'CSE-DSS'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3NCXXX', section: 'CSE-UG-2026-27-S3-3C3', course: '26CS3NCXXX', teacher: null}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', section: 'CSE-UG-2026-27-S3-3C4', course: '26CS3IPDST', teacher: 'CSE-PSV'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', section: 'CSE-UG-2026-27-S3-3C4', course: '26CS3IPDBM', teacher: 'CSE-RCK'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCDLC', section: 'CSE-UG-2026-27-S3-3C4', course: '26CS3PCDLC', teacher: 'CSE-VHT'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', section: 'CSE-UG-2026-27-S3-3C4', course: '26CS3PCOOP', teacher: 'CSE-MM'}, {id: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS', section: 'CSE-UG-2026-27-S3-3C4', course: '26MA3BSDMS', teacher: 'MA-LHA'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD', section: 'CSE-UG-2026-27-S3-3C4', course: '26CS3AEFSD', teacher: 'CSE-SRS'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3SDXX', section: 'CSE-UG-2026-27-S3-3C4', course: '26CS3SDXX', teacher: 'CSE-AG'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3NCXXX', section: 'CSE-UG-2026-27-S3-3C4', course: '26CS3NCXXX', teacher: null}] AS x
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

UNWIND [{id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', name: 'B1', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B2', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', name: 'B2', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B3', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', name: 'B3', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B4', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', name: 'B4', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-B1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', name: 'B1', faculty: 'CSE-SA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-B2', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', name: 'B2', faculty: 'CSE-DSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-B3', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', name: 'B3', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-B4', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', name: 'B4', faculty: 'CSE-SKV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', name: 'B1', faculty: 'CSE-SAR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B2', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', name: 'B2', faculty: 'CSE-MM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B3', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', name: 'B3', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B4', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', name: 'B4', faculty: 'CSE-RGS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD', name: 'B1', faculty: 'CSE-LN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B2', allot: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD', name: 'B2', faculty: 'CSE-PSV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B3', allot: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD', name: 'B3', faculty: 'CSE-AHK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B4', allot: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD', name: 'B4', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B1', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', name: 'B1', faculty: 'CSE-DSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', name: 'B2', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B3', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', name: 'B3', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B4', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', name: 'B4', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B1', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', name: 'B1', faculty: 'CSE-MM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', name: 'B2', faculty: 'CSE-SD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B3', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', name: 'B3', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B4', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', name: 'B4', faculty: 'CSE-PRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B1', allot: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD', name: 'B1', faculty: 'CSE-MVM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD', name: 'B2', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B3', allot: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD', name: 'B3', faculty: 'CSE-ASK', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B4', allot: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD', name: 'B4', faculty: 'CSE-SAH', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-B1', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', name: 'B1', faculty: 'CSE-GN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-B2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', name: 'B2', faculty: 'CSE-SRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-B3', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', name: 'B3', faculty: 'CSE-AIS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-B4', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', name: 'B4', faculty: 'CSE-PSV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-B1', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', name: 'B1', faculty: 'CSE-SKV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-B2', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', name: 'B2', faculty: 'CSE-SRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-B3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', name: 'B3', faculty: 'CSE-GN', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-B4', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', name: 'B4', faculty: 'CSE-CSP', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B1', allot: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD', name: 'B1', faculty: 'CSE-TD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B2', allot: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD', name: 'B2', faculty: 'CSE-DSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD', name: 'B3', faculty: 'CSE-SAR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B4', allot: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD', name: 'B4', faculty: 'CSE-MVM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B1', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', name: 'B1', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B2', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', name: 'B2', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', name: 'B3', faculty: 'CSE-SAR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B4', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', name: 'B4', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B1', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', name: 'B1', faculty: 'CSE-DSS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B2', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', name: 'B2', faculty: 'CSE-RGS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', name: 'B3', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B4', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', name: 'B4', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-B1', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', name: 'B1', faculty: 'CSE-PSV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-B2', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', name: 'B2', faculty: 'CSE-PSV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-B3', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', name: 'B3', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-B4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', name: 'B4', faculty: 'CSE-SA', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B1', allot: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD', name: 'B1', faculty: 'CSE-SRS', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B2', allot: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD', name: 'B2', faculty: 'CSE-LLB', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B3', allot: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD', name: 'B3', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD', name: 'B4', faculty: 'CSE-STL', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B1', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', name: 'B1', faculty: 'CSE-TD', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B2', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', name: 'B2', faculty: 'CSE-AG', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B3', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', name: 'B3', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', name: 'B4', faculty: 'CSE-MM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B1', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', name: 'B1', faculty: 'CSE-MM', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B2', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', name: 'B2', faculty: 'CSE-SAR', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B3', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', name: 'B3', faculty: 'CSE-AV', type: 'LAB'}, {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', name: 'B4', faculty: 'CSE-RGS', type: 'LAB'}] AS x
MATCH (a:Allotment {id: x.allot}), (f:Faculty {id: x.faculty})
MERGE (b:Batch {id: x.id})
  SET b.name = x.name, b.type = x.type
MERGE (a)-[:HAS_BATCH]->(b)
MERGE (b)-[:ASSIGNED_TO]->(f);


// ---------- 8. Classes: lectures, tutorials, labs, elective slots and activities ----------
// type: L lecture, T tutorial, P lab, A activity. Periods are of the time grid each section follows.
// A lab is taken by every batch with its own faculty.


// 3C1 [3C] - 24 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-L-B-MON-P2', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', type: 'L', slots: ['B-MON-P2'], rooms: ['OTHER-PG-6016'], faculty: ['CSE-SAR'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-L-B-MON-P3', name: 'DS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', type: 'L', slots: ['B-MON-P3'], rooms: ['PJ-208'], faculty: ['CSE-SA'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-L-B-MON-P4', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', type: 'L', slots: ['B-MON-P4'], rooms: ['PJ-208'], faculty: ['CSE-RCK'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCDLC-L-B-MON-P5', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCDLC', type: 'L', slots: ['B-MON-P5'], rooms: ['PJ-208'], faculty: ['CSE-SRS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-A-B-MON-P8', name: 'DIP-MATH (A)', section: 'CSE-UG-2026-27-S3-3C1', allot: null, type: 'A', slots: ['B-MON-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-L-B-TUE-P1', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', type: 'L', slots: ['B-TUE-P1'], rooms: ['PJ-208'], faculty: ['CSE-SAR'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS-L-B-TUE-P2', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS', type: 'L', slots: ['B-TUE-P2'], rooms: ['PJ-208'], faculty: ['MA-VBT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-L-B-TUE-P3', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', type: 'L', slots: ['B-TUE-P3'], rooms: ['PJ-207'], faculty: ['CSE-RCK'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-P-B-TUE-P4', name: 'DBMS Lab', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', type: 'P', slots: ['B-TUE-P4', 'B-TUE-P5'], rooms: ['PJ-LAB504'], faculty: ['CSE-AV', 'CSE-AIS', 'CSE-AG'], batches: ['CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B1', 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B2', 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B3', 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-B4']},
  {id: 'CSE-UG-2026-27-S3-3C1-A-B-TUE-P8', name: 'DIP-MATH (A)', section: 'CSE-UG-2026-27-S3-3C1', allot: null, type: 'A', slots: ['B-TUE-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCDLC-L-B-WED-P1', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCDLC', type: 'L', slots: ['B-WED-P1'], rooms: ['PJ-208'], faculty: ['CSE-SRS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-L-B-WED-P2', name: 'DS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', type: 'L', slots: ['B-WED-P2'], rooms: ['PJ-208'], faculty: ['CSE-SA'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-P-B-WED-P3', name: 'DS Lab', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', type: 'P', slots: ['B-WED-P3', 'B-WED-P4'], rooms: ['OTHER-LAB-SH'], faculty: ['CSE-SA', 'CSE-DSS', 'CSE-AIS', 'CSE-SKV'], batches: ['CSE-UG-2026-27-S3-3C1-26CS3IPDST-B1', 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-B2', 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-B3', 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-B4']},
  {id: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS-L-B-WED-P5', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS', type: 'L', slots: ['B-WED-P5'], rooms: ['OTHER-PG-6016'], faculty: ['MA-VBT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-A-B-WED-P8', name: 'DIP-MATH (A)', section: 'CSE-UG-2026-27-S3-3C1', allot: null, type: 'A', slots: ['B-WED-P8', 'B-WED-P9'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-P-B-THU-P1', name: 'OOP Lab', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', type: 'P', slots: ['B-THU-P1', 'B-THU-P2'], rooms: ['PJ-LAB503'], faculty: ['CSE-SAR', 'CSE-MM', 'CSE-ASK', 'CSE-RGS'], batches: ['CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B1', 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B2', 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B3', 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-B4']},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCDLC-L-B-THU-P3', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCDLC', type: 'L', slots: ['B-THU-P3'], rooms: ['PJ-205'], faculty: ['CSE-SRS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS-T-B-THU-P4', name: 'DMS Tutorial', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS', type: 'T', slots: ['B-THU-P4', 'B-THU-P5'], rooms: ['OTHER-603A'], faculty: ['MA-VBT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-A-B-THU-P6', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S3-3C1', allot: null, type: 'A', slots: ['B-THU-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-P-B-FRI-P1', name: 'FSD Lab', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD', type: 'P', slots: ['B-FRI-P1', 'B-FRI-P2'], rooms: ['PJ-LAB503'], faculty: ['CSE-LN', 'CSE-PSV', 'CSE-AHK', 'CSE-LLB'], batches: ['CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B1', 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B2', 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B3', 'CSE-UG-2026-27-S3-3C1-26CS3AEFSD-B4']},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM-L-B-FRI-P3', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDBM', type: 'L', slots: ['B-FRI-P3'], rooms: ['PJ-216'], faculty: ['CSE-RCK'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST-L-B-FRI-P4', name: 'DS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3IPDST', type: 'L', slots: ['B-FRI-P4'], rooms: ['PJ-216'], faculty: ['CSE-SA'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP-L-B-FRI-P5', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26CS3PCOOP', type: 'L', slots: ['B-FRI-P5'], rooms: ['PJ-216'], faculty: ['CSE-SAR'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS-L-B-FRI-P6', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C1', allot: 'CSE-UG-2026-27-S3-3C1-26MA3BSDMS', type: 'L', slots: ['B-FRI-P6'], rooms: ['PJ-207'], faculty: ['MA-VBT'], batches: []}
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


// 3C2 [3H] - 24 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-L-B-MON-P2', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', type: 'L', slots: ['B-MON-P2'], rooms: ['PJ-208'], faculty: ['CSE-DSS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-L-B-MON-P3', name: 'DS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', type: 'L', slots: ['B-MON-P3'], rooms: ['OTHER-PG-6016'], faculty: ['CSE-GN'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-P-B-MON-P4', name: 'DBMS Lab', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', type: 'P', slots: ['B-MON-P4', 'B-MON-P5'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-DSS', 'CSE-AV', 'CSE-LLB'], batches: ['CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B1', 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B2', 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B3', 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-B4']},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-L-B-MON-P6', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', type: 'L', slots: ['B-MON-P6'], rooms: ['PJ-207'], faculty: ['CSE-MM'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-A-B-MON-P8', name: 'DIP-MATH (A)', section: 'CSE-UG-2026-27-S3-3C2', allot: null, type: 'A', slots: ['B-MON-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCDLC-L-B-TUE-P1', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCDLC', type: 'L', slots: ['B-TUE-P1'], rooms: ['PJ-207'], faculty: ['CSE-VHT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCDLC-L-B-TUE-P2', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCDLC', type: 'L', slots: ['B-TUE-P2'], rooms: ['PJ-207'], faculty: ['CSE-VHT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-L-B-TUE-P3', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', type: 'L', slots: ['B-TUE-P3'], rooms: ['PJ-208'], faculty: ['CSE-MM'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-P-B-TUE-P4', name: 'OOP Lab', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', type: 'P', slots: ['B-TUE-P4', 'B-TUE-P5'], rooms: ['PJ-LAB503'], faculty: ['CSE-MM', 'CSE-SD', 'CSE-PRS'], batches: ['CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B1', 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B2', 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B3', 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-B4']},
  {id: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS-L-B-TUE-P6', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS', type: 'L', slots: ['B-TUE-P6'], rooms: ['PJ-207'], faculty: ['MA-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-A-B-TUE-P8', name: 'DIP-MATH (A)', section: 'CSE-UG-2026-27-S3-3C2', allot: null, type: 'A', slots: ['B-TUE-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS-T-B-WED-P1', name: 'DMS Tutorial', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS', type: 'T', slots: ['B-WED-P1', 'B-WED-P2'], rooms: ['PJ-209'], faculty: ['MA-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-P-B-WED-P3', name: 'FSD Lab', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD', type: 'P', slots: ['B-WED-P3', 'B-WED-P4'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-MVM', 'CSE-ASK', 'CSE-SAH'], batches: ['CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B1', 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B2', 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B3', 'CSE-UG-2026-27-S3-3C2-26CS3AEFSD-B4']},
  {id: 'CSE-UG-2026-27-S3-3C2-A-B-WED-P8', name: 'DIP-MATH (A)', section: 'CSE-UG-2026-27-S3-3C2', allot: null, type: 'A', slots: ['B-WED-P8', 'B-WED-P9'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-L-B-THU-P1', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', type: 'L', slots: ['B-THU-P1'], rooms: ['PJ-207'], faculty: ['CSE-DSS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-L-B-THU-P2', name: 'DS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', type: 'L', slots: ['B-THU-P2'], rooms: ['PJ-207'], faculty: ['CSE-GN'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCDLC-L-B-THU-P3', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCDLC', type: 'L', slots: ['B-THU-P3'], rooms: ['PJ-207'], faculty: ['CSE-VHT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-A-B-THU-P4', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S3-3C2', allot: null, type: 'A', slots: ['B-THU-P4'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS-L-B-THU-P5', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS', type: 'L', slots: ['B-THU-P5'], rooms: ['PJ-207'], faculty: ['MA-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-L-B-FRI-P1', name: 'DS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', type: 'L', slots: ['B-FRI-P1'], rooms: ['PJ-209'], faculty: ['CSE-GN'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP-L-B-FRI-P2', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3PCOOP', type: 'L', slots: ['B-FRI-P2'], rooms: ['PJ-209'], faculty: ['CSE-MM'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-P-B-FRI-P3', name: 'DS Lab', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDST', type: 'P', slots: ['B-FRI-P3', 'B-FRI-P4'], rooms: ['PJ-LAB503'], faculty: ['CSE-GN', 'CSE-SRS', 'CSE-AIS', 'CSE-PSV'], batches: ['CSE-UG-2026-27-S3-3C2-26CS3IPDST-B1', 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-B2', 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-B3', 'CSE-UG-2026-27-S3-3C2-26CS3IPDST-B4']},
  {id: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS-L-B-FRI-P5', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26MA3BSDMS', type: 'L', slots: ['B-FRI-P5'], rooms: ['OTHER-PG-6016'], faculty: ['MA-PMN'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM-L-B-FRI-P6', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C2', allot: 'CSE-UG-2026-27-S3-3C2-26CS3IPDBM', type: 'L', slots: ['B-FRI-P6'], rooms: ['PJ-209'], faculty: ['CSE-DSS'], batches: []}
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


// 3C3 [3M] - 24 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-L-B-MON-P1', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', type: 'L', slots: ['B-MON-P1'], rooms: ['PJ-207'], faculty: ['CSE-AV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-L-B-MON-P2', name: 'DS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', type: 'L', slots: ['B-MON-P2'], rooms: ['PJ-207'], faculty: ['CSE-SKV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCDLC-L-B-MON-P3', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCDLC', type: 'L', slots: ['B-MON-P3'], rooms: ['PJ-209'], faculty: ['CSE-SRS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS-T-B-MON-P4', name: 'DMS Tutorial', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS', type: 'T', slots: ['B-MON-P4', 'B-MON-P5'], rooms: ['PJ-209'], faculty: ['MA-AH'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-L-B-MON-P6', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', type: 'L', slots: ['B-MON-P6'], rooms: ['PJ-208'], faculty: ['CSE-DSS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-P-B-TUE-P1', name: 'DS Lab', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', type: 'P', slots: ['B-TUE-P1', 'B-TUE-P2'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-SKV', 'CSE-SRS', 'CSE-GN', 'CSE-CSP'], batches: ['CSE-UG-2026-27-S3-3C3-26CS3IPDST-B1', 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-B2', 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-B3', 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-B4']},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCDLC-L-B-TUE-P3', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCDLC', type: 'L', slots: ['B-TUE-P3'], rooms: ['OTHER-PG-7001'], faculty: ['CSE-SRS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-L-B-TUE-P4', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', type: 'L', slots: ['B-TUE-P4'], rooms: ['OTHER-PG-7001'], faculty: ['CSE-DSS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS-L-B-TUE-P5', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS', type: 'L', slots: ['B-TUE-P5'], rooms: ['OTHER-PG-7001'], faculty: ['MA-AH'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-A-B-TUE-P6', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S3-3C3', allot: null, type: 'A', slots: ['B-TUE-P6'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-P-B-WED-P1', name: 'FSD Lab', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD', type: 'P', slots: ['B-WED-P1', 'B-WED-P2'], rooms: ['PJ-LAB503'], faculty: ['CSE-TD', 'CSE-DSS', 'CSE-SAR', 'CSE-MVM'], batches: ['CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B1', 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B2', 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B3', 'CSE-UG-2026-27-S3-3C3-26CS3AEFSD-B4']},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-P-B-WED-P3', name: 'OOP Lab', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', type: 'P', slots: ['B-WED-P3', 'B-WED-P4'], rooms: ['PJ-LAB503'], faculty: ['CSE-AV', 'CSE-SAR', 'CSE-LLB'], batches: ['CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B1', 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B2', 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B3', 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-B4']},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCDLC-L-B-WED-P5', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCDLC', type: 'L', slots: ['B-WED-P5'], rooms: ['PJ-207'], faculty: ['CSE-SRS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-A-B-WED-P8', name: 'DIP-MATH (B)', section: 'CSE-UG-2026-27-S3-3C3', allot: null, type: 'A', slots: ['B-WED-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-L-B-THU-P1', name: 'DS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', type: 'L', slots: ['B-THU-P1'], rooms: ['PJ-208'], faculty: ['CSE-SKV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-L-B-THU-P2', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', type: 'L', slots: ['B-THU-P2'], rooms: ['PJ-208'], faculty: ['CSE-AV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-P-B-THU-P3', name: 'DBMS Lab', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', type: 'P', slots: ['B-THU-P3', 'B-THU-P4'], rooms: ['PJ-LAB503'], faculty: ['CSE-DSS', 'CSE-RGS', 'CSE-LLB'], batches: ['CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B1', 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B2', 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B3', 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-B4']},
  {id: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS-L-B-THU-P5', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS', type: 'L', slots: ['B-THU-P5'], rooms: ['OTHER-PG-6016'], faculty: ['MA-AH'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-A-B-THU-P8', name: 'DIP-MATH (B)', section: 'CSE-UG-2026-27-S3-3C3', allot: null, type: 'A', slots: ['B-THU-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS-L-B-FRI-P2', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26MA3BSDMS', type: 'L', slots: ['B-FRI-P2'], rooms: ['OTHER-PG-6016'], faculty: ['MA-AH'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST-L-B-FRI-P3', name: 'DS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDST', type: 'L', slots: ['B-FRI-P3'], rooms: ['PJ-207'], faculty: ['CSE-SKV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM-L-B-FRI-P4', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3IPDBM', type: 'L', slots: ['B-FRI-P4'], rooms: ['PJ-207'], faculty: ['CSE-DSS'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP-L-B-FRI-P5', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C3', allot: 'CSE-UG-2026-27-S3-3C3-26CS3PCOOP', type: 'L', slots: ['B-FRI-P5'], rooms: ['PJ-207'], faculty: ['CSE-AV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C3-A-B-FRI-P8', name: 'DIP-MATH (B)', section: 'CSE-UG-2026-27-S3-3C3', allot: null, type: 'A', slots: ['B-FRI-P8', 'B-FRI-P9'], rooms: [], faculty: [], batches: []}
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


// 3C4 [3R] - 24 sessions

UNWIND [
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-L-B-MON-P1', name: 'DS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', type: 'L', slots: ['B-MON-P1'], rooms: ['PJ-209'], faculty: ['CSE-PSV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS-L-B-MON-P2', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS', type: 'L', slots: ['B-MON-P2'], rooms: ['PJ-209'], faculty: ['MA-LHA'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-L-B-MON-P3', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', type: 'L', slots: ['B-MON-P3'], rooms: ['PJ-207'], faculty: ['CSE-MM'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-P-B-MON-P4', name: 'DS Lab', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', type: 'P', slots: ['B-MON-P4', 'B-MON-P5'], rooms: ['PJ-LAB504'], faculty: ['CSE-PSV', 'CSE-AG', 'CSE-SA'], batches: ['CSE-UG-2026-27-S3-3C4-26CS3IPDST-B1', 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-B2', 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-B3', 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-B4']},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-L-B-MON-P6', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', type: 'L', slots: ['B-MON-P6'], rooms: ['PJ-209'], faculty: ['CSE-RCK'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-L-B-TUE-P2', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', type: 'L', slots: ['B-TUE-P2'], rooms: ['PJ-209'], faculty: ['CSE-MM'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCDLC-L-B-TUE-P3', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCDLC', type: 'L', slots: ['B-TUE-P3'], rooms: ['PJ-209'], faculty: ['CSE-VHT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-P-B-TUE-P4', name: 'FSD Lab', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD', type: 'P', slots: ['B-TUE-P4', 'B-TUE-P5'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-SRS', 'CSE-LLB', 'CSE-STL'], batches: ['CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B1', 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B2', 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B3', 'CSE-UG-2026-27-S3-3C4-26CS3AEFSD-B4']},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-L-B-TUE-P6', name: 'DS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', type: 'L', slots: ['B-TUE-P6'], rooms: ['PJ-209'], faculty: ['CSE-PSV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST-L-B-WED-P2', name: 'DS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDST', type: 'L', slots: ['B-WED-P2'], rooms: ['PJ-207'], faculty: ['CSE-PSV'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-L-B-WED-P3', name: 'OOP', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', type: 'L', slots: ['B-WED-P3'], rooms: ['PJ-207'], faculty: ['CSE-MM'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-L-B-WED-P4', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', type: 'L', slots: ['B-WED-P4'], rooms: ['PJ-207'], faculty: ['CSE-RCK'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-A-B-WED-P5', name: 'Seminar / Workshop / Proctor Meet', section: 'CSE-UG-2026-27-S3-3C4', allot: null, type: 'A', slots: ['B-WED-P5'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS-L-B-WED-P6', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS', type: 'L', slots: ['B-WED-P6'], rooms: ['PJ-207'], faculty: ['MA-LHA'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-A-B-WED-P8', name: 'DIP-MATH (B)', section: 'CSE-UG-2026-27-S3-3C4', allot: null, type: 'A', slots: ['B-WED-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCDLC-L-B-THU-P1', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCDLC', type: 'L', slots: ['B-THU-P1'], rooms: ['PJ-209'], faculty: ['CSE-VHT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCDLC-L-B-THU-P2', name: 'DLC', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCDLC', type: 'L', slots: ['B-THU-P2'], rooms: ['PJ-209'], faculty: ['CSE-VHT'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-P-B-THU-P3', name: 'DBMS Lab', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', type: 'P', slots: ['B-THU-P3', 'B-THU-P4'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-TD', 'CSE-AG', 'CSE-AV', 'CSE-MM'], batches: ['CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B1', 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B2', 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B3', 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-B4']},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM-L-B-THU-P5', name: 'DBMS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3IPDBM', type: 'L', slots: ['B-THU-P5'], rooms: ['PJ-507'], faculty: ['CSE-RCK'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS-L-B-THU-P6', name: 'DMS', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS', type: 'L', slots: ['B-THU-P6'], rooms: ['PJ-207'], faculty: ['MA-LHA'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-A-B-THU-P8', name: 'DIP-MATH (B)', section: 'CSE-UG-2026-27-S3-3C4', allot: null, type: 'A', slots: ['B-THU-P8'], rooms: [], faculty: [], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS-T-B-FRI-P1', name: 'DMS Tutorial', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26MA3BSDMS', type: 'T', slots: ['B-FRI-P1', 'B-FRI-P2'], rooms: ['PJ-207'], faculty: ['MA-LHA'], batches: []},
  {id: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-P-B-FRI-P3', name: 'OOP Lab', section: 'CSE-UG-2026-27-S3-3C4', allot: 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP', type: 'P', slots: ['B-FRI-P3', 'B-FRI-P4'], rooms: ['OTHER-2F-LAB-4'], faculty: ['CSE-MM', 'CSE-SAR', 'CSE-AV', 'CSE-RGS'], batches: ['CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B1', 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B2', 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B3', 'CSE-UG-2026-27-S3-3C4-26CS3PCOOP-B4']},
  {id: 'CSE-UG-2026-27-S3-3C4-A-B-FRI-P8', name: 'DIP-MATH (B)', section: 'CSE-UG-2026-27-S3-3C4', allot: null, type: 'A', slots: ['B-FRI-P8', 'B-FRI-P9'], rooms: [], faculty: [], batches: []}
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
