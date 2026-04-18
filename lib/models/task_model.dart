import 'package:isar_community/isar.dart';

part 'task_model.g.dart';

@collection
class Task {
  Id id = Isar.autoIncrement;

  late String title;
  
  @Index()
  late DateTime date;
  
  bool isCompleted = false;

  bool isSkipped = false;

  bool hasAlarm = false;
  
  bool isInterval = false;
  int? intervalMinutes;

  int? hour;
  int? minute;

  late int order;
}
