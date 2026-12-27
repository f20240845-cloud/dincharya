// Data from your "Routine for 3-2" page and "DSA roadmap to SI season" sheet.
// The week was computed with the routine page's own rules, using its "Suggested"
// lab sections and lights out at 11:00 pm. Class times are from the tentative
// II Semester 2026-27 timetable (23 Dec 2026): check them against ERP.

import 'models.dart';

const sem32Id = 'sem32-v1';
const sem32ClassesFrom = '2027-01-07';
const sem32ClassesUntil = '2027-05-01';
const sem32RoutineFrom = '2027-01-07';
const sem32RoutineUntil = '2027-05-18';
const previousClassesUntil = '2027-01-06';

class SeedCourse {
  final String key;
  final String name;
  final List<String> abbrs;
  final int color;
  const SeedCourse(this.key, this.name, this.abbrs, this.color);
}

/// Abbreviations: the first one is what the app shows. Hindi spellings of the letters
/// (डीबीएमएस and so on) are understood automatically, so they are not listed here.
const sem32Courses = <SeedCourse>[
  SeedCourse('fa', 'Functional Analysis', ['FA', 'Functional', 'फंक्शनल'], 0),
  SeedCourse('dg', 'Differential Geometry', ['DG', 'Diff Geo', 'Diff Geometry', 'Geometry', 'डिफ जियो', 'ज्योमेट्री'], 3),
  SeedCourse('pde', 'Partial Differential Equations', ['PDE', 'PDEs', 'Partial Differential'], 10),
  SeedCourse('dsa', 'Data Structures and Algorithms', ['DSA', 'CS F211', 'F211', 'Data Structures', 'Data Structure'], 8),
  SeedCourse('dbms', 'Database Systems', ['DBMS', 'CS F212', 'F212', 'DB', 'Database', 'Databases', 'डेटाबेस', 'डाटाबेस'], 4),
  SeedCourse('mup', 'Microprocessors and Interfacing', ['MuP', 'Micro', 'Microprocessor', 'Microprocessors', 'माइक्रो', 'माइक्रोप्रोसेसर'], 6),
];

class SeedSlot {
  final String course;
  final int weekday;
  final int start;
  final int end;
  final String kind;
  const SeedSlot(this.course, this.weekday, this.start, this.end, this.kind);
}

const sem32Slots = <SeedSlot>[
  SeedSlot('fa', 1, 480, 530, 'Tutorial'),
  SeedSlot('dg', 1, 600, 650, 'Lecture'),
  SeedSlot('dbms', 1, 660, 710, 'Lecture'),
  SeedSlot('mup', 1, 720, 770, 'Lecture'),
  SeedSlot('dsa', 2, 600, 650, 'Lecture'),
  SeedSlot('fa', 2, 660, 710, 'Lecture'),
  SeedSlot('pde', 2, 720, 770, 'Lecture'),
  SeedSlot('dsa', 2, 840, 1010, 'Lab'),
  SeedSlot('pde', 2, 1020, 1070, 'Tutorial'),
  SeedSlot('mup', 3, 480, 530, 'Tutorial'),
  SeedSlot('dg', 3, 600, 650, 'Lecture'),
  SeedSlot('dbms', 3, 660, 710, 'Lecture'),
  SeedSlot('mup', 3, 720, 770, 'Lecture'),
  SeedSlot('dg', 4, 480, 530, 'Tutorial'),
  SeedSlot('dsa', 4, 600, 650, 'Lecture'),
  SeedSlot('fa', 4, 660, 710, 'Lecture'),
  SeedSlot('pde', 4, 720, 770, 'Lecture'),
  SeedSlot('mup', 4, 840, 950, 'Lab'),
  SeedSlot('dg', 4, 960, 1010, 'Lecture'),
  SeedSlot('mup', 4, 1020, 1070, 'Lecture'),
  SeedSlot('dsa', 5, 600, 650, 'Lecture'),
  SeedSlot('fa', 5, 660, 710, 'Lecture'),
  SeedSlot('pde', 5, 720, 770, 'Lecture'),
  SeedSlot('dbms', 5, 1020, 1070, 'Lecture'),
  SeedSlot('dbms', 6, 600, 710, 'Lab'),
];

class SeedBlock {
  final int weekday;
  final int start;
  final int end;
  final RKind kind;
  final String title;
  final String note;
  final bool remind;
  final String tag;
  const SeedBlock(this.weekday, this.start, this.end, this.kind, this.title, this.note, this.remind, this.tag);
}

