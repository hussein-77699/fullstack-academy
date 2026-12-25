import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'curriculum.dart';
import 'models.dart';

class LessonProgress {
  int quizBest = -1; // -1 = not attempted
  int quizTotal = 0;
  bool quizPassed = false;
  bool exercisePassed = false;
  int exerciseAttempts = 0;
  int hintsUsed = 0;
  String code = '';
  String explainText = '';
  bool explainDone = false;

  bool get completed => quizPassed && exercisePassed;

  Map<String, dynamic> toJson() => {
        'quizBest': quizBest,
        'quizTotal': quizTotal,
        'quizPassed': quizPassed,
        'exercisePassed': exercisePassed,
        'exerciseAttempts': exerciseAttempts,
        'hintsUsed': hintsUsed,
        'code': code,
        'explainText': explainText,
        'explainDone': explainDone,
      };

  static LessonProgress fromJson(Map<String, dynamic> j) {
    final p = LessonProgress();
    p.quizBest = j['quizBest'] as int? ?? -1;
    p.quizTotal = j['quizTotal'] as int? ?? 0;
    p.quizPassed = j['quizPassed'] as bool? ?? false;
    p.exercisePassed = j['exercisePassed'] as bool? ?? false;
    p.exerciseAttempts = j['exerciseAttempts'] as int? ?? 0;
    p.hintsUsed = j['hintsUsed'] as int? ?? 0;
    p.code = j['code'] as String? ?? '';
    p.explainText = j['explainText'] as String? ?? '';
    p.explainDone = j['explainDone'] as bool? ?? false;
    return p;
  }
}

class ExamResult {
  int score = 0;
  int total = 0;
  bool passed = false;
  int attempts = 0;
  String date = '';

  Map<String, dynamic> toJson() => {
        'score': score,
        'total': total,
        'passed': passed,
        'attempts': attempts,
        'date': date,
      };

  static ExamResult fromJson(Map<String, dynamic> j) {
    final e = ExamResult();
    e.score = j['score'] as int? ?? 0;
    e.total = j['total'] as int? ?? 0;
    e.passed = j['passed'] as bool? ?? false;
    e.attempts = j['attempts'] as int? ?? 0;
    e.date = j['date'] as String? ?? '';
    return e;
  }
}

class ProjectProgress {
  List<int> stagesDone = [];
  List<int> acceptanceDone = [];
  String code = '';
  bool completed = false;

  Map<String, dynamic> toJson() => {
        'stagesDone': stagesDone,
        'acceptanceDone': acceptanceDone,
        'code': code,
        'completed': completed,
      };

  static ProjectProgress fromJson(Map<String, dynamic> j) {
    final p = ProjectProgress();
    p.stagesDone = ((j['stagesDone'] as List?) ?? []).cast<int>();
    p.acceptanceDone = ((j['acceptanceDone'] as List?) ?? []).cast<int>();
    p.code = j['code'] as String? ?? '';
    p.completed = j['completed'] as bool? ?? false;
    return p;
  }
}

class AcademyState extends ChangeNotifier {
  static const _key = 'academy_state_v1';

  bool dark = true;
  bool independentMode = true;
  String studentName = 'حسين';
  Map<String, LessonProgress> lessons = {};
  Map<String, ExamResult> exams = {}; // key: level id or 'final'
  Map<String, ProjectProgress> projects = {};
  int studySeconds = 0;
  List<String> activityDays = []; // yyyy-mm-dd
  String playgroundHtml = '<h1>مرحباً بالعالم</h1>\n<p>عدّل الكود ثم اضغط تشغيل</p>';
  String playgroundCss = 'h1 { color: #2563eb; font-family: sans-serif; }';
  String playgroundJs = "console.log('أهلاً من JavaScript');";

  LessonProgress lesson(String id) =>
      lessons.putIfAbsent(id, LessonProgress.new);
  LessonProgress? lessonOrNull(String id) => lessons[id];
  ProjectProgress project(String id) =>
      projects.putIfAbsent(id, ProjectProgress.new);
  ProjectProgress? projectOrNull(String id) => projects[id];

  // ---- gating ----
  bool isLessonUnlocked(Lesson lesson) {
    final all = allLessons;
    final idx = all.indexWhere((l) => l.id == lesson.id);
    if (idx <= 0) return true;
    final prev = lessons[all[idx - 1].id];
    return prev != null && prev.completed;
  }

  bool isLevelComplete(Level level) => level.lessons
      .every((l) => lessons[l.id]?.completed ?? false);

  bool isExamUnlocked(Level level) => isLevelComplete(level);

  Lesson? get currentLesson {
    for (final l in allLessons) {
      if (!(lessons[l.id]?.completed ?? false)) return l;
    }
    return null;
  }

  int get completedLessons =>
      allLessons.where((l) => lessons[l.id]?.completed ?? false).length;

  double get curriculumPercent =>
      allLessons.isEmpty ? 0 : completedLessons / allLessons.length;

  int get completedProjects =>
      allProjects.where((p) => projects[p.id]?.completed ?? false).length;

  int get passedExams => exams.values.where((e) => e.passed).length;

  int get xp {
    var x = 0;
    for (final p in lessons.values) {
      if (p.quizPassed) x += 20;
      if (p.exercisePassed) x += 30;
      if (p.explainDone) x += 10;
    }
    for (final e in exams.values) {
      if (e.passed) x += 100;
    }
    for (final p in projects.values) {
      if (p.completed) x += 80;
    }
    return x;
  }

