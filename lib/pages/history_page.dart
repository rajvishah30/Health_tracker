import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import '../theme/app_colors.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<DailyHealthEntry>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = widget.firestoreService.fetchAllHealthData();
  }

  Future<void> _refresh() async {
    final next = widget.firestoreService.fetchAllHealthData();
    setState(() {
      _historyFuture = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<DailyHealthEntry>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Could not load history.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          final entries = snapshot.data ?? const <DailyHealthEntry>[];
          if (entries.isEmpty) {
            return const Center(child: Text('No history yet.'));
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: entries.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      'History',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                  );
                }

                final entry = entries[index - 1];
                final dateLabel = _dateLabel(entry.date);
                final data = entry.data;

                return Card(
                  color: AppColors.cardBackground,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      dateLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    subtitle: Text(
                      'Water ${data.waterLiters.toStringAsFixed(2)}L • Steps ${data.steps} • Meals ${data.completedMealsCount}/3',
                      style: const TextStyle(color: AppColors.text),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      _line('Water goal',
                          '${data.waterGoalLiters.toStringAsFixed(2)} L'),
                      _line(
                          'Breakfast',
                          _mealStatus(data.breakfast, data.breakfastAt,
                              data.breakfastNote)),
                      _line(
                          'Lunch',
                          _mealStatus(
                              data.lunch, data.lunchAt, data.lunchNote)),
                      _line(
                          'Dinner',
                          _mealStatus(
                              data.dinner, data.dinnerAt, data.dinnerNote)),
                      const SizedBox(height: 8),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Water entries',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.text),
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (data.waterLogs.isEmpty)
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('No water logs'),
                        )
                      else
                        ...data.waterLogs.reversed.map((log) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                  '${log.ml} ml at ${_timeLabel(log.time)}'),
                            ),
                          );
                        }),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text('$label: $value'),
    );
  }

  String _dateLabel(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _timeLabel(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _mealStatus(bool done, DateTime? when, String note) {
    if (!done) return 'Not completed';
    final timeText = when == null ? 'time not set' : _timeLabel(when);
    if (note.trim().isEmpty) return 'Completed at $timeText';
    return 'Completed at $timeText • $note';
  }
}
