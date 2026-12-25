import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'curriculum.dart';
import 'editor.dart';
import 'models.dart';
import 'state.dart';

void main() => runApp(const AcademyApp());

class AcademyApp extends StatefulWidget {
  const AcademyApp({super.key});
  @override
  State<AcademyApp> createState() => _AcademyAppState();
}

class _AcademyAppState extends State<AcademyApp> {
  final AcademyState state = AcademyState();
  bool loaded = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    state.load().then((_) {
      if (mounted) setState(() => loaded = true);
    });
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!loaded) return;
      state.studySeconds += 30;
      state.save();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return MaterialApp(
          title: 'أكاديمية Full Stack',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: state.dark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            colorSchemeSeed: const Color(0xFF2563EB),
            brightness: Brightness.light,
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorSchemeSeed: const Color(0xFF3B82F6),
            brightness: Brightness.dark,
            useMaterial3: true,
          ),
          home: loaded
              ? Shell(state: state)
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator())),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  final AcademyState state;
  const Shell({super.key, required this.state});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final pages = [
      DashboardPage(state: s, goCurriculum: () => setState(() => tab = 1)),
      CurriculumPage(state: s),
      PlaygroundPage(state: s),
      ProjectsPage(state: s),
      MorePage(state: s),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('أكاديمية Full Stack'),
        actions: [
          IconButton(
            tooltip: s.dark ? 'الوضع الفاتح' : 'الوضع الداكن',
            icon: Icon(s.dark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              s.dark = !s.dark;
              s.save();
            },
          ),
        ],
      ),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'لوحتي'),
          NavigationDestination(icon: Icon(Icons.school), label: 'المنهج'),
          NavigationDestination(icon: Icon(Icons.code), label: 'المحرر'),
          NavigationDestination(
              icon: Icon(Icons.folder_special), label: 'المشاريع'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'المزيد'),
        ],
      ),
    );
  }
}

Widget sectionTitle(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold)),
    );

Widget codeBlock(BuildContext context, String code, String lang) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0F172A)
          : const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Theme.of(context).dividerColor),
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: SelectableText(
        code,
        style:
            const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.5),
      ),
    ),
  );
}

