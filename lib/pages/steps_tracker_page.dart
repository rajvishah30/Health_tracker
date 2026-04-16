import 'package:flutter/material.dart';
import 'dart:async';

import '../models/health_data.dart';
import '../services/firestore_service.dart';
import '../services/step_counter_service.dart';
import '../theme/app_colors.dart';

class StepsTrackerPage extends StatefulWidget {
  const StepsTrackerPage({
    super.key,
    required this.firestoreService,
    required this.selectedDate,
  });

  final FirestoreService firestoreService;
  final DateTime selectedDate;

  @override
  State<StepsTrackerPage> createState() => _StepsTrackerPageState();
}

class _StepsTrackerPageState extends State<StepsTrackerPage> {
  final StepCounterService _stepCounterService = StepCounterService();

  StreamSubscription<int>? _stepsSubscription;
  int? _latestRawSteps;
  bool _permissionGranted = false;
  bool _syncing = false;
  String _statusText = 'Connecting to step sensor...';

  DateTime get _normalizedDate {
    final d = widget.selectedDate;
    return DateTime(d.year, d.month, d.day);
  }

  @override
  void initState() {
    super.initState();
    _startStepTracking();
  }

  @override
  void didUpdateWidget(covariant StepsTrackerPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.selectedDate != widget.selectedDate &&
        _latestRawSteps != null) {
      _syncSensorValue(_latestRawSteps!);
    }
  }

  @override
  void dispose() {
    _stepsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startStepTracking() async {
    final granted = await _stepCounterService.requestPermission();
    if (!granted) {
      setState(() {
        _permissionGranted = false;
        _statusText =
            'Activity permission denied. Please allow it in settings.';
      });
      return;
    }

    setState(() {
      _permissionGranted = true;
      _statusText = 'Sensor connected. Counting your live steps.';
    });

    _stepsSubscription = _stepCounterService.stepStream().listen(
      (rawSteps) {
        _latestRawSteps = rawSteps;
        _syncSensorValue(rawSteps);
      },
      onError: (error) {
        setState(() {
          _statusText = 'Step sensor is not available on this device.';
        });
      },
      cancelOnError: false,
    );
  }

  Future<void> _syncSensorValue(int rawSteps) async {
    if (_syncing) return;

    _syncing = true;
    try {
      final synced = await widget.firestoreService
          .syncStepsFromSensor(_normalizedDate, rawSteps);
      if (!mounted) return;
      setState(() {
        _statusText = 'Live steps synced: $synced';
      });
    } finally {
      _syncing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<HealthData>(
        stream: widget.firestoreService.watchHealthData(widget.selectedDate),
        builder: (context, snapshot) {
          final health = snapshot.data ?? HealthData.empty();

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Steps Tracker',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Selected date: ${widget.firestoreService.dateToDocumentId(widget.selectedDate)}',
                  style: const TextStyle(color: AppColors.text),
                ),
                const SizedBox(height: 24),
                Card(
                  color: AppColors.cardBackground,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const Icon(Icons.directions_walk,
                            color: AppColors.steps, size: 34),
                        const SizedBox(width: 12),
                        Text(
                          'Current: ${health.steps} steps',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  color: AppColors.cardBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          _permissionGranted
                              ? Icons.sensors
                              : Icons.warning_amber_rounded,
                          color: AppColors.text,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _statusText,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.steps,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () async {
                      if (_latestRawSteps == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('No live sensor data yet')),
                        );
                        return;
                      }

                      await _syncSensorValue(_latestRawSteps!);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Step count synced from sensor')),
                      );
                    },
                    icon: const Icon(Icons.sync),
                    label: const Text(
                      'Sync Sensor Steps',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'No manual input is needed. This page reads from your phone step sensor.',
                  style: TextStyle(color: AppColors.text),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
