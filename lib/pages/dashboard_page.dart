import 'package:flutter/material.dart';

import '../models/health_data.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';
import '../widgets/summary_card.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.firestoreService,
    required this.selectedDate,
    required this.onOpenWater,
    required this.onOpenSteps,
    required this.onOpenMeals,
    required this.onOpenHistory,
  });

  final FirestoreService firestoreService;
  final DateTime selectedDate;
  final VoidCallback onOpenWater;
  final VoidCallback onOpenSteps;
  final VoidCallback onOpenMeals;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<HealthData>(
        stream: firestoreService.watchHealthData(selectedDate),
        builder: (context, snapshot) {
          final health = snapshot.data ?? HealthData.empty();
          final waterGoal =
              health.waterGoalLiters <= 0 ? 2.5 : health.waterGoalLiters;
          final waterPercent =
              ((health.waterLiters / waterGoal) * 100).clamp(0, 100).toInt();
          final stepsPercent =
              ((health.steps / 10000) * 100).clamp(0, 100).toInt();
          final mealsDone = health.completedMealsCount;
          final mealsPercent = ((mealsDone / 3) * 100).clamp(0, 100).toInt();
          final dailyScore =
              ((waterPercent + stepsPercent + mealsPercent) / 3).round();

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            children: [
              const Text(
                'Health Dashboard',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                elevation: 0,
                color: AppColors.cardBlue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        color: AppColors.dateAccent,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Today: ${firestoreService.dateToDocumentId(selectedDate)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _DailyScoreCard(score: dailyScore),
              const SizedBox(height: 12),
              _InsightsCard(
                waterPercent: waterPercent,
                stepsPercent: stepsPercent,
                mealsPercent: mealsPercent,
              ),
              const SizedBox(height: 12),
              _QuickActionsRow(
                onOpenWater: onOpenWater,
                onOpenSteps: onOpenSteps,
                onOpenMeals: onOpenMeals,
              ),
              const SizedBox(height: 12),
              _StreaksCard(firestoreService: firestoreService),
              const SizedBox(height: 12),
              SummaryCard(
                title: 'Water Intake',
                currentValue: '${health.waterLiters.toStringAsFixed(2)} L',
                goalValue: '${health.waterGoalLiters.toStringAsFixed(2)} L',
                progressColor: AppColors.water,
                cardColor: AppColors.cardMint,
                buttonColor: AppColors.waterAction,
                progressText: '$waterPercent%',
                buttonLabel: 'Open Water Tracker',
                onPressed: onOpenWater,
              ),
              const SizedBox(height: 10),
              SummaryCard(
                title: 'Steps',
                currentValue: '${health.steps} steps',
                goalValue: '10,000 steps',
                progressColor: AppColors.steps,
                cardColor: AppColors.cardBlue,
                buttonColor: AppColors.stepsAction,
                progressText: '$stepsPercent%',
                buttonLabel: 'Open Steps Tracker',
                onPressed: onOpenSteps,
              ),
              const SizedBox(height: 10),
              SummaryCard(
                title: 'Meals',
                currentValue: '$mealsDone completed',
                goalValue: '3 meals',
                progressColor: AppColors.meals,
                cardColor: AppColors.cardPeach,
                buttonColor: AppColors.mealsAction,
                progressText: '$mealsPercent%',
                buttonLabel: 'Open Meals Tracker',
                onPressed: onOpenMeals,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: AppColors.primaryAccent,
                  foregroundColor: Colors.white,
                ),
                onPressed: onOpenHistory,
                icon: const Icon(Icons.history_rounded),
                label: const Text('Open Full History'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DailyScoreCard extends StatelessWidget {
  const _DailyScoreCard({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final normalized = (score / 100).clamp(0.0, 1.0);
    final scoreColor = score >= 80
        ? AppColors.scoreHigh
        : (score >= 60 ? AppColors.scoreMid : AppColors.scoreLow);

    return Card(
      elevation: 0,
      color: AppColors.cardLavender,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              height: 88,
              width: 88,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: normalized,
                    strokeWidth: 9,
                    backgroundColor: Colors.white,
                    valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                  ),
                  Center(
                    child: Text(
                      '$score',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daily Health Score',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _scoreMessage(score),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Score = average of water, steps, and meals progress.',
                    style: TextStyle(fontSize: 12, color: AppColors.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _scoreMessage(int value) {
    if (value >= 85) return 'Excellent consistency today.';
    if (value >= 65) return 'Good progress. Keep pushing.';
    return 'Start with one goal and build momentum.';
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({
    required this.waterPercent,
    required this.stepsPercent,
    required this.mealsPercent,
  });

  final int waterPercent;
  final int stepsPercent;
  final int mealsPercent;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.cardPeach,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Insights',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InsightChip(
                  label: waterPercent >= 100
                      ? 'Water goal done'
                      : 'Water needs focus',
                  color: AppColors.waterAction,
                ),
                _InsightChip(
                  label: stepsPercent >= 100
                      ? 'Steps goal done'
                      : 'Move more today',
                  color: AppColors.stepsAction,
                ),
                _InsightChip(
                  label: mealsPercent >= 100
                      ? 'Meals complete'
                      : 'Meals not complete',
                  color: AppColors.mealsAction,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightChip extends StatelessWidget {
  const _InsightChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style:
            const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text),
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.onOpenWater,
    required this.onOpenSteps,
    required this.onOpenMeals,
  });

  final VoidCallback onOpenWater;
  final VoidCallback onOpenSteps;
  final VoidCallback onOpenMeals;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            label: 'Water',
            icon: Icons.local_drink_rounded,
            color: AppColors.waterAction,
            onTap: onOpenWater,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            label: 'Steps',
            icon: Icons.directions_walk,
            color: AppColors.stepsAction,
            onTap: onOpenSteps,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            label: 'Meals',
            icon: Icons.restaurant_menu_rounded,
            color: AppColors.mealsAction,
            onTap: onOpenMeals,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: color),
      label: Text(
        label,
        style:
            const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        side: BorderSide(color: color.withValues(alpha: 0.6)),
        backgroundColor: Colors.white,
      ),
    );
  }
}

class _StreaksCard extends StatelessWidget {
  const _StreaksCard({required this.firestoreService});

  final FirestoreService firestoreService;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DailyHealthEntry>>(
      future: firestoreService.fetchRecentHealthData(days: 60),
      builder: (context, snapshot) {
        final entries = snapshot.data ?? const <DailyHealthEntry>[];
        final waterStreak = _countStreak(entries, (entry) {
          return entry.data.waterLiters >= entry.data.waterGoalLiters;
        });
        final stepsStreak = _countStreak(entries, (entry) {
          return entry.data.steps >= 10000;
        });
        final mealStreak = _countStreak(entries, (entry) {
          return entry.data.completedMealsCount == 3;
        });

        return Card(
          elevation: 0,
          color: AppColors.cardLavender,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _StreakPill(
                    label: 'Water streak',
                    value: waterStreak,
                    color: AppColors.streakWater,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StreakPill(
                    label: 'Steps streak',
                    value: stepsStreak,
                    color: AppColors.streakSteps,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StreakPill(
                    label: 'Meals streak',
                    value: mealStreak,
                    color: AppColors.streakMeals,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  int _countStreak(
    List<DailyHealthEntry> entries,
    bool Function(DailyHealthEntry entry) qualifies,
  ) {
    if (entries.isEmpty) return 0;

    final byDay = <String, DailyHealthEntry>{};
    for (final entry in entries) {
      byDay[_dateKey(entry.date)] = entry;
    }

    var streak = 0;
    final now = DateTime.now();
    for (var i = 0; i < 365; i++) {
      final date = now.subtract(Duration(days: i));
      final key = _dateKey(date);
      final entry = byDay[key];
      if (entry == null || !qualifies(entry)) break;
      streak++;
    }
    return streak;
  }

  String _dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.text),
          ),
          const SizedBox(height: 4),
          Text(
            '$value day(s)',
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.text),
          ),
        ],
      ),
    );
  }
}