const sem32Routine = <SeedBlock>[
  SeedBlock(1, 0, 360, RKind.sleep, "Sleep", "", false, ""),
  SeedBlock(1, 360, 400, RKind.care, "Wake, water, bath, get dressed", "Light on and straight to the bathroom. Towel and clothes are already out.", false, "wake"),
  SeedBlock(1, 400, 450, RKind.sadhana, "Morning sadhana", "45 to 50 minutes. If it takes the full hour, breakfast is 10 minutes.", true, "sadhanaAm"),
  SeedBlock(1, 450, 470, RKind.care, "Breakfast", "", false, ""),
  SeedBlock(1, 470, 480, RKind.walk, "Walk", "To class.", false, ""),
  SeedBlock(1, 540, 590, RKind.dsa, "DSA practice", "Two problems on the current pattern. Stuck for 25 minutes? Read the solution, close it, write it yourself.", true, "dsa"),
  SeedBlock(1, 770, 780, RKind.walk, "Walk to the mess", "", false, ""),
  SeedBlock(1, 780, 805, RKind.care, "Lunch", "", false, ""),
  SeedBlock(1, 805, 815, RKind.mind, "Journal", "Five lines, template below. Before you open your phone.", false, "journal"),
  SeedBlock(1, 815, 830, RKind.mind, "Right-hand practice", "Your 15-minute routine. Keep it light, you have just eaten.", false, "hand"),
  SeedBlock(1, 830, 840, RKind.walk, "Walk", "To the library.", false, ""),
  SeedBlock(1, 840, 950, RKind.study, "Study", "Differential Geometry from this morning, with problems.", false, ""),
  SeedBlock(1, 960, 1070, RKind.study, "Study", "DBMS and MuP from this morning.", false, ""),
  SeedBlock(1, 1080, 1140, RKind.free, "Free hour", "Walk, sport, friends, a game. If the morning bath and sadhana were missed, they come first.", false, ""),
  SeedBlock(1, 1140, 1170, RKind.care, "Dinner", "", false, ""),
  SeedBlock(1, 1170, 1180, RKind.walk, "Walk to the library", "", false, ""),
  SeedBlock(1, 1180, 1290, RKind.study, "Study in the library", "PDE sheet for tomorrow's 5 pm tutorial.", false, ""),
  SeedBlock(1, 1290, 1310, RKind.mind, "Close the books", "Tick off today, write tomorrow's list and your manifestations here, not in the room.", true, ""),
  SeedBlock(1, 1310, 1320, RKind.walk, "Walk back", "Turn on Do Not Disturb and open the guided audio before you reach the door.", false, ""),
  SeedBlock(1, 1320, 1330, RKind.care, "Face, lip balm, retainers", "Don't sit on the bed yet.", false, ""),
  SeedBlock(1, 1330, 1360, RKind.sadhana, "Night sadhana", "Fun comes after this, not before.", true, "sadhanaPm"),
  SeedBlock(1, 1360, 1380, RKind.free, "Wind down", "Anything light. Put out the towel and clothes for the morning.", true, "lights"),
  SeedBlock(1, 1380, 1440, RKind.sleep, "Sleep", "Lights out. Alarm for the morning is set.", false, ""),
  SeedBlock(2, 0, 360, RKind.sleep, "Sleep", "", false, ""),
  SeedBlock(2, 360, 400, RKind.care, "Wake, water, bath, get dressed", "Light on and straight to the bathroom. Towel and clothes are already out.", false, "wake"),
  SeedBlock(2, 400, 450, RKind.sadhana, "Morning sadhana", "45 to 50 minutes. If it takes the full hour, breakfast is 10 minutes.", true, "sadhanaAm"),
  SeedBlock(2, 450, 470, RKind.care, "Breakfast", "", false, ""),
  SeedBlock(2, 470, 480, RKind.walk, "Walk", "To the library or an empty classroom.", false, ""),
  SeedBlock(2, 480, 590, RKind.dsa, "DSA practice", "A new pattern from your own DSA track, then two problems on it. Take a break at 8:50.", true, "dsa"),
  SeedBlock(2, 770, 780, RKind.walk, "Walk to the mess", "", false, ""),
  SeedBlock(2, 780, 805, RKind.care, "Lunch", "", false, ""),
  SeedBlock(2, 805, 815, RKind.mind, "Journal", "Five lines, template below. Before you open your phone.", false, "journal"),
  SeedBlock(2, 815, 830, RKind.mind, "Right-hand practice", "Your 15-minute routine. Keep it light, you have just eaten.", false, "hand"),
  SeedBlock(2, 830, 840, RKind.walk, "Walk", "To class or lab.", false, ""),
  SeedBlock(2, 1080, 1140, RKind.free, "Free hour", "Walk, sport, friends, a game. If the morning bath and sadhana were missed, they come first.", false, ""),
  SeedBlock(2, 1140, 1170, RKind.care, "Dinner", "", false, ""),
  SeedBlock(2, 1170, 1180, RKind.walk, "Walk to the library", "", false, ""),
  SeedBlock(2, 1180, 1290, RKind.study, "Study in the library", "MuP sheet for tomorrow's 8 am tutorial, then Functional Analysis.", false, ""),
  SeedBlock(2, 1290, 1310, RKind.mind, "Close the books", "Tick off today, write tomorrow's list and your manifestations here, not in the room.", true, ""),
  SeedBlock(2, 1310, 1320, RKind.walk, "Walk back", "Turn on Do Not Disturb and open the guided audio before you reach the door.", false, ""),
  SeedBlock(2, 1320, 1330, RKind.care, "Face, lip balm, retainers", "Don't sit on the bed yet.", false, ""),
  SeedBlock(2, 1330, 1360, RKind.sadhana, "Night sadhana", "Fun comes after this, not before.", true, "sadhanaPm"),
  SeedBlock(2, 1360, 1380, RKind.free, "Wind down", "Anything light. Put out the towel and clothes for the morning.", true, "lights"),
  SeedBlock(2, 1380, 1440, RKind.sleep, "Sleep", "Lights out. Alarm for the morning is set.", false, ""),
  SeedBlock(3, 0, 360, RKind.sleep, "Sleep", "", false, ""),
  SeedBlock(3, 360, 400, RKind.care, "Wake, water, bath, get dressed", "Light on and straight to the bathroom. Towel and clothes are already out.", false, "wake"),
  SeedBlock(3, 400, 450, RKind.sadhana, "Morning sadhana", "45 to 50 minutes. If it takes the full hour, breakfast is 10 minutes.", true, "sadhanaAm"),
  SeedBlock(3, 450, 470, RKind.care, "Breakfast", "", false, ""),
  SeedBlock(3, 470, 480, RKind.walk, "Walk", "To class.", false, ""),
  SeedBlock(3, 540, 590, RKind.dsa, "DSA practice", "Two problems on the current pattern. Stuck for 25 minutes? Read the solution, close it, write it yourself.", true, "dsa"),
  SeedBlock(3, 770, 780, RKind.walk, "Walk to the mess", "", false, ""),
  SeedBlock(3, 780, 805, RKind.care, "Lunch", "", false, ""),
  SeedBlock(3, 805, 815, RKind.mind, "Journal", "Five lines, template below. Before you open your phone.", false, "journal"),
  SeedBlock(3, 815, 830, RKind.mind, "Right-hand practice", "Your 15-minute routine. Keep it light, you have just eaten.", false, "hand"),
  SeedBlock(3, 830, 840, RKind.walk, "Walk", "To the library.", false, ""),
  SeedBlock(3, 840, 950, RKind.study, "Study", "Differential Geometry sheet for tomorrow's 8 am tutorial.", false, ""),
  SeedBlock(3, 960, 1070, RKind.study, "Study", "MuP and DBMS, plus lab preparation.", false, ""),
  SeedBlock(3, 1080, 1140, RKind.free, "Free hour", "Walk, sport, friends, a game. If the morning bath and sadhana were missed, they come first.", false, ""),
  SeedBlock(3, 1140, 1170, RKind.care, "Dinner", "", false, ""),
  SeedBlock(3, 1170, 1180, RKind.walk, "Walk to the library", "", false, ""),
  SeedBlock(3, 1180, 1290, RKind.study, "Study in the library", "Functional Analysis: rewrite this week's proofs without notes.", false, ""),
  SeedBlock(3, 1290, 1310, RKind.mind, "Close the books", "Tick off today, write tomorrow's list and your manifestations here, not in the room.", true, ""),
  SeedBlock(3, 1310, 1320, RKind.walk, "Walk back", "Turn on Do Not Disturb and open the guided audio before you reach the door.", false, ""),
  SeedBlock(3, 1320, 1330, RKind.care, "Face, lip balm, retainers", "Don't sit on the bed yet.", false, ""),
  SeedBlock(3, 1330, 1360, RKind.sadhana, "Night sadhana", "Fun comes after this, not before.", true, "sadhanaPm"),
  SeedBlock(3, 1360, 1380, RKind.free, "Wind down", "Anything light. Put out the towel and clothes for the morning.", true, "lights"),
  SeedBlock(3, 1380, 1440, RKind.sleep, "Sleep", "Lights out. Alarm for the morning is set.", false, ""),
  SeedBlock(4, 0, 360, RKind.sleep, "Sleep", "", false, ""),
  SeedBlock(4, 360, 400, RKind.care, "Wake, water, bath, get dressed", "Light on and straight to the bathroom. Towel and clothes are already out.", false, "wake"),
  SeedBlock(4, 400, 450, RKind.sadhana, "Morning sadhana", "45 to 50 minutes. If it takes the full hour, breakfast is 10 minutes.", true, "sadhanaAm"),
  SeedBlock(4, 450, 470, RKind.care, "Breakfast", "", false, ""),
  SeedBlock(4, 470, 480, RKind.walk, "Walk", "To class.", false, ""),
  SeedBlock(4, 540, 590, RKind.dsa, "DSA practice", "Two problems on the current pattern. Stuck for 25 minutes? Read the solution, close it, write it yourself.", true, "dsa"),
  SeedBlock(4, 770, 780, RKind.walk, "Walk to the mess", "", false, ""),
  SeedBlock(4, 780, 805, RKind.care, "Lunch", "", false, ""),
  SeedBlock(4, 805, 815, RKind.mind, "Journal", "Five lines, template below. Before you open your phone.", false, "journal"),
  SeedBlock(4, 815, 830, RKind.mind, "Right-hand practice", "Your 15-minute routine. Keep it light, you have just eaten.", false, "hand"),
  SeedBlock(4, 830, 840, RKind.walk, "Walk", "To class or lab.", false, ""),
  SeedBlock(4, 1080, 1140, RKind.free, "Free hour", "Walk, sport, friends, a game. If the morning bath and sadhana were missed, they come first.", false, ""),
  SeedBlock(4, 1140, 1170, RKind.care, "Dinner", "", false, ""),
  SeedBlock(4, 1170, 1180, RKind.walk, "Walk to the library", "", false, ""),
  SeedBlock(4, 1180, 1290, RKind.study, "Study in the library", "One light subject. This is your fullest day.", false, ""),
  SeedBlock(4, 1290, 1310, RKind.mind, "Close the books", "Tick off today, write tomorrow's list and your manifestations here, not in the room.", true, ""),
  SeedBlock(4, 1310, 1320, RKind.walk, "Walk back", "Turn on Do Not Disturb and open the guided audio before you reach the door.", false, ""),
  SeedBlock(4, 1320, 1330, RKind.care, "Face, lip balm, retainers", "Don't sit on the bed yet.", false, ""),
  SeedBlock(4, 1330, 1360, RKind.sadhana, "Night sadhana", "Fun comes after this, not before.", true, "sadhanaPm"),
  SeedBlock(4, 1360, 1380, RKind.free, "Wind down", "Anything light. Put out the towel and clothes for the morning.", true, "lights"),
  SeedBlock(4, 1380, 1440, RKind.sleep, "Sleep", "Lights out. Alarm for the morning is set.", false, ""),
  SeedBlock(5, 0, 360, RKind.sleep, "Sleep", "", false, ""),
  SeedBlock(5, 360, 400, RKind.care, "Wake, water, bath, get dressed", "Light on and straight to the bathroom. Towel and clothes are already out.", false, "wake"),
  SeedBlock(5, 400, 450, RKind.sadhana, "Morning sadhana", "45 to 50 minutes. If it takes the full hour, breakfast is 10 minutes.", true, "sadhanaAm"),
  SeedBlock(5, 450, 470, RKind.care, "Breakfast", "", false, ""),
  SeedBlock(5, 470, 480, RKind.walk, "Walk", "To the library or an empty classroom.", false, ""),
  SeedBlock(5, 480, 590, RKind.dsa, "DSA practice", "A new pattern from your own DSA track, then two problems on it. Take a break at 8:50.", true, "dsa"),
  SeedBlock(5, 770, 780, RKind.walk, "Walk to the mess", "", false, ""),
  SeedBlock(5, 780, 805, RKind.care, "Lunch", "", false, ""),
  SeedBlock(5, 805, 815, RKind.mind, "Journal", "Five lines, template below. Before you open your phone.", false, "journal"),
  SeedBlock(5, 815, 830, RKind.mind, "Right-hand practice", "Your 15-minute routine. Keep it light, you have just eaten.", false, "hand"),
  SeedBlock(5, 830, 840, RKind.walk, "Walk", "To the library.", false, ""),
  SeedBlock(5, 840, 950, RKind.study, "Study", "Functional Analysis and PDE problem sheets.", false, ""),
  SeedBlock(5, 960, 1010, RKind.study, "Study", "DBMS, and anything left from the DSA lab.", false, ""),
  SeedBlock(5, 1080, 1140, RKind.free, "Free hour", "Walk, sport, friends, a game. If the morning bath and sadhana were missed, they come first.", false, ""),
  SeedBlock(5, 1140, 1170, RKind.care, "Dinner", "", false, ""),
  SeedBlock(5, 1170, 1180, RKind.walk, "Walk to the library", "", false, ""),
  SeedBlock(5, 1180, 1290, RKind.study, "Study in the library", "Assignments due next week.", false, ""),
  SeedBlock(5, 1290, 1310, RKind.mind, "Close the books", "Tick off today, write tomorrow's list and your manifestations here, not in the room.", true, ""),
  SeedBlock(5, 1310, 1320, RKind.walk, "Walk back", "Turn on Do Not Disturb and open the guided audio before you reach the door.", false, ""),
  SeedBlock(5, 1320, 1330, RKind.care, "Face, lip balm, retainers", "Don't sit on the bed yet.", false, ""),
  SeedBlock(5, 1330, 1360, RKind.sadhana, "Night sadhana", "Fun comes after this, not before.", true, "sadhanaPm"),
  SeedBlock(5, 1360, 1380, RKind.free, "Wind down", "Anything light. Put out the towel and clothes for the morning.", true, "lights"),
  SeedBlock(5, 1380, 1440, RKind.sleep, "Sleep", "Lights out. Alarm for the morning is set.", false, ""),
  SeedBlock(6, 0, 360, RKind.sleep, "Sleep", "", false, ""),
  SeedBlock(6, 360, 420, RKind.sleep, "Planned lie-in", "One extra hour, on purpose.", false, ""),
  SeedBlock(6, 420, 460, RKind.care, "Wake, water, bath, get dressed", "Light on and straight to the bathroom. Towel and clothes are already out.", false, "wake"),
  SeedBlock(6, 460, 510, RKind.sadhana, "Morning sadhana", "45 to 50 minutes. If it takes the full hour, breakfast is 10 minutes.", true, "sadhanaAm"),
  SeedBlock(6, 510, 530, RKind.care, "Breakfast", "", false, ""),
  SeedBlock(6, 530, 540, RKind.walk, "Walk", "To the library or an empty classroom.", false, ""),
  SeedBlock(6, 540, 590, RKind.dsa, "DSA practice", "Redo the problems you got wrong this week.", true, "dsa"),
  SeedBlock(6, 720, 770, RKind.care, "Laundry, room, errands", "", false, ""),
  SeedBlock(6, 770, 780, RKind.walk, "Walk to the mess", "", false, ""),
  SeedBlock(6, 780, 805, RKind.care, "Lunch", "", false, ""),
  SeedBlock(6, 805, 815, RKind.mind, "Journal", "Five lines, template below. Before you open your phone.", false, "journal"),
  SeedBlock(6, 815, 830, RKind.mind, "Right-hand practice", "Your 15-minute routine. Keep it light, you have just eaten.", false, "hand"),
  SeedBlock(6, 830, 840, RKind.walk, "Walk", "To the library.", false, ""),
  SeedBlock(6, 840, 950, RKind.study, "Study", "This week's weakest subject.", false, ""),
  SeedBlock(6, 960, 1070, RKind.free, "Own project", "Game dev or anything you are building. It has its own hours, so it need not take the night.", false, ""),
  SeedBlock(6, 1080, 1140, RKind.free, "Free hour", "Walk, sport, friends, a game. If the morning bath and sadhana were missed, they come first.", false, ""),
  SeedBlock(6, 1140, 1170, RKind.care, "Dinner", "", false, ""),
  SeedBlock(6, 1170, 1320, RKind.free, "Evening off", "", false, ""),
  SeedBlock(6, 1320, 1330, RKind.care, "Face, lip balm, retainers", "Don't sit on the bed yet.", false, ""),
  SeedBlock(6, 1330, 1360, RKind.sadhana, "Night sadhana", "Fun comes after this, not before.", true, "sadhanaPm"),
  SeedBlock(6, 1360, 1440, RKind.free, "The rest of the night is yours", "", false, "lights"),
  SeedBlock(7, 0, 360, RKind.sleep, "Sleep", "", false, ""),
  SeedBlock(7, 360, 420, RKind.sleep, "Planned lie-in", "One extra hour, on purpose.", false, ""),
  SeedBlock(7, 420, 460, RKind.care, "Wake, water, bath, get dressed", "Light on and straight to the bathroom. Towel and clothes are already out.", false, "wake"),
  SeedBlock(7, 460, 510, RKind.sadhana, "Morning sadhana", "45 to 50 minutes. If it takes the full hour, breakfast is 10 minutes.", true, "sadhanaAm"),
  SeedBlock(7, 510, 530, RKind.care, "Breakfast", "", false, ""),
  SeedBlock(7, 530, 540, RKind.walk, "Walk", "To the library or an empty classroom.", false, ""),
  SeedBlock(7, 540, 590, RKind.dsa, "DSA practice", "Three problems from memory, or build something small with this week's structure, such as pathfinding on a grid.", true, "dsa"),
  SeedBlock(7, 600, 710, RKind.care, "Laundry, room, call home", "", false, ""),
  SeedBlock(7, 720, 770, RKind.mind, "Weekly review", "Read the seven journal pages, pick one pattern, then place next week's study blocks.", false, ""),
  SeedBlock(7, 770, 780, RKind.walk, "Walk to the mess", "", false, ""),
  SeedBlock(7, 780, 805, RKind.care, "Lunch", "", false, ""),
  SeedBlock(7, 805, 815, RKind.mind, "Journal", "Five lines, template below. Before you open your phone.", false, "journal"),
  SeedBlock(7, 815, 830, RKind.mind, "Right-hand practice", "Your 15-minute routine. Keep it light, you have just eaten.", false, "hand"),
  SeedBlock(7, 830, 840, RKind.walk, "Walk", "To the library.", false, ""),
  SeedBlock(7, 840, 950, RKind.study, "Study", "Backlog and assignments.", false, ""),
  SeedBlock(7, 960, 1070, RKind.free, "Own project", "Game dev or anything you are building. It has its own hours, so it need not take the night.", false, ""),
  SeedBlock(7, 1080, 1140, RKind.free, "Free hour", "Walk, sport, friends, a game. If the morning bath and sadhana were missed, they come first.", false, ""),
  SeedBlock(7, 1140, 1170, RKind.care, "Dinner", "", false, ""),
  SeedBlock(7, 1170, 1180, RKind.walk, "Walk to the library", "", false, ""),
  SeedBlock(7, 1180, 1290, RKind.study, "Study in the library", "Functional Analysis sheet for tomorrow's 8 am tutorial.", false, ""),
  SeedBlock(7, 1290, 1310, RKind.mind, "Close the books", "Tick off today, write tomorrow's list and your manifestations here, not in the room.", true, ""),
  SeedBlock(7, 1310, 1320, RKind.walk, "Walk back", "Turn on Do Not Disturb and open the guided audio before you reach the door.", false, ""),
  SeedBlock(7, 1320, 1330, RKind.care, "Face, lip balm, retainers", "Don't sit on the bed yet.", false, ""),
  SeedBlock(7, 1330, 1360, RKind.sadhana, "Night sadhana", "Fun comes after this, not before.", true, "sadhanaPm"),
  SeedBlock(7, 1360, 1380, RKind.free, "Wind down", "Anything light. Put out the towel and clothes for the morning.", true, "lights"),
  SeedBlock(7, 1380, 1440, RKind.sleep, "Sleep", "Lights out. Alarm for the morning is set.", false, ""),
];

