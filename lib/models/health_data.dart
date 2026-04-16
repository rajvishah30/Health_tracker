class HealthData {
  const HealthData({
    required this.waterLiters,
    required this.waterGoalLiters,
    required this.waterLogs,
    required this.steps,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    required this.breakfastNote,
    required this.lunchNote,
    required this.dinnerNote,
    required this.breakfastAt,
    required this.lunchAt,
    required this.dinnerAt,
  });

  final double waterLiters;
  final double waterGoalLiters;
  final List<WaterLogEntry> waterLogs;
  final int steps;
  final bool breakfast;
  final bool lunch;
  final bool dinner;
  final String breakfastNote;
  final String lunchNote;
  final String dinnerNote;
  final DateTime? breakfastAt;
  final DateTime? lunchAt;
  final DateTime? dinnerAt;

  factory HealthData.empty() {
    return const HealthData(
      waterLiters: 0,
      waterGoalLiters: 2.5,
      waterLogs: [],
      steps: 0,
      breakfast: false,
      lunch: false,
      dinner: false,
      breakfastNote: '',
      lunchNote: '',
      dinnerNote: '',
      breakfastAt: null,
      lunchAt: null,
      dinnerAt: null,
    );
  }

  factory HealthData.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return HealthData.empty();
    }

    final litersValue = map['waterLiters'];
    final goalValue = map['waterGoalLiters'];
    final legacyGlasses = map['water'];
    final logs = (map['waterLogs'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(WaterLogEntry.fromMap)
        .toList();
    final liters = (litersValue as num?)?.toDouble() ??
        ((legacyGlasses as num?)?.toDouble() ?? 0) * 0.25;

    return HealthData(
      waterLiters: liters,
      waterGoalLiters: (goalValue as num?)?.toDouble() ?? 2.5,
      waterLogs: logs,
      steps: (map['steps'] ?? 0) as int,
      breakfast: (map['breakfast'] ?? false) as bool,
      lunch: (map['lunch'] ?? false) as bool,
      dinner: (map['dinner'] ?? false) as bool,
      breakfastNote: (map['breakfastNote'] ?? '') as String,
      lunchNote: (map['lunchNote'] ?? '') as String,
      dinnerNote: (map['dinnerNote'] ?? '') as String,
      breakfastAt: _parseDate(map['breakfastAt']),
      lunchAt: _parseDate(map['lunchAt']),
      dinnerAt: _parseDate(map['dinnerAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final legacyGlasses = (waterLiters / 0.25).round();

    return {
      'waterLiters': waterLiters,
      'waterGoalLiters': waterGoalLiters,
      'waterLogs': waterLogs.map((e) => e.toMap()).toList(),
      'water': legacyGlasses,
      'steps': steps,
      'breakfast': breakfast,
      'lunch': lunch,
      'dinner': dinner,
      'breakfastNote': breakfastNote,
      'lunchNote': lunchNote,
      'dinnerNote': dinnerNote,
      'breakfastAt': breakfastAt?.toIso8601String(),
      'lunchAt': lunchAt?.toIso8601String(),
      'dinnerAt': dinnerAt?.toIso8601String(),
    };
  }

  int get completedMealsCount {
    var count = 0;
    if (breakfast) count++;
    if (lunch) count++;
    if (dinner) count++;
    return count;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

class WaterLogEntry {
  const WaterLogEntry({required this.ml, required this.time});

  final int ml;
  final DateTime time;

  factory WaterLogEntry.fromMap(Map<String, dynamic> map) {
    final ml = (map['ml'] as num?)?.toInt() ?? 0;
    final time =
        DateTime.tryParse((map['time'] ?? '') as String) ?? DateTime.now();
    return WaterLogEntry(ml: ml, time: time);
  }

  Map<String, dynamic> toMap() {
    return {
      'ml': ml,
      'time': time.toIso8601String(),
    };
  }
}
