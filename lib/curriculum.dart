import 'data_a.dart';
import 'data_b.dart';
import 'data_c.dart';
import 'models.dart';
import 'projects_data.dart';

export 'projects_data.dart' show allProjects;

final List<Level> allLevels = [...levelsA, ...levelsB, ...levelsC];

final List<Lesson> allLessons = [
  for (final level in allLevels) ...level.lessons,
];

Lesson lessonById(String id) => allLessons.firstWhere((l) => l.id == id);
Level levelById(int id) => allLevels.firstWhere((l) => l.id == id);
Project projectById(String id) => allProjects.firstWhere((p) => p.id == id);