class SeedExam {
  final String course;
  final Cat cat;
  final String date;
  final int start;
  final int minutes;
  const SeedExam(this.course, this.cat, this.date, this.start, this.minutes);
}

const examNote = 'Tentative timetable (23 Dec 2026). Check it on ERP.';

const sem32Exams = <SeedExam>[
  SeedExam('dsa', Cat.midsem, '2027-03-07', 9 * 60 + 30, 90),
  SeedExam('dg', Cat.midsem, '2027-03-08', 9 * 60 + 30, 90),
  SeedExam('fa', Cat.midsem, '2027-03-09', 14 * 60, 90),
  SeedExam('pde', Cat.midsem, '2027-03-13', 16 * 60, 90),
  SeedExam('mup', Cat.midsem, '2027-03-14', 11 * 60 + 30, 90),
  SeedExam('dbms', Cat.midsem, '2027-03-15', 9 * 60 + 30, 90),
  SeedExam('dbms', Cat.compre, '2027-05-03', 8 * 60, 180),
  SeedExam('mup', Cat.compre, '2027-05-06', 8 * 60, 180),
  SeedExam('dg', Cat.compre, '2027-05-08', 8 * 60, 180),
  SeedExam('dsa', Cat.compre, '2027-05-13', 8 * 60, 180),
  SeedExam('fa', Cat.compre, '2027-05-14', 8 * 60, 180),
  SeedExam('pde', Cat.compre, '2027-05-18', 8 * 60, 180),
];

