import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fullstack_academy_offline/curriculum.dart';
import 'package:fullstack_academy_offline/editor.dart';
import 'package:fullstack_academy_offline/models.dart';
import 'package:fullstack_academy_offline/state.dart';

void main() {
  group('curriculum integrity', () {
    test('13 levels and 36 lessons', () {
      expect(allLevels.length, 13);
      expect(allLessons.length, 36);
      expect(allLevels.map((l) => l.id).toList(),
          List.generate(13, (i) => i + 1));
    });

    test('every lesson is complete real content', () {
      final ids = <String>{};
      for (final lesson in allLessons) {
        expect(ids.add(lesson.id), isTrue, reason: 'duplicate ${lesson.id}');
        expect(lesson.title, isNotEmpty);
        expect(lesson.goal.length, greaterThan(10));
        expect(lesson.simple.length, greaterThan(30));
        expect(lesson.detailed.length, greaterThan(80));
        expect(lesson.code, isNotEmpty);
        expect(lesson.lineNotes.length, inInclusiveRange(3, 6));
        expect(lesson.quiz.length, 3);
        for (final q in lesson.quiz) {
          expect(q.options.length, 4);
          expect(q.correct, inInclusiveRange(0, 3));
          expect(q.why, isNotEmpty);
        }
        expect(lesson.exercise.prompt, isNotEmpty);
        expect(lesson.exercise.checks.length, inInclusiveRange(2, 6));
        expect(lesson.exercise.hints.length, 3);
        expect(lesson.challenge, isNotEmpty);
        expect(lesson.summary.length, greaterThan(20));
      }
    });

    test('exercise starters do not already pass all text checks', () {
      for (final lesson in allLessons) {
        final textChecks = lesson.exercise.checks
            .where((c) => c.type != 'js')
            .toList();
        if (textChecks.length == lesson.exercise.checks.length) {
          final results = textChecks
              .map((c) => evalTextCheck(c, lesson.exercise.starter))
              .toList();
          expect(allPassed(results), isFalse,
              reason: '${lesson.id} starter already passes');
        }
      }
    });

    test('29 projects: 16 main + 13 mini, all complete', () {
      expect(allProjects.length, 29);
      expect(allProjects.where((p) => p.levelId == 0).length, 16);
      expect(allProjects.where((p) => p.levelId > 0).length, 13);
      for (final p in allProjects) {
        expect(p.requirements.length, greaterThanOrEqualTo(4));
        expect(p.stages.length, greaterThanOrEqualTo(4));
        expect(p.acceptance.length, greaterThanOrEqualTo(4));
        expect(p.starter, isNotEmpty);
      }
    });
  });

  group('gating', () {
    test('first lesson unlocked, second locked until first completed', () {
      final s = AcademyState();
      expect(s.isLessonUnlocked(allLessons[0]), isTrue);
      expect(s.isLessonUnlocked(allLessons[1]), isFalse);
      final p = s.lesson(allLessons[0].id);
      p.quizPassed = true;
      expect(s.isLessonUnlocked(allLessons[1]), isFalse,
          reason: 'quiz alone is not enough');
      p.exercisePassed = true;
      expect(s.isLessonUnlocked(allLessons[1]), isTrue);
    });

    test('level exam locked until all level lessons complete', () {
      final s = AcademyState();
      final level = allLevels.first;
      expect(s.isExamUnlocked(level), isFalse);
      for (final l in level.lessons) {
        final p = s.lesson(l.id);
        p.quizPassed = true;
        p.exercisePassed = true;
      }
      expect(s.isExamUnlocked(level), isTrue);
      expect(s.isLevelComplete(level), isTrue);
    });
  });

  group('grading logic', () {
    test('contains / notContains checks', () {
      expect(
          evalTextCheck(const Check('x', 'contains', '<h1'), '<h1>Hi</h1>'),
          isTrue);
      expect(
          evalTextCheck(const Check('x', 'contains', '<h1'), '<p>Hi</p>'),
          isFalse);
      expect(
          evalTextCheck(
              const Check('x', 'notContains', 'var '), 'let x = 1;'),
          isTrue);
    });

    test('allPassed requires every test and non-empty', () {
      expect(allPassed([true, true]), isTrue);
      expect(allPassed([true, false]), isFalse);
      expect(allPassed([]), isFalse);
    });

    test('run document embeds checks and bridge, escapes script close', () {
      final doc = buildRunDocument(
        'function add(a,b){ return a+b; } // </script>',
        [const Check('add works', 'js', 'add(2,3)===5')],
      );
      expect(doc, contains('AcademyBridge'));
      expect(doc, contains('add(2,3)===5'));
      expect(doc, contains(r'<\/script>'));
      final htmlDoc = buildRunDocument('<h1>Hi</h1>', const []);
      expect(htmlDoc, contains('<h1>Hi</h1>'));
    });
  });

  group('progress persistence model', () {
    test('JSON round-trip preserves progress, settings and code', () {
      final s = AcademyState();
      s.dark = false;
      s.independentMode = true;
      s.studentName = 'حسين';
      s.studySeconds = 3600;
      s.activityDays = ['2026-12-24'];
      final p = s.lesson(allLessons[0].id);
      p.quizBest = 3;
      p.quizTotal = 3;
      p.quizPassed = true;
      p.exercisePassed = true;
      p.code = 'function x(){}';
      s.exams['1'] = ExamResult()
        ..score = 8
        ..total = 9
        ..passed = true
        ..attempts = 1
        ..date = '2026-12-24';
      final proj = s.project(allProjects[0].id);
      proj.stagesDone = [0, 1];
      proj.acceptanceDone = [0];
      proj.code = '<h1>me</h1>';

      final restored = AcademyState()
        ..loadFromJson(
            jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(restored.dark, isFalse);
      expect(restored.studentName, 'حسين');
      expect(restored.studySeconds, 3600);
      expect(restored.completedLessons, 1);
      expect(restored.lessonOrNull(allLessons[0].id)?.code, 'function x(){}');
      expect(restored.exams['1']?.passed, isTrue);
      expect(restored.projectOrNull(allProjects[0].id)?.stagesDone, [0, 1]);
      expect(restored.xp, greaterThan(0));
      expect(restored.isLessonUnlocked(allLessons[1]), isTrue);
    });

    test('review queue contains failed exercises only', () {
      final s = AcademyState();
      final p = s.lesson(allLessons[0].id);
      p.exerciseAttempts = 2;
      expect(s.reviewQueue.map((l) => l.id), contains(allLessons[0].id));
      p.exercisePassed = true;
      expect(s.reviewQueue, isEmpty);
    });
  });
}
