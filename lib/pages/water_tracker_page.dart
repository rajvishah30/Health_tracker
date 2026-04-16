import 'package:flutter/material.dart';

import '../models/health_data.dart';
import '../services/firestore_service.dart';
import '../theme/app_colors.dart';

class WaterTrackerPage extends StatefulWidget {
  const WaterTrackerPage({
    super.key,
    required this.firestoreService,
    required this.selectedDate,
  });

  final FirestoreService firestoreService;
  final DateTime selectedDate;

  @override
  State<WaterTrackerPage> createState() => _WaterTrackerPageState();
}

class _WaterTrackerPageState extends State<WaterTrackerPage> {
  int _selectedMl = 200;

  Future<void> _setGoal(BuildContext context, double currentGoal) async {
    final controller =
        TextEditingController(text: currentGoal.toStringAsFixed(2));

    final result = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set daily water goal (L)'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: 'Example: 2.5'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(controller.text.trim());
                Navigator.of(context).pop(value);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result == null || result <= 0) return;
    await widget.firestoreService
        .saveWaterGoalLiters(widget.selectedDate, result);
  }

  Future<void> _customMl(BuildContext context) async {
    final controller = TextEditingController();

    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Custom water amount (ml)'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'Example: 325'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(controller.text.trim());
                Navigator.of(context).pop(value);
              },
              child: const Text('Use'),
            ),
          ],
        );
      },
    );

    if (result == null || result <= 0) return;
    setState(() {
      _selectedMl = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<HealthData>(
        stream: widget.firestoreService.watchHealthData(widget.selectedDate),
        builder: (context, snapshot) {
          final health = snapshot.data ?? HealthData.empty();
          final goal =
              health.waterGoalLiters <= 0 ? 2.5 : health.waterGoalLiters;
          final progress =
              ((health.waterLiters / goal) * 100).clamp(0, 100).toInt();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Water Tracker',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Date: ${widget.firestoreService.dateToDocumentId(widget.selectedDate)}',
                style: const TextStyle(color: AppColors.text),
              ),
              const SizedBox(height: 14),
              Card(
                color: AppColors.cardMint,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today: ${health.waterLiters.toStringAsFixed(2)} / ${goal.toStringAsFixed(2)} L ($progress%)',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: (progress / 100).clamp(0, 1),
                        color: AppColors.water,
                        backgroundColor: Colors.white,
                        minHeight: 9,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => _setGoal(context, goal),
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Set water goal'),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.waterAction),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Choose glass size (ml)',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.text),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _mlChip(100),
                  _mlChip(150),
                  _mlChip(200),
                  _mlChip(250),
                  _mlChip(300),
                  OutlinedButton(
                    onPressed: () => _customMl(context),
                    child: const Text('Custom ml'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: AppColors.waterAction,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  await widget.firestoreService.addWaterIntake(
                      widget.selectedDate, _selectedMl, DateTime.now());
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added $_selectedMl ml')),
                  );
                },
                icon: const Icon(Icons.add),
                label: Text('Add $_selectedMl ml'),
              ),
              const SizedBox(height: 16),
              const Text(
                'Today\'s water log',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.text),
              ),
              const SizedBox(height: 8),
              if (health.waterLogs.isEmpty)
                const Card(
                  color: AppColors.cardBlue,
                  elevation: 0,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('No entries yet.'),
                  ),
                )
              else
                ...health.waterLogs.reversed.map((entry) {
                  return Card(
                    color: AppColors.cardLavender,
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.water_drop_rounded,
                          color: AppColors.water),
                      title: Text('${entry.ml} ml'),
                      subtitle: Text('Time: ${_timeLabel(entry.time)}'),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Widget _mlChip(int ml) {
    final selected = _selectedMl == ml;
    return ChoiceChip(
      selected: selected,
      label: Text('$ml ml'),
      onSelected: (_) {
        setState(() {
          _selectedMl = ml;
        });
      },
      selectedColor: AppColors.water.withValues(alpha: 0.25),
      labelStyle: const TextStyle(color: AppColors.text),
    );
  }

  String _timeLabel(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
