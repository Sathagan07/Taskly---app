import '../models/task_model.dart';

class ParsedVoiceTask {
  final String title;
  final DateTime dueDateTime;
  final TaskPriority priority;
  final String category;

  ParsedVoiceTask({
    required this.title,
    required this.dueDateTime,
    required this.priority,
    required this.category,
  });
}

class VoiceParserService {
  static ParsedVoiceTask parseCommand(String rawSpeech) {
    final now = DateTime.now();
    DateTime targetDate = DateTime(now.year, now.month, now.day, 10, 0);
    String working = rawSpeech.trim();

    if (RegExp(r'\btomorrow\b', caseSensitive: false).hasMatch(working)) {
      targetDate = targetDate.add(const Duration(days: 1));
      working = working.replaceAll(
          RegExp(r'\btomorrow\b', caseSensitive: false), '');
    } else if (RegExp(r'\bnext week\b', caseSensitive: false)
        .hasMatch(working)) {
      targetDate = targetDate.add(const Duration(days: 7));
      working = working.replaceAll(
          RegExp(r'\bnext week\b', caseSensitive: false), '');
    } else if (RegExp(r'\btoday\b', caseSensitive: false).hasMatch(working)) {
      working =
          working.replaceAll(RegExp(r'\btoday\b', caseSensitive: false), '');
    }

    final timeRegex = RegExp(
      r'\b(?:at\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
      caseSensitive: false,
    );
    final timeMatch = timeRegex.firstMatch(working);
    if (timeMatch != null) {
      int hour = int.parse(timeMatch.group(1)!);
      final int minute = int.parse(timeMatch.group(2) ?? '0');
      final String meridiem = timeMatch.group(3)!.toLowerCase();
      if (meridiem == 'pm' && hour != 12) hour += 12;
      if (meridiem == 'am' && hour == 12) hour = 0;

      targetDate = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        hour,
        minute,
      );
      working = working.replaceFirst(timeRegex, '');
    }

    TaskPriority priority = TaskPriority.medium;
    if (RegExp(r'\b(urgent|high priority|important)\b', caseSensitive: false)
        .hasMatch(working)) {
      priority = TaskPriority.high;
      working = working.replaceAll(
          RegExp(r'\b(urgent|high priority|important)\b',
              caseSensitive: false),
          '');
    } else if (RegExp(r'\blow priority\b', caseSensitive: false)
        .hasMatch(working)) {
      priority = TaskPriority.low;
      working = working.replaceAll(
          RegExp(r'\blow priority\b', caseSensitive: false), '');
    }

    String category = 'Personal';
    final lower = rawSpeech.toLowerCase();
    if (lower.contains('work') ||
        lower.contains('meeting') ||
        lower.contains('client') ||
        lower.contains('project')) {
      category = 'Work';
    } else if (lower.contains('study') ||
        lower.contains('exam') ||
        lower.contains('assignment') ||
        lower.contains('homework')) {
      category = 'Study';
    } else if (lower.contains('buy') ||
        lower.contains('shop') ||
        lower.contains('groceries')) {
      category = 'Shopping';
    } else if (lower.contains('gym') ||
        lower.contains('doctor') ||
        lower.contains('workout') ||
        lower.contains('health')) {
      category = 'Health';
    }

    working = working
        .replaceFirst(
          RegExp(
            r'^(remind me to|add a task to|create task to|schedule|please)\s+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (working.isEmpty) {
      working = rawSpeech.trim();
    } else {
      working = working[0].toUpperCase() + working.substring(1);
    }

    return ParsedVoiceTask(
      title: working,
      dueDateTime: targetDate,
      priority: priority,
      category: category,
    );
  }
}
