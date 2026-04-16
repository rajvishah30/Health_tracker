import 'package:flutter/material.dart';

import '../models/health_data.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';

class MealsTrackerPage extends StatelessWidget {
  const MealsTrackerPage({
    super.key,
    required this.firestoreService,
    required this.selectedDate,
  });

  final FirestoreService firestoreService;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<HealthData>(
        stream: firestoreService.watchHealthData(selectedDate),
        builder: (context, snapshot) {
          final health = snapshot.data ?? HealthData.empty();

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Meals Tracker',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Selected date: ${firestoreService.dateToDocumentId(selectedDate)}',
                  style: const TextStyle(color: AppColors.text),
                ),
                const SizedBox(height: 20),
                _MealTile(
                  label: 'Breakfast',
                  value: health.breakfast,
                  color: AppColors.meals,
                  note: health.breakfastNote,
                  mealAt: health.breakfastAt,
                  onChanged: (value) => firestoreService.saveMeal(
                      selectedDate, 'breakfast', value),
                  onNoteSaved: (text) => firestoreService.saveMealNote(
                      selectedDate, 'breakfast', text),
                ),
                const SizedBox(height: 10),
                _MealTile(
                  label: 'Lunch',
                  value: health.lunch,
                  color: AppColors.meals,
                  note: health.lunchNote,
                  mealAt: health.lunchAt,
                  onChanged: (value) =>
                      firestoreService.saveMeal(selectedDate, 'lunch', value),
                  onNoteSaved: (text) => firestoreService.saveMealNote(
                      selectedDate, 'lunch', text),
                ),
                const SizedBox(height: 10),
                _MealTile(
                  label: 'Dinner',
                  value: health.dinner,
                  color: AppColors.meals,
                  note: health.dinnerNote,
                  mealAt: health.dinnerAt,
                  onChanged: (value) =>
                      firestoreService.saveMeal(selectedDate, 'dinner', value),
                  onNoteSaved: (text) => firestoreService.saveMealNote(
                      selectedDate, 'dinner', text),
                ),
                const SizedBox(height: 18),
                Card(
                  color: AppColors.cardBackground,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Completed meals: ${health.completedMealsCount} / 3',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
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

class _MealTile extends StatelessWidget {
  const _MealTile({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.color,
    required this.note,
    required this.mealAt,
    required this.onNoteSaved,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color color;
  final String note;
  final DateTime? mealAt;
  final ValueChanged<String> onNoteSaved;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        child: Column(
          children: [
            CheckboxListTile(
              value: value,
              onChanged: (checked) => onChanged(checked ?? false),
              title: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(mealAt == null
                  ? 'Time not recorded yet'
                  : 'Ate at ${_timeLabel(mealAt!)}'),
              activeColor: color,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextFormField(
                key: ValueKey('$label-$note'),
                initialValue: note,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: onNoteSaved,
                decoration: InputDecoration(
                  hintText: 'Write what you ate...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: color, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Press done on keyboard to save note',
              style: TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