/// The mid-semester exam week, when regular classes stop.
const sem32Breaks = <List<String>>[
  ['2027-03-08', '2027-03-15', 'Mid-semester exams'],
];

class SeedTask {
  final String date;
  final String title;
  final int? start;
  final int? remind;
  final String note;
  const SeedTask(this.date, this.title, this.start, this.remind, this.note);
}

const _shiftNote = 'From your routine page: move your sleep before classes start. Note when you wake in the daily list.';

/// "Move your sleep before classes start", 28 Dec to 7 Jan.
const sleepShift = <SeedTask>[
  SeedTask('2026-12-28', 'In bed by 12:00, no alarm', 23 * 60 + 45, 23 * 60 + 15, _shiftNote),
  SeedTask('2026-12-29', 'In bed by 12:00, no alarm', 23 * 60 + 45, 23 * 60 + 15, _shiftNote),
  SeedTask('2026-12-30', 'In bed by 12:00, no alarm', 23 * 60 + 45, 23 * 60 + 15, _shiftNote),
  SeedTask('2026-12-31', "New Year's Eve: enjoy it, still no alarm", null, null, _shiftNote),
  SeedTask('2027-01-01', 'Lights out 12:00, alarm at 7:30', 23 * 60 + 45, 23 * 60 + 15, _shiftNote),
  SeedTask('2027-01-02', 'Lights out 11:45 pm, alarm at 7:00', 23 * 60 + 45, 23 * 60 + 15, _shiftNote),
  SeedTask('2027-01-03', 'Lights out 11:30 pm, alarm at 6:45', 23 * 60 + 30, 23 * 60, _shiftNote),
  SeedTask('2027-01-04', 'Lights out 11:15 pm, alarm at 6:30', 23 * 60 + 15, 22 * 60 + 45, _shiftNote),
  SeedTask('2027-01-05', 'Lights out 11:00 pm, alarm at 6:15', 23 * 60, 22 * 60 + 30, _shiftNote),
  SeedTask('2027-01-06', 'Lights out 11:00 pm, alarm at 6:00', 23 * 60, 22 * 60 + 30, _shiftNote),
  SeedTask('2027-01-06', 'Registration: set your real lab and tutorial sections in Timetable', null, null,
      'DSA lab, DBMS lab, MuP tutorial and MuP lab were set to the routine page\'s suggested sections.'),
  SeedTask('2027-01-07', 'Classes begin: full routine from today', null, null, ''),
];