class DashboardPage extends StatelessWidget {
  final AcademyState state;
  final VoidCallback goCurriculum;
  const DashboardPage(
      {super.key, required this.state, required this.goCurriculum});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final current = s.currentLesson;
    final minutes = s.studySeconds ~/ 60;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('أهلاً ${s.studentName} 👋',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const Text(
            'رحلتك من الصفر إلى مطور Full Stack مستقل — تعمل بالكامل دون إنترنت.'),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('تقدم المنهج',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('${(s.curriculumPercent * 100).round()}%'),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                    value: s.curriculumPercent,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8)),
                const SizedBox(height: 8),
                Text(current == null
                    ? 'أكملت كل الدروس! انتقل للامتحان النهائي والمشاريع الاحترافية.'
                    : 'الدرس الحالي: ${current.title} — المستوى ${current.levelId}: ${levelById(current.levelId).title}'),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: current == null
                      ? goCurriculum
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    LessonPage(state: s, lesson: current)),
                          ),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(current == null ? 'تصفح المنهج' : 'تابع التعلم'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.15,
          children: [
            _stat(context, '⭐', '${s.xp}', 'نقطة XP'),
            _stat(context, '📚', '${s.completedLessons}/36', 'درس مكتمل'),
            _stat(context, '🔥', '${s.streak}', 'يوم متتالٍ'),
            _stat(context, '⏱️', '$minutes', 'دقيقة تعلم'),
            _stat(context, '🧪', '${s.passedExams}', 'امتحان ناجح'),
            _stat(context, '🛠️', '${s.completedProjects}/29', 'مشروع منجز'),
          ],
        ),
        if (s.reviewQueue.isNotEmpty) ...[
          sectionTitle(context, 'قائمة المراجعة (${s.reviewQueue.length})'),
          const Text('تمارين حاولتها ولم تجتزها بعد — أعدها حتى تتقنها:'),
          for (final l in s.reviewQueue)
            ListTile(
              leading: const Icon(Icons.replay, color: Colors.orange),
              title: Text(l.title),
              subtitle: Text(
                  'المستوى ${l.levelId} • محاولات: ${s.lessonOrNull(l.id)?.exerciseAttempts ?? 0}'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => LessonPage(state: s, lesson: l))),
            ),
        ],
        sectionTitle(context, 'مهاراتك حسب المستوى'),
        for (final level in allLevels)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                    width: 150,
                    child: Text('${level.emoji} ${level.title}',
                        overflow: TextOverflow.ellipsis)),
                Expanded(
                    child: LinearProgressIndicator(
                        value: s.levelSkill(level),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(6))),
                const SizedBox(width: 8),
                Text('${(s.levelSkill(level) * 100).round()}%'),
              ],
            ),
          ),
        if (s.strengths.isNotEmpty) ...[
          sectionTitle(context, 'نقاط قوتك 💪'),
          Wrap(spacing: 8, children: [
            for (final l in s.strengths) Chip(label: Text(l.title))
          ]),
        ],
        if (s.weaknesses.isNotEmpty) ...[
          sectionTitle(context, 'تحتاج مراجعة 🎯'),
          Wrap(spacing: 8, children: [
            for (final l in s.weaknesses) Chip(label: Text(l.title))
          ]),
        ],
        sectionTitle(context, 'الإنجازات'),
        for (final (title, desc, done) in s.achievements)
          ListTile(
            dense: true,
            leading: Icon(done ? Icons.emoji_events : Icons.lock_outline,
                color: done ? Colors.amber : null),
            title: Text(title),
            subtitle: Text(desc),
          ),
      ],
    );
  }

  Widget _stat(
      BuildContext context, String emoji, String value, String label) {
    return Card(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class CurriculumPage extends StatelessWidget {
  final AcademyState state;
  const CurriculumPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('المنهج الكامل — 13 مستوى، 36 درساً مكثفاً',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold)),
        const Text(
            'الدروس مقفلة بالترتيب: لا يفتح الدرس التالي حتى تجتاز اختبار الحالي وتمرينه.'),
        const SizedBox(height: 12),
        for (final level in allLevels)
          Card(
            child: ExpansionTile(
              leading: Text(level.emoji, style: const TextStyle(fontSize: 24)),
              title: Text('المستوى ${level.id}: ${level.title}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                  '${level.subtitle} • ${level.lessons.where((l) => s.lessonOrNull(l.id)?.completed ?? false).length}/${level.lessons.length} دروس'),
              children: [
                for (final lesson in level.lessons)
                  _lessonTile(context, lesson),
                ListTile(
                  leading: Icon(
                    (s.exams['${level.id}']?.passed ?? false)
                        ? Icons.verified
                        : Icons.assignment,
                    color: (s.exams['${level.id}']?.passed ?? false)
                        ? Colors.green
                        : null,
                  ),
                  title: const Text('امتحان المستوى (مغلق ومؤقت، دون تلميحات)'),
                  subtitle: Text(s.isExamUnlocked(level)
                      ? ((s.exams['${level.id}']?.passed ?? false)
                          ? 'ناجح: ${s.exams['${level.id}']!.score}/${s.exams['${level.id}']!.total}'
                          : 'متاح الآن')
                      : 'يفتح بعد إكمال كل دروس المستوى'),
                  trailing: FilledButton(
                    onPressed: s.isExamUnlocked(level)
                        ? () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    ExamPage(state: s, level: level)))
                        : null,
                    child: const Text('ابدأ'),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: ListTile(
            leading: const Text('🏁', style: TextStyle(fontSize: 28)),
            title: const Text('الامتحان النهائي: بناء مشروع مستقل',
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text((s.exams['final']?.passed ?? false)
                ? 'اجتزته — أنت مطور مستقل! 🎉'
                : 'يبنى دون أي مساعدة أو تلميحات، بمعايير قبول واضحة.'),
            trailing: FilledButton(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => FinalExamPage(state: s))),
              child: const Text('ابدأ'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _lessonTile(BuildContext context, Lesson lesson) {
    final s = state;
    final p = s.lessonOrNull(lesson.id);
    final unlocked = s.isLessonUnlocked(lesson);
    final done = p?.completed ?? false;
    return ListTile(
      leading: Icon(
        done
            ? Icons.check_circle
            : (unlocked ? Icons.play_circle_outline : Icons.lock),
        color: done ? Colors.green : null,
      ),
      title: Text(lesson.title),
      subtitle: Text(done
          ? 'مكتمل ✓'
          : unlocked
              ? 'اختبار: ${(p?.quizPassed ?? false) ? 'ناجح ✓' : 'لم يجتز بعد'} • تمرين: ${(p?.exercisePassed ?? false) ? 'ناجح ✓' : 'لم يجتز بعد'}'
              : 'مقفل — أكمل الدرس السابق أولاً'),
      onTap: unlocked
          ? () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => LessonPage(state: s, lesson: lesson)))
          : () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content:
                  Text('هذا الدرس مقفل حتى تكمل الدرس السابق (اختبار + تمرين).'))),
    );
  }
}

class LessonPage extends StatefulWidget {
  final AcademyState state;
  final Lesson lesson;
  const LessonPage({super.key, required this.state, required this.lesson});
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  final List<int?> answers = [];
  bool quizSubmitted = false;
  late final TextEditingController explainCtrl;
  final List<bool> rubric = [false, false, false];

  AcademyState get s => widget.state;
  Lesson get lesson => widget.lesson;

  @override
  void initState() {
    super.initState();
    answers.addAll(List.filled(lesson.quiz.length, null));
    explainCtrl =
        TextEditingController(text: s.lessonOrNull(lesson.id)?.explainText ?? '');
  }

  @override
  void dispose() {
    explainCtrl.dispose();
    super.dispose();
  }

  void submitQuiz() {
    var score = 0;
    for (var i = 0; i < lesson.quiz.length; i++) {
      if (answers[i] == lesson.quiz[i].correct) score++;
    }
    final p = s.lesson(lesson.id);
    p.quizTotal = lesson.quiz.length;
    if (score > p.quizBest) p.quizBest = score;
    p.quizPassed = score >= 2; // at least 2 of 3
    s.save();
    setState(() => quizSubmitted = true);
  }

  @override
  Widget build(BuildContext context) {
    final p = s.lessonOrNull(lesson.id);
    return Scaffold(
      appBar: AppBar(
          title: Text('المستوى ${lesson.levelId} • ${levelById(lesson.levelId).title}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(lesson.title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          if (p?.completed ?? false)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Chip(
                  avatar: Icon(Icons.check_circle, color: Colors.green),
                  label: Text('درس مكتمل — الدرس التالي مفتوح')),
            ),
          sectionTitle(context, '🎯 هدف الدرس'),
          Text(lesson.goal),
          sectionTitle(context, '💡 شرح مبسط'),
          Text(lesson.simple),
          sectionTitle(context, '📖 شرح مفصّل'),
          Text(lesson.detailed),
          sectionTitle(context, '💻 مثال عملي (${lesson.codeLang})'),
          codeBlock(context, lesson.code, lesson.codeLang),
          sectionTitle(context, '🔍 شرح الأسطر'),
          for (final note in lesson.lineNotes)
            ListTile(
                dense: true,
                leading: const Icon(Icons.arrow_left, size: 18),
                title: Text(note)),
          sectionTitle(context, '✏️ اختبار قصير (تحتاج 2 من 3 على الأقل)'),
          if (p != null && p.quizBest >= 0)
            Text('أفضل نتيجة سابقة: ${p.quizBest}/${p.quizTotal}'
                '${p.quizPassed ? ' — ناجح ✓' : ''}'),
          for (var i = 0; i < lesson.quiz.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text('${i + 1}. ${lesson.quiz[i].q}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            for (var j = 0; j < lesson.quiz[i].options.length; j++)
              RadioListTile<int>(
                dense: true,
                value: j,
                groupValue: answers[i],
                onChanged: (v) => setState(() {
                  answers[i] = v;
                  quizSubmitted = false;
                }),
                title: Text(lesson.quiz[i].options[j]),
                secondary: quizSubmitted
                    ? Icon(
                        j == lesson.quiz[i].correct
                            ? Icons.check_circle
                            : (answers[i] == j ? Icons.cancel : null),
                        color:
                            j == lesson.quiz[i].correct ? Colors.green : Colors.red,
                      )
                    : null,
              ),
            if (quizSubmitted)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('💬 ${lesson.quiz[i].why}',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
          ],
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: answers.every((a) => a != null) ? submitQuiz : null,
            icon: const Icon(Icons.grading),
            label: const Text('صحّح الاختبار'),
          ),
          sectionTitle(context, '🛠️ تمرين مستقل (تصحيح تلقائي)'),
          Text(lesson.exercise.prompt),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ExercisePage(state: s, lesson: lesson)));
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.code),
            label: Text((p?.exercisePassed ?? false)
                ? 'التمرين ناجح ✓ — افتحه للمراجعة'
                : 'افتح المحرر وحل التمرين'),
          ),
          sectionTitle(context, '🔥 تحدٍّ دون تلميحات'),
          Text(lesson.challenge),
          const Text(
              'حلّه في المحرر الحر بنفسك تماماً — هذا تدريب الاستقلال الحقيقي.',
              style: TextStyle(fontStyle: FontStyle.italic)),
          sectionTitle(context, '🗣️ اشرح كودك بنفسك'),
          const Text(
              'بعد حل التمرين، اشرح بكلماتك: ماذا يفعل كودك؟ ولماذا اخترت هذا الحل؟ وماذا يحدث عند إدخال قيم مختلفة؟'),
          const SizedBox(height: 8),
          TextField(
            controller: explainCtrl,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
                border: OutlineInputBorder(), hintText: 'اكتب شرحك هنا...'),
          ),
          CheckboxListTile(
            dense: true,
            value: rubric[0],
            onChanged: (v) => setState(() => rubric[0] = v ?? false),
            title: const Text('شرحت ماذا يفعل كل جزء رئيسي في الكود'),
          ),
          CheckboxListTile(
            dense: true,
            value: rubric[1],
            onChanged: (v) => setState(() => rubric[1] = v ?? false),
            title: const Text('شرحت لماذا اخترت هذا الحل دون غيره'),
          ),
          CheckboxListTile(
            dense: true,
            value: rubric[2],
            onChanged: (v) => setState(() => rubric[2] = v ?? false),
            title: const Text('توقعت ما يحدث مع مدخلات مختلفة أو حالات حدّية'),
          ),
          FilledButton.icon(
            onPressed: explainCtrl.text.trim().length >= 20 &&
                    rubric.every((r) => r)
                ? () {
                    final prog = s.lesson(lesson.id);
                    prog.explainText = explainCtrl.text.trim();
                    prog.explainDone = true;
                    s.save();
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('أحسنت! شرح الكود بنفسك مهارة المطور المستقل (+10 XP)')));
                  }
                : null,
            icon: const Icon(Icons.record_voice_over),
            label: Text((p?.explainDone ?? false) ? 'الشرح محفوظ ✓' : 'احفظ الشرح'),
          ),
          sectionTitle(context, '📌 ملخص الدرس'),
          Text(lesson.summary),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class ExercisePage extends StatefulWidget {
  final AcademyState state;
  final Lesson lesson;
  const ExercisePage({super.key, required this.state, required this.lesson});
  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  late final TextEditingController codeCtrl;
  int runToken = 0;
  String document = '';
  List<bool>? results; // aligned with exercise.checks
  List<String> logs = [];
  List<String> errors = [];
  bool grading = false;
  int hintsShown = 0;

  AcademyState get s => widget.state;
  Lesson get lesson => widget.lesson;
  Exercise get ex => lesson.exercise;

  @override
  void initState() {
    super.initState();
    final saved = s.lessonOrNull(lesson.id)?.code ?? '';
    codeCtrl = TextEditingController(text: saved.isEmpty ? ex.starter : saved);
    hintsShown = s.independentMode ? 0 : ex.hints.length;
    document = buildRunDocument(codeCtrl.text, const []);
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    super.dispose();
  }

  void saveCode() {
    s.lesson(lesson.id).code = codeCtrl.text;
    s.save();
  }

  void runPreview() {
    saveCode();
    setState(() {
      grading = false;
      results = null;
      logs = [];
      errors = [];
      document = buildRunDocument(codeCtrl.text, const []);
      runToken++;
    });
  }

  void runTests() {
    saveCode();
    final jsChecks = ex.checks.where((c) => c.type == 'js').toList();
    setState(() {
      grading = true;
      results = null;
      logs = [];
      errors = [];
      document = buildRunDocument(codeCtrl.text, jsChecks);
      runToken++;
    });
  }

  void onResult(RunResult r) {
    if (!mounted) return;
    setState(() {
      logs = r.logs;
      errors = r.errors;
    });
    if (!grading) return;
    grading = false;
    var jsIdx = 0;
    final combined = <bool>[];
    for (final check in ex.checks) {
      if (check.type == 'js') {
        combined.add(jsIdx < r.jsResults.length && r.jsResults[jsIdx]);
        jsIdx++;
      } else {
        combined.add(evalTextCheck(check, codeCtrl.text));
      }
    }
    final passed = allPassed(combined);
    final p = s.lesson(lesson.id);
    p.exerciseAttempts++;
    p.hintsUsed = hintsShown;
    if (passed) p.exercisePassed = true;
    s.save();
    setState(() => results = combined);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(passed
            ? '🎉 نجحت في كل الاختبارات! التمرين مكتمل (+30 XP)'
            : 'بعض الاختبارات لم تنجح بعد — راجع النتائج وحاول مجدداً. أُضيف لقائمة المراجعة.')));
  }

  @override
  Widget build(BuildContext context) {
    final p = s.lessonOrNull(lesson.id);
    return Scaffold(
      appBar: AppBar(title: Text('تمرين: ${lesson.title}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(ex.prompt, style: const TextStyle(fontWeight: FontWeight.bold)),
          if (s.independentMode)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                  'وضع المطور المستقل مفعّل: الحل الكامل محجوب دائماً، والتلميحات تظهر تدريجياً بطلبك فقط.',
                  style: TextStyle(fontStyle: FontStyle.italic)),
            ),
          if (p?.exercisePassed ?? false)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Chip(
                  avatar: Icon(Icons.check_circle, color: Colors.green),
                  label: Text('هذا التمرين ناجح ✓')),
            ),
          const SizedBox(height: 12),
          CodeField(controller: codeCtrl, label: 'كودك', minLines: 10),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: runPreview,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('تشغيل ومعاينة'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: runTests,
                  icon: const Icon(Icons.fact_check),
                  label: const Text('تشغيل الاختبارات'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('المعاينة الحية (معزولة داخل التطبيق):',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          CodeRunner(document: document, runToken: runToken, onResult: onResult),
          if (results != null) ...[
            sectionTitle(context, 'نتائج الاختبارات'),
            for (var i = 0; i < ex.checks.length; i++)
              ListTile(
                dense: true,
                leading: Icon(results![i] ? Icons.check_circle : Icons.cancel,
                    color: results![i] ? Colors.green : Colors.red),
                title: Text(ex.checks[i].label),
                subtitle: Text(results![i]
                    ? 'المتوقع: ناجح • الفعلي: ناجح'
                    : 'المتوقع: ناجح • الفعلي: فاشل'),
              ),
          ],
          if (logs.isNotEmpty) ...[
            sectionTitle(context, 'مخرجات Console'),
            codeBlock(context, logs.join('\n'), 'text'),
          ],
          if (errors.isNotEmpty) ...[
            sectionTitle(context, 'الأخطاء'),
            codeBlock(context, errors.join('\n'), 'text'),
          ],
          sectionTitle(context, '💡 التلميحات التدريجية'),
          for (var i = 0; i < hintsShown && i < ex.hints.length; i++)
            ListTile(
              dense: true,
              leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
              title: Text(ex.hints[i]),
            ),
          if (hintsShown < ex.hints.length)
            OutlinedButton.icon(
              onPressed: () => setState(() => hintsShown++),
              icon: const Icon(Icons.lightbulb_outline),
              label: Text('أظهر التلميح ${hintsShown + 1} من ${ex.hints.length} (فكّر أولاً!)'),
            )
          else
            const Text('ظهرت كل التلميحات. الحل الكامل لا يظهر أبداً — كتابته بنفسك هي الهدف.'),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class ExamPage extends StatefulWidget {
  final AcademyState state;
  final Level level;
  const ExamPage({super.key, required this.state, required this.level});
  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  late final List<QuizQ> questions;
  late final List<int?> answers;
  late int secondsLeft;
  Timer? timer;
  bool submitted = false;
  int score = 0;

  @override
  void initState() {
    super.initState();
    questions = [for (final l in widget.level.lessons) ...l.quiz]
      ..shuffle(Random());
    answers = List.filled(questions.length, null);
    secondsLeft = questions.length * 60; // 1 minute per question
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (submitted) return;
      setState(() => secondsLeft--);
      if (secondsLeft <= 0) submit();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void submit() {
    if (submitted) return;
    timer?.cancel();
    score = 0;
    for (var i = 0; i < questions.length; i++) {
      if (answers[i] == questions[i].correct) score++;
    }
    final passed = questions.isNotEmpty && score / questions.length >= 0.7;
    final s = widget.state;
    final prev = s.exams['${widget.level.id}'];
    final r = ExamResult()
      ..score = max(score, prev?.score ?? 0)
      ..total = questions.length
      ..passed = passed || (prev?.passed ?? false)
      ..attempts = (prev?.attempts ?? 0) + 1
      ..date = DateTime.now().toIso8601String().substring(0, 10);
    s.exams['${widget.level.id}'] = r;
    s.save();
    setState(() => submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    final mm = (secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (secondsLeft % 60).toString().padLeft(2, '0');
    final passed = questions.isNotEmpty && score / questions.length >= 0.7;
    return Scaffold(
      appBar: AppBar(
        title: Text('امتحان المستوى ${widget.level.id}'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Chip(
                avatar: const Icon(Icons.timer, size: 16),
                label: Text(submitted ? 'انتهى' : '$mm:$ss')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
              'امتحان مغلق: دون تلميحات ودون حلول. النجاح من 70%. ينتهي تلقائياً عند نفاد الوقت.',
              style: TextStyle(fontWeight: FontWeight.bold)),
          if (submitted)
            Card(
              color: passed ? Colors.green.shade100 : Colors.red.shade100,
              child: ListTile(
                leading: Icon(passed ? Icons.verified : Icons.cancel,
                    color: passed ? Colors.green : Colors.red),
                title: Text(passed
                    ? 'ناجح! $score/${questions.length} — شهادتك في قسم المزيد 🎓'
                    : 'لم تنجح بعد: $score/${questions.length}. راجع الدروس ثم أعد المحاولة.'),
              ),
            ),
          for (var i = 0; i < questions.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Text('${i + 1}. ${questions[i].q}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            for (var j = 0; j < questions[i].options.length; j++)
              RadioListTile<int>(
                dense: true,
                value: j,
                groupValue: answers[i],
                onChanged: submitted
                    ? null
                    : (v) => setState(() => answers[i] = v),
                title: Text(questions[i].options[j]),
                secondary: submitted
                    ? Icon(
                        j == questions[i].correct
                            ? Icons.check_circle
                            : (answers[i] == j ? Icons.cancel : null),
                        color: j == questions[i].correct
                            ? Colors.green
                            : Colors.red)
                    : null,
              ),
            if (submitted)
              Text('💬 ${questions[i].why}',
                  style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 16),
          if (!submitted)
            FilledButton.icon(
              onPressed: submit,
              icon: const Icon(Icons.send),
              label: const Text('تسليم الامتحان'),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class FinalExamPage extends StatefulWidget {
  final AcademyState state;
  const FinalExamPage({super.key, required this.state});
  @override
  State<FinalExamPage> createState() => _FinalExamPageState();
}

class _FinalExamPageState extends State<FinalExamPage> {
  final codeCtrl = TextEditingController();
  final List<bool> checks = List.filled(6, false);
  static const criteria = [
    'واجهة تعمل وتعرض البيانات بشكل صحيح',
    'إضافة وحذف وتعديل عناصر تعمل فعلياً',
    'بحث أو تصفية يعمل',
    'البيانات تحفظ وتسترجع (localStorage أو ما يعادلها)',
    'معالجة أخطاء ومدخلات فارغة دون انهيار',
    'كود منظم بأسماء واضحة ودوال صغيرة',
  ];

  @override
  void dispose() {
    codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final done = s.exams['final']?.passed ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('الامتحان النهائي المستقل')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🏁 ابنِ مشروعاً كاملاً بنفسك، دون أي مساعدة أو تلميحات.',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          const Text(
              'المهمة: ابنِ تطبيق «مدير مهام متقدم» بواجهة HTML/CSS/JavaScript (أو صف بنية نسخة Full Stack منه في الكود): إضافة مهام بأولوية وتاريخ، إكمال وحذف وتعديل، بحث وتصفية حسب الحالة، حفظ في localStorage، وإحصاءات (الكل/المنجز/المتبقي). خصص لنفسك جلسة مركزة واحدة (نحو 90 دقيقة) دون الرجوع لأي حل جاهز.'),
          const Text(
              'التقييم هنا ذاتي بمعايير قبول صريحة — صدقك مع نفسك هو جوهر الاستقلال. جرّب كودك في المحرر الحر قبل التسليم.',
              style: TextStyle(fontStyle: FontStyle.italic)),
          if (done)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Chip(
                  avatar: Icon(Icons.verified, color: Colors.green),
                  label: Text('اجتزت الامتحان النهائي — مطور مستقل 🎉')),
            ),
          sectionTitle(context, 'كود مشروعك'),
          CodeField(controller: codeCtrl, label: 'الكود الكامل', minLines: 12),
          sectionTitle(context, 'معايير القبول (كلها إلزامية)'),
          for (var i = 0; i < criteria.length; i++)
            CheckboxListTile(
              dense: true,
              value: checks[i],
              onChanged: (v) => setState(() => checks[i] = v ?? false),
              title: Text(criteria[i]),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: checks.every((c) => c) &&
                    codeCtrl.text.trim().length >= 200
                ? () {
                    final prev = s.exams['final'];
                    s.exams['final'] = ExamResult()
                      ..score = 1
                      ..total = 1
                      ..passed = true
                      ..attempts = (prev?.attempts ?? 0) + 1
                      ..date =
                          DateTime.now().toIso8601String().substring(0, 10);
                    s.save();
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text(
                            '🎓 مبروك! أكملت الامتحان النهائي المستقل (+100 XP)')));
                  }
                : null,
            icon: const Icon(Icons.emoji_events),
            label: const Text('تسليم المشروع النهائي'),
          ),
          const Text(
              'يتطلب التسليم: كل معايير القبول + كود لا يقل عن 200 حرف.',
              style: TextStyle(fontSize: 12)),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class PlaygroundPage extends StatefulWidget {
  final AcademyState state;
  const PlaygroundPage({super.key, required this.state});
  @override
  State<PlaygroundPage> createState() => _PlaygroundPageState();
}

class _PlaygroundPageState extends State<PlaygroundPage> {
  late final TextEditingController htmlCtrl;
  late final TextEditingController cssCtrl;
  late final TextEditingController jsCtrl;
  int runToken = 0;
  String document = '';
  List<String> logs = [];
  List<String> errors = [];

  @override
  void initState() {
    super.initState();
    final s = widget.state;
    htmlCtrl = TextEditingController(text: s.playgroundHtml);
    cssCtrl = TextEditingController(text: s.playgroundCss);
    jsCtrl = TextEditingController(text: s.playgroundJs);
    document = buildPlaygroundDocument(htmlCtrl.text, cssCtrl.text, jsCtrl.text);
  }

  @override
  void dispose() {
    htmlCtrl.dispose();
    cssCtrl.dispose();
    jsCtrl.dispose();
    super.dispose();
  }

  void run() {
    final s = widget.state;
    s.playgroundHtml = htmlCtrl.text;
    s.playgroundCss = cssCtrl.text;
    s.playgroundJs = jsCtrl.text;
    s.save();
    setState(() {
      logs = [];
      errors = [];
      document =
          buildPlaygroundDocument(htmlCtrl.text, cssCtrl.text, jsCtrl.text);
      runToken++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('المحرر الحر — جرّب أي كود HTML/CSS/JavaScript دون إنترنت',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const TabBar(tabs: [
            Tab(text: 'HTML'),
            Tab(text: 'CSS'),
            Tab(text: 'JavaScript'),
          ]),
          SizedBox(
            height: 230,
            child: TabBarView(children: [
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: CodeField(controller: htmlCtrl, label: 'HTML', minLines: 9)),
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: CodeField(controller: cssCtrl, label: 'CSS', minLines: 9)),
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child:
                      CodeField(controller: jsCtrl, label: 'JavaScript', minLines: 9)),
            ]),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: run,
            icon: const Icon(Icons.play_arrow),
            label: const Text('تشغيل (يحفظ كودك تلقائياً)'),
          ),
          const SizedBox(height: 12),
          const Text('النتيجة المباشرة:',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          CodeRunner(
            document: document,
            runToken: runToken,
            onResult: (r) {
              if (mounted) {
                setState(() {
                  logs = r.logs;
                  errors = r.errors;
                });
              }
            },
          ),
          if (logs.isNotEmpty) ...[
            sectionTitle(context, 'مخرجات Console'),
            codeBlock(context, logs.join('\n'), 'text'),
          ],
          if (errors.isNotEmpty) ...[
            sectionTitle(context, 'الأخطاء'),
            codeBlock(context, errors.join('\n'), 'text'),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class ProjectsPage extends StatefulWidget {
  final AcademyState state;
  const ProjectsPage({super.key, required this.state});
  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  String filter = 'الكل';
  static const tiers = ['الكل', 'مبتدئ', 'متوسط', 'متقدم', 'احترافي', 'مشروع وحدة'];

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final list = allProjects
        .where((p) => filter == 'الكل' || p.tier == filter)
        .toList();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              for (final t in tiers)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(t),
                    selected: filter == t,
                    onSelected: (_) => setState(() => filter = t),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final p = list[i];
              final prog = s.projectOrNull(p.id);
              final done = prog?.completed ?? false;
              return Card(
                child: ListTile(
                  leading: Icon(done ? Icons.check_circle : Icons.folder_open,
                      color: done ? Colors.green : null),
                  title: Text(p.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${p.tier}${p.levelId > 0 ? ' • المستوى ${p.levelId}' : ''} • مراحل: ${prog?.stagesDone.length ?? 0}/${p.stages.length} • قبول: ${prog?.acceptanceDone.length ?? 0}/${p.acceptance.length}'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                ProjectPage(state: s, project: p)));
                    if (mounted) setState(() {});
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ProjectPage extends StatefulWidget {
  final AcademyState state;
  final Project project;
  const ProjectPage({super.key, required this.state, required this.project});
  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  late final TextEditingController codeCtrl;

  AcademyState get s => widget.state;
  Project get p => widget.project;
  ProjectProgress get prog => s.project(p.id);

  @override
  void initState() {
    super.initState();
    final saved = s.projectOrNull(p.id)?.code ?? '';
    codeCtrl = TextEditingController(text: saved.isEmpty ? p.starter : saved);
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    super.dispose();
  }

  void toggle(List<int> list, int i, bool? v) {
    setState(() {
      if (v == true) {
        if (!list.contains(i)) list.add(i);
      } else {
        list.remove(i);
      }
    });
    prog.code = codeCtrl.text;
    s.save();
  }

  @override
  Widget build(BuildContext context) {
    final allAcceptance = prog.acceptanceDone.length >= p.acceptance.length;
    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Chip(label: Text(p.levelId > 0 ? '${p.tier} — المستوى ${p.levelId}' : p.tier)),
          const SizedBox(height: 8),
          Text(p.desc),
          if (prog.completed)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Chip(
                  avatar: Icon(Icons.check_circle, color: Colors.green),
                  label: Text('مشروع مكتمل ✓')),
            ),
          sectionTitle(context, '📋 المتطلبات'),
          for (final r in p.requirements)
            ListTile(
                dense: true,
                leading: const Icon(Icons.arrow_left, size: 18),
                title: Text(r)),
          sectionTitle(context, '🧭 مراحل التنفيذ'),
          for (var i = 0; i < p.stages.length; i++)
            CheckboxListTile(
              dense: true,
              value: prog.stagesDone.contains(i),
              onChanged: (v) => toggle(prog.stagesDone, i, v),
              title: Text('${i + 1}. ${p.stages[i]}'),
            ),
          sectionTitle(context, '💻 كود المشروع / ملاحظات التنفيذ'),
          const Text(
              'اكتب كودك هنا (يحفظ محلياً)، وجرّب أجزاء HTML/CSS/JS في المحرر الحر. الحلول غير معروضة — ابنِ بنفسك.'),
          const SizedBox(height: 8),
          CodeField(
            controller: codeCtrl,
            label: 'كود المشروع',
            minLines: 10,
            onChanged: (v) {
              prog.code = v;
              s.save();
            },
          ),
          sectionTitle(context, '✅ معايير القبول (كلها لازمة للإتمام)'),
          for (var i = 0; i < p.acceptance.length; i++)
            CheckboxListTile(
              dense: true,
              value: prog.acceptanceDone.contains(i),
              onChanged: (v) => toggle(prog.acceptanceDone, i, v),
              title: Text(p.acceptance[i]),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: allAcceptance && !prog.completed
                ? () {
                    prog.completed = true;
                    prog.code = codeCtrl.text;
                    s.save();
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('🎉 مشروع مكتمل! (+80 XP)')));
                  }
                : null,
            icon: const Icon(Icons.emoji_events),
            label: Text(prog.completed
                ? 'مكتمل ✓'
                : 'إتمام المشروع (بعد كل معايير القبول)'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class MorePage extends StatelessWidget {
  final AcademyState state;
  const MorePage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final certs = s.exams.entries.where((e) => e.value.passed).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        sectionTitle(context, '⚙️ الإعدادات'),
        ListTile(
          leading: const Icon(Icons.person),
          title: const Text('اسم الطالب (يظهر في الشهادات)'),
          subtitle: Text(s.studentName),
          trailing: const Icon(Icons.edit),
          onTap: () async {
            final ctrl = TextEditingController(text: s.studentName);
            final name = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('اسم الطالب'),
                content: TextField(controller: ctrl, autofocus: true),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('إلغاء')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                      child: const Text('حفظ')),
                ],
              ),
            );
            if (name != null && name.isNotEmpty) {
              s.studentName = name;
              s.save();
            }
          },
        ),
        SwitchListTile(
          secondary: const Icon(Icons.dark_mode),
          title: const Text('الوضع الداكن'),
          value: s.dark,
          onChanged: (v) {
            s.dark = v;
            s.save();
          },
        ),
        SwitchListTile(
          secondary: const Icon(Icons.psychology),
          title: const Text('وضع المطور المستقل'),
          subtitle: const Text(
              'الحلول محجوبة والتلميحات تدريجية بطلبك. إيقافه يظهر كل التلميحات مباشرة (الحل الكامل لا يظهر أبداً).'),
          value: s.independentMode,
          onChanged: (v) {
            s.independentMode = v;
            s.save();
          },
        ),
        sectionTitle(context, '🎓 شهاداتي الداخلية (${certs.length})'),
        if (certs.isEmpty)
          const Text('اجتز امتحان أي مستوى لتظهر شهادتك هنا.'),
        for (final e in certs)
          ListTile(
            leading: const Icon(Icons.workspace_premium, color: Colors.amber),
            title: Text(e.key == 'final'
                ? 'شهادة المطور المستقل (الامتحان النهائي)'
                : 'شهادة المستوى ${e.key}: ${levelById(int.parse(e.key)).title}'),
            subtitle: Text('النتيجة: ${e.value.score}/${e.value.total} • ${e.value.date}'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => CertificatePage(
                          state: s,
                          title: e.key == 'final'
                              ? 'المطور المستقل — الامتحان النهائي'
                              : 'المستوى ${e.key}: ${levelById(int.parse(e.key)).title}',
                          result: e.value,
                        ))),
          ),
        const Text(
            'الشهادة تعرض داخل التطبيق؛ التقط لقطة شاشة لحفظها أو مشاركتها.',
            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
        sectionTitle(context, 'ℹ️ عن هذه النسخة'),
        const Text(
            'نسخة أندرويد تعمل بالكامل دون إنترنت: 13 مستوى و36 درساً مكثفاً (نحو 26 ساعة موجهة)، محرر ومعاينة وتصحيح تلقائي داخل التطبيق، 16 مشروعاً + 13 مشروع وحدة، امتحانات مغلقة مؤقتة وامتحان نهائي مستقل. تقدمك محفوظ على هاتفك فقط ومنفصل عن نسخة المنصة في Muse. تمارين مواضيع الخادم وقواعد البيانات والأدوات تقيّم بفحص عناصر الكود المطلوبة أو بمحاكاة JavaScript، لأن تنفيذها الحقيقي يحتاج بيئاتها الخاصة.'),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
          icon: const Icon(Icons.delete_forever),
          label: const Text('تصفير كل التقدم'),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('تصفير التقدم؟'),
                content: const Text(
                    'سيحذف كل تقدمك وأكوادك ونتائجك وشهاداتك من هذا الهاتف نهائياً. لا يمكن التراجع.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('إلغاء')),
                  FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('نعم، صفّر كل شيء')),
                ],
              ),
            );
            if (ok == true) {
              await s.resetAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('تم تصفير التقدم. بداية جديدة موفقة!')));
              }
            }
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class CertificatePage extends StatelessWidget {
  final AcademyState state;
  final String title;
  final ExamResult result;
  const CertificatePage(
      {super.key,
      required this.state,
      required this.title,
      required this.result});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('شهادة إتمام')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.amber.shade700, width: 3),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🎓', style: TextStyle(fontSize: 56)),
                const Text('شهادة إتمام',
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Text('تشهد أكاديمية Full Stack بأن الطالب'),
                const SizedBox(height: 8),
                Text(state.studentName,
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue)),
                const SizedBox(height: 8),
                const Text('قد اجتاز بنجاح امتحان'),
                const SizedBox(height: 8),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Text('النتيجة: ${result.score}/${result.total}'),
                Text('التاريخ: ${result.date}'),
                const SizedBox(height: 16),
                const Text('شهادة داخلية من الأكاديمية — التقط لقطة شاشة لحفظها.',
                    style:
                        TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