  /// Failed-but-not-yet-passed exercises, for the review queue.
  List<Lesson> get reviewQueue => allLessons.where((l) {
        final p = lessons[l.id];
        return p != null && p.exerciseAttempts > 0 && !p.exercisePassed;
      }).toList();

  double levelSkill(Level level) {
    if (level.lessons.isEmpty) return 0;
    var pts = 0.0;
    for (final l in level.lessons) {
      final p = lessons[l.id];
      if (p == null) continue;
      if (p.quizPassed) pts += 0.5;
      if (p.exercisePassed) pts += 0.5;
    }
    return pts / level.lessons.length;
  }

  List<Level> get strengths {
    final scored = allLevels
        .where((l) => l.lessons.any((x) => lessons[x.id]?.quizBest != null &&
            (lessons[x.id]?.quizBest ?? -1) >= 0))
        .toList()
      ..sort((a, b) => levelSkill(b).compareTo(levelSkill(a)));
    return scored.where((l) => levelSkill(l) >= 0.5).take(3).toList();
  }

  List<Level> get weaknesses {
    final attempted = allLevels
        .where((l) => l.lessons.any((x) =>
            (lessons[x.id]?.exerciseAttempts ?? 0) > 0 ||
            (lessons[x.id]?.quizBest ?? -1) >= 0))
        .toList()
      ..sort((a, b) => levelSkill(a).compareTo(levelSkill(b)));
    return attempted.where((l) => levelSkill(l) < 1).take(3).toList();
  }

  int get streak {
    if (activityDays.isEmpty) return 0;
    final days = activityDays.toSet();
    var count = 0;
    var d = DateTime.now();
    String fmt(DateTime x) =>
        '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    if (!days.contains(fmt(d))) {
      d = d.subtract(const Duration(days: 1));
      if (!days.contains(fmt(d))) return 0;
    }
    while (days.contains(fmt(d))) {
      count++;
      d = d.subtract(const Duration(days: 1));
    }
    return count;
  }

  List<(String, String, bool)> get achievements => [
        ('أول خطوة', 'أكمل أول درس', completedLessons >= 1),
        ('منطلق', 'أكمل 5 دروس', completedLessons >= 5),
        ('نصف الطريق', 'أكمل 18 درساً', completedLessons >= 18),
        ('خريج المنهج', 'أكمل كل الدروس الـ36', completedLessons >= 36),
        ('أول امتحان', 'اجتز امتحان مستوى', passedExams >= 1),
        ('باني المشاريع', 'أكمل 3 مشاريع', completedProjects >= 3),
        ('محترف المشاريع', 'أكمل 10 مشاريع', completedProjects >= 10),
        ('مثابر', 'سلسلة تعلم 3 أيام', streak >= 3),
        ('نجم XP', 'اجمع 500 نقطة خبرة', xp >= 500),
        (
          'مطور مستقل',
          'اجتز الامتحان النهائي المستقل',
          exams['final']?.passed ?? false
        ),
      ];

  void touchActivity() {
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (!activityDays.contains(today)) activityDays.add(today);
  }

  // ---- persistence ----
  Map<String, dynamic> toJson() => {
        'dark': dark,
        'independentMode': independentMode,
        'studentName': studentName,
        'lessons': lessons.map((k, v) => MapEntry(k, v.toJson())),
        'exams': exams.map((k, v) => MapEntry(k, v.toJson())),
        'projects': projects.map((k, v) => MapEntry(k, v.toJson())),
        'studySeconds': studySeconds,
        'activityDays': activityDays,
        'playgroundHtml': playgroundHtml,
        'playgroundCss': playgroundCss,
        'playgroundJs': playgroundJs,
      };

  void loadFromJson(Map<String, dynamic> j) {
    dark = j['dark'] as bool? ?? true;
    independentMode = j['independentMode'] as bool? ?? true;
    studentName = j['studentName'] as String? ?? 'حسين';
    lessons = ((j['lessons'] as Map?) ?? {}).map((k, v) => MapEntry(
        k as String, LessonProgress.fromJson((v as Map).cast<String, dynamic>())));
    exams = ((j['exams'] as Map?) ?? {}).map((k, v) => MapEntry(
        k as String, ExamResult.fromJson((v as Map).cast<String, dynamic>())));
    projects = ((j['projects'] as Map?) ?? {}).map((k, v) => MapEntry(k as String,
        ProjectProgress.fromJson((v as Map).cast<String, dynamic>())));
    studySeconds = j['studySeconds'] as int? ?? 0;
    activityDays = ((j['activityDays'] as List?) ?? []).cast<String>();
    playgroundHtml = j['playgroundHtml'] as String? ?? playgroundHtml;
    playgroundCss = j['playgroundCss'] as String? ?? playgroundCss;
    playgroundJs = j['playgroundJs'] as String? ?? playgroundJs;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        loadFromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // Corrupt saved state: start fresh rather than crash.
      }
    }
    notifyListeners();
  }

  Future<void> save() async {
    touchActivity();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(toJson()));
    notifyListeners();
  }

  Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    lessons = {};
    exams = {};
    projects = {};
    studySeconds = 0;
    activityDays = [];
    notifyListeners();
  }
}
