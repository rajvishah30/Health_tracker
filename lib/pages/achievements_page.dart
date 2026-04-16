import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import '../theme/app_colors.dart';

class AchievementsPage extends StatefulWidget {
  const AchievementsPage({
    super.key,
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  State<AchievementsPage> createState() => _AchievementsPageState();
}

class _AchievementsPageState extends State<AchievementsPage> {
  late Future<_AchievementStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStats();
  }

  Future<_AchievementStats> _loadStats() async {
    final entries =
        await widget.firestoreService.fetchRecentHealthData(days: 45);
    return _AchievementStats.fromEntries(entries);
  }

  Future<void> _refresh() async {
    final next = _loadStats();
    setState(() {
      _statsFuture = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<_AchievementStats>(
        future: _statsFuture,
        builder: (context, snapshot) {
          final stats = snapshot.data;

          if (snapshot.connectionState == ConnectionState.waiting &&
              stats == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Could not load achievements.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Achievements',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your streaks and badges update from Firestore data.',
                  style: TextStyle(color: AppColors.text),
                ),
                const SizedBox(height: 20),
                _StreakTile(
                  title: 'Water streak',
                  value: stats?.waterStreak ?? 0,
                  color: AppColors.water,
                ),
                const SizedBox(height: 10),
                _StreakTile(
                  title: 'Steps streak',
                  value: stats?.stepsStreak ?? 0,
                  color: AppColors.steps,
                ),
                const SizedBox(height: 10),
                _StreakTile(
                  title: 'Perfect day streak',
                  value: stats?.perfectStreak ?? 0,
                  color: AppColors.primaryAccent,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Badges',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 10),
                ...(stats?.badges ?? const <_BadgeItem>[]).map(
                  (badge) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _BadgeTile(badge: badge),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StreakTile extends StatelessWidget {
  const _StreakTile({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Text(
            '$value',
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text('$value day(s) in a row'),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});

  final _BadgeItem badge;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: badge.unlocked ? AppColors.steps : AppColors.text,
          child: Icon(
            badge.unlocked ? Icons.emoji_events_rounded : Icons.lock_outline,
            color: Colors.white,
          ),
        ),
        title: Text(
          badge.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(badge.description),
        trailing: Text(
          badge.unlocked ? 'Unlocked' : 'Locked',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: badge.unlocked ? AppColors.steps : AppColors.text,
          ),
        ),
      ),
    );
  }
}

class _AchievementStats {
  const _AchievementStats({
    required this.waterStreak,
    required this.stepsStreak,
    required this.perfectStreak,
    required this.badges,
  });

  final int waterStreak;
  final int stepsStreak;
  final int perfectStreak;
  final List<_BadgeItem> badges;

  factory _AchievementStats.fromEntries(List<DailyHealthEntry> entries) {
    final byDate = <String, DailyHealthEntry>{
      for (final entry in entries) _dateKey(entry.date): entry,
    };

    final waterStreak =
        _countStreak(byDate, (entry) => entry.data.waterLiters >= 2.5);
    final stepsStreak =
        _countStreak(byDate, (entry) => entry.data.steps >= 10000);
    final perfectStreak = _countStreak(byDate, (entry) {
      return entry.data.waterLiters >= 2.5 &&
          entry.data.steps >= 10000 &&
          entry.data.completedMealsCount == 3;
    });

    final mealsStreak =
        _countStreak(byDate, (entry) => entry.data.completedMealsCount == 3);
    final maxSteps = entries.fold<int>(
        0, (max, e) => e.data.steps > max ? e.data.steps : max);
    final activeDays = entries.where((entry) {
      return entry.data.waterLiters > 0 ||
          entry.data.steps > 0 ||
          entry.data.completedMealsCount > 0;
    }).length;

    final badges = <_BadgeItem>[
      _BadgeItem(
        title: 'Hydration Hero',
        description: 'Reach water goal for 7 days in a row.',
        unlocked: waterStreak >= 7,
      ),
      _BadgeItem(
        title: 'Walker Pro',
        description: 'Reach step goal for 5 days in a row.',
        unlocked: stepsStreak >= 5,
      ),
      _BadgeItem(
        title: 'Meal Master',
        description: 'Complete all meals for 5 days in a row.',
        unlocked: mealsStreak >= 5,
      ),
      _BadgeItem(
        title: 'Perfect Week',
        description: 'Hit all goals for 7 days in a row.',
        unlocked: perfectStreak >= 7,
      ),
      _BadgeItem(
        title: '10K Legend',
        description: 'Record 15,000+ steps in one day.',
        unlocked: maxSteps >= 15000,
      ),
      _BadgeItem(
        title: 'Consistency Star',
        description: 'Track activity for 14 days.',
        unlocked: activeDays >= 14,
      ),
    ];

    return _AchievementStats(
      waterStreak: waterStreak,
      stepsStreak: stepsStreak,
      perfectStreak: perfectStreak,
      badges: badges,
    );
  }

  static int _countStreak(
    Map<String, DailyHealthEntry> byDate,
    bool Function(DailyHealthEntry entry) qualifies,
  ) {
    var streak = 0;
    final today = DateTime.now();

    for (var i = 0; i < 365; i++) {
      final date = today.subtract(Duration(days: i));
      final key = _dateKey(date);
      final entry = byDate[key];

      if (entry == null || !qualifies(entry)) {
        break;
      }
      streak++;
    }

    return streak;
  }

  static String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}

class _BadgeItem {
  const _BadgeItem({
    required this.title,
    required this.description,
    required this.unlocked,
  });

  final String title;
  final String description;
  final bool unlocked;
}
