class QuizQ {
  final String q;
  final List<String> options;
  final int correct;
  final String why;
  const QuizQ(this.q, this.options, this.correct, this.why);
}

/// type: 'contains' | 'notContains' | 'js' (JS boolean expression evaluated
/// in the sandboxed WebView after the learner code runs; DOM is available).
class Check {
  final String label;
  final String type;
  final String value;
  const Check(this.label, this.type, this.value);
}

class Exercise {
  final String prompt;
  final String starter;
  final List<Check> checks;
  final List<String> hints; // progressive, revealed one at a time
  const Exercise(this.prompt, this.starter, this.checks, this.hints);
}

class Lesson {
  final String id;
  final int levelId;
  final String title;
  final String goal;
  final String simple;
  final String detailed;
  final String code;
  final String codeLang;
  final List<String> lineNotes;
  final List<QuizQ> quiz;
  final Exercise exercise;
  final String challenge; // no hints
  final String summary;
  const Lesson(
    this.id,
    this.levelId,
    this.title,
    this.goal,
    this.simple,
    this.detailed,
    this.code,
    this.codeLang,
    this.lineNotes,
    this.quiz,
    this.exercise,
    this.challenge,
    this.summary,
  );
}

class Level {
  final int id;
  final String title;
  final String subtitle;
  final String emoji;
  final List<Lesson> lessons;
  const Level(this.id, this.title, this.subtitle, this.emoji, this.lessons);
}

class Project {
  final String id;
  final String title;
  final String tier; // مبتدئ/متوسط/متقدم/احترافي/مشروع وحدة
  final int levelId; // 0 = main project, otherwise mini unit project
  final String desc;
  final List<String> requirements;
  final List<String> stages;
  final List<String> acceptance;
  final String starter;
  const Project(
    this.id,
    this.title,
    this.tier,
    this.levelId,
    this.desc,
    this.requirements,
    this.stages,
    this.acceptance,
    this.starter,
  );
}