/// Your "DSA roadmap to SI season" sheet, week by week.
const dsaRoadmap = <RoadmapWeek>[
  RoadmapWeek(1, '2026-12-28', 'Learn C++: C++ Basics (15 left), STL (11)\nMath Basics (8)\nRecursion (8)', 'C++ Language Basics (2), Complexity Analysis (2), C++ STL (3), Maths Basics (2), Recursion theory (5)', 42, 'None yet', 'Finish C++ Basics before you go further into STL.', 20, 'Foundations'),
  RoadmapWeek(2, '2027-01-04', 'Sorting: Basic Sorts (5), Divide & Conquer Sorts (4)\nArrays: Array Fundamentals (11)\nHashing: Hashing Basics (5)', 'Sorting (6), Hashing (1)', 25, 'None yet', 'The load drops here because the semester starts.', 15, 'Foundations'),
  RoadmapWeek(3, '2027-01-11', 'Arrays: Hashing, Kadane, Rearrangement & Matrix (11)\nHashing: Prefix Sum + Hash Map (6)', 'None', 17, 'None yet', 'If you take CS F212 (DBMS) this semester, learn its SQL well. Company tests ask it.', 12, 'Foundations'),
  RoadmapWeek(4, '2027-01-18', 'Arrays: Advanced Arrays (10)\nSliding Window: Fixed-Size Window (5)', 'Sliding Window: Max Points From Cards', 15, 'None yet', '', 12, 'Foundations'),
  RoadmapWeek(5, '2027-01-25', 'Sliding Window: Variable-Size (8), Advanced Windows (4)', 'None', 12, 'None yet', '', 11, 'Foundations'),
  RoadmapWeek(6, '2027-02-01', 'Binary Search: Sorted/Rotated Arrays (13)', 'Binary Search: Introduction, Lower and Upper Bound', 13, 'None yet', '', 10, 'Foundations'),
  RoadmapWeek(7, '2027-02-08', 'Binary Search: On the Answer (12)', 'Binary Search: Square Root', 12, 'None yet', '', 10, 'Foundations'),
  RoadmapWeek(8, '2027-02-15', 'Strings: String Basics (8), Frequency, Parsing & Substrings (7)', 'String Basics (1)', 15, 'One past contest, timed for 90 minutes.', '', 12, 'Foundations'),
  RoadmapWeek(9, '2027-02-22', 'Stacks & Queues: Implementation, Parentheses (9)', 'Stacks & Queues: Implementation (8)', 9, 'First live one: Sunday 28 February, 8 AM.', '', 11, 'Foundations'),
  RoadmapWeek(10, '2027-03-01', 'Nothing new', 'None', 0, 'Skip', 'Mid-semester prep.', 0, 'Exams'),
  RoadmapWeek(11, '2027-03-08', 'Nothing new', 'None', 0, 'Skip', 'Mid-semester exams, 8 to 15 March.', 0, 'Exams'),
  RoadmapWeek(12, '2027-03-15', 'Linked List: Singly Linked List Operations (11)\nBit Manipulation: Bit Basics (9)', 'Linked List: the 3 singly linked list lessons\nBit Manipulation (5)', 20, 'Skip', 'Exams end on Monday, so start on Tuesday.', 12, 'Core patterns'),
  RoadmapWeek(13, '2027-03-22', 'Linked List: Fast/Slow Pointers, Reversal & LL Arithmetic (15)', 'None', 15, 'Sunday 8 AM. Solve Q1, try Q2.', '', 11, 'Core patterns'),
  RoadmapWeek(14, '2027-03-29', 'Stacks & Queues: Monotonic Stack (12)', 'Stacks & Queues: Next Greater Element', 12, 'Sunday 8 AM. Solve Q1, try Q2.', '', 14, 'Core patterns'),
  RoadmapWeek(15, '2027-04-05', 'Recursion[PatternWise]: Warm-up (5)\nBit Manipulation: XOR & Bitmask Problems (7)', 'None', 12, 'Sunday 8 AM. Solve Q1, try Q2.', '', 11, 'Core patterns'),
  RoadmapWeek(16, '2027-04-12', 'Recursion[PatternWise]: Pick / Not-Pick (11)', 'Recursion: Power Set, Printing All Subsequences', 11, 'Sunday 8 AM. Solve Q1, try Q2.', '', 12, 'Core patterns'),
  RoadmapWeek(17, '2027-04-19', 'Recursion[PatternWise]: Backtracking (5)\nStacks & Queues: Design Problems (3)', 'None', 8, 'Sunday 8 AM. Solve Q1, try Q2.', '', 10, 'Core patterns'),
  RoadmapWeek(18, '2027-04-26', 'Nothing new', 'None', 0, 'Skip', 'Comprehensive exam prep.', 0, 'Exams'),
  RoadmapWeek(19, '2027-05-03', 'Nothing new', 'None', 0, 'Skip', 'Comprehensive exams, 3 to 18 May.', 0, 'Exams'),
  RoadmapWeek(20, '2027-05-10', 'Nothing new', 'None', 0, 'Skip', 'Comprehensive exams, 3 to 18 May.', 0, 'Exams'),
  RoadmapWeek(21, '2027-05-17', 'Heaps: Basics (5), Top-K & K-Way Merge (7), Two Heaps & Heap + Greedy (5)\nGreedy: Basics (4)', 'Heaps (4), Greedy (2)', 21, 'Sunday 8 AM. Solve Q1 and Q2.', 'Exams end on 18 May, so this is a short week.', 20, 'Trees, graphs, DP'),
  RoadmapWeek(22, '2027-05-24', 'Greedy: Scheduling, Jump Game & Intervals (11)\nBinary Trees: Traversals (6), Height, Diameter, Views & Comparison (13)', 'Binary Trees (6)', 30, 'Sunday 8 AM. Solve Q1 and Q2.', 'OOP, 4 hours: overloading and overriding, abstract classes and interfaces, the diamond problem.', 29, 'Trees, graphs, DP'),
  RoadmapWeek(23, '2027-05-31', 'Binary Trees: LCA, Construction & Advanced (12)\nBinary Search Tree (15)', 'Binary Search Tree (3)', 27, 'Sunday 8 AM. Solve Q1 and Q2.', 'DBMS, 5 hours: joins, indexes, normal forms, transactions.', 27, 'Trees, graphs, DP'),
  RoadmapWeek(24, '2027-06-07', 'Graphs: Theory and Traversals (6), BFS/DFS (13), Topo Sort (9)', 'Graphs: Theory and Traversals (4), Cycles (5)', 28, 'Sunday 8 AM. Solve Q1 and Q2.', 'SQL, 4 hours: write 15 queries. Read the Internship Chronicles and list your target companies.', 30, 'Trees, graphs, DP'),
  RoadmapWeek(25, '2027-06-14', 'Graphs: Shortest Path (12), Minimum Spanning Tree (10)', 'Graphs: Shortest Path (3), Minimum Spanning Tree (5)', 22, 'Sunday 8 AM. Solve Q1 and Q2.', 'OS, 4 hours: processes and threads, semaphores, deadlock, virtual memory.', 28, 'Trees, graphs, DP'),
  RoadmapWeek(26, '2027-06-21', 'Dynamic Programming: 1D DP (7), 2D/3D DP & Grids (8), Subsequences & Knapsack (11)', 'Dynamic Programming: 1D (2), Grids (2), Knapsack (2)', 26, 'Sunday 8 AM. Solve Q1 and Q2.', 'OS scheduling, then networks (TCP and UDP), 4 hours in all. Draft your resume.', 28, 'Trees, graphs, DP'),
  RoadmapWeek(27, '2027-06-28', 'Dynamic Programming: Strings (11), Stocks (5), LIS (7)', 'Dynamic Programming: Strings (2), Stocks (1)', 23, 'Sunday 8 AM. Q1 and Q2 in 45 minutes, then try Q3.', 'Get the resume reviewed. Practise explaining each project in two minutes.', 28, 'Trees, graphs, DP'),
  RoadmapWeek(28, '2027-07-05', 'July problems tab, week 28 (20)', 'None', 20, 'Sunday 8 AM. Q1 and Q2 in 45 minutes, then try Q3.', "3 timed tests from Launchpad's Company OA page. Use spare hours to catch up.", 27, 'Test practice'),
  RoadmapWeek(29, '2027-07-12', 'July problems tab, week 29 (15)', 'None', 15, 'Sunday 8 AM. Q1 and Q2 in 45 minutes, then try Q3.', '4 timed company tests, 2 mock interviews, probability questions.', 29, 'Test practice'),
  RoadmapWeek(30, '2027-07-19', 'July problems tab, week 30 (12)', 'None', 12, 'Sunday 8 AM. Q1 and Q2 in 45 minutes, then try Q3.', '3 timed company tests, 2 mock interviews, every starred problem once more.', 27, 'Test practice'),
];

/// The roadmap week a date falls in, or null outside 28 Dec 2026 – 25 Jul 2027.
RoadmapWeek? roadmapWeekFor(DateTime d) {
  final key = dkey(d);
  RoadmapWeek? hit;
  for (final w in dsaRoadmap) {
    if (w.starts.compareTo(key) <= 0) hit = w;
  }
  if (hit == null) return null;
  final end = dkey(addDays(parseKey(hit.starts), 6));
  return key.compareTo(end) <= 0 ? hit : null;
}

/// The daily list's starting rows. Edit them under More, Daily list.
List<LogItem> defaultLogItems() => [
      LogItem(
        id: 'woke',
        name: 'Woke up',
        type: LogType.time,
        targetTime: 6 * 60,
        winStart: 3 * 60,
        winEnd: 13 * 60,
        tag: 'wake',
        words: ['woke', 'wake up', 'woken', 'got up', 'get up', 'utha', 'uthi', 'uth gaya', 'uth gayi', 'jaga', 'jaagi', 'jaaga', 'उठा', 'उठी', 'जागा', 'जागी'],
        color: 0xFFF6BF26,
        icon: 'sun',
      ),
      LogItem(
        id: 'slept',
        name: 'Slept',
        type: LogType.time,
        targetTime: 23 * 60,
        winStart: 20 * 60,
        winEnd: 29 * 60,
        tag: 'lights',
        words: ['slept', 'went to bed', 'in bed', 'lights out', 'fell asleep', 'soya', 'soyi', 'so gaya', 'so gayi', 'sone gaya', 'सोया', 'सोई', 'सो गया', 'सो गई'],
        color: 0xFF7986CB,
        icon: 'moon',
        previousNight: true,
      ),
      LogItem(
        id: 'bath',
        name: 'Bath',
        type: LogType.time,
        targetTime: 6 * 60,
        winStart: 3 * 60,
        winEnd: 23 * 60,
        grace: 40,
        tag: 'wake',
        words: ['bath', 'bathed', 'shower', 'showered', 'nahaya', 'nahayi', 'nahaye', 'naha liya', 'naha li', 'nahana', 'snan', 'नहाया', 'नहाई', 'नहा', 'स्नान'],
        color: 0xFF26A69A,
        icon: 'bath',
      ),
      LogItem(
        id: 'sadhanaAm',
        name: 'Morning sadhana',
        type: LogType.timeDur,
        targetTime: 6 * 60 + 40,
        targetMinutes: 45,
        winStart: 3 * 60,
        winEnd: 20 * 60,
        grace: 20,
        tag: 'sadhanaAm',
        words: ['sadhana', 'sadhna', 'saadhna', 'saadhana', 'meditation', 'meditate', 'meditated', 'dhyan', 'dhyaan', 'साधना', 'ध्यान'],
        color: 0xFFF49A2C,
        icon: 'sadhana',
      ),
      LogItem(
        id: 'hand',
        name: 'Right-hand practice',
        type: LogType.yesno,
        targetMinutes: 15,
        tag: 'hand',
        words: ['right hand', 'right-hand', 'hand practice', 'hand training', 'haath', 'hath', 'हाथ'],
        color: 0xFF66BB6A,
        icon: 'hand',
      ),
      LogItem(
        id: 'sadhanaPm',
        name: 'Night sadhana',
        type: LogType.timeDur,
        targetTime: 22 * 60 + 10,
        targetMinutes: 30,
        winStart: 15 * 60,
        winEnd: 27 * 60,
        grace: 20,
        tag: 'sadhanaPm',
        words: ['sadhana', 'sadhna', 'saadhna', 'saadhana', 'meditation', 'meditate', 'meditated', 'dhyan', 'dhyaan', 'साधना', 'ध्यान'],
        color: 0xFFAB47BC,
        icon: 'sadhana',
      ),
      LogItem(
        id: 'mood',
        name: 'Mood',
        type: LogType.rating,
        words: ['mood', 'feeling', 'felt', 'मूड'],
        color: 0xFFEC407A,
        icon: 'mood',
      ),
    ];
