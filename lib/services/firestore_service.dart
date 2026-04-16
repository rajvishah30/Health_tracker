import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/health_data.dart';

class DailyHealthEntry {
  const DailyHealthEntry({required this.date, required this.data});

  final DateTime date;
  final HealthData data;
}

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestoreInstance = firestore;

  final FirebaseFirestore? _firestoreInstance;

  FirebaseFirestore get _firestore {
    if (_firestoreInstance != null) {
      return _firestoreInstance!;
    }
    // On web without Firebase config, this will gracefully fail but won't crash the app
    try {
      return FirebaseFirestore.instance;
    } catch (e) {
      throw Exception(
          'Firebase not initialized. On web, Firebase setup is required.');
    }
  }

  CollectionReference<Map<String, dynamic>> get _healthCollection {
    return _firestore.collection('health_data');
  }

  String dateToDocumentId(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Stream<HealthData> watchHealthData(DateTime date) {
    final docId = dateToDocumentId(date);
    return _healthCollection.doc(docId).snapshots().map((snapshot) {
      return HealthData.fromMap(snapshot.data());
    });
  }

  Future<void> saveWaterLiters(DateTime date, double liters) {
    final docId = dateToDocumentId(date);
    final clamped = liters < 0 ? 0 : liters;
    final legacyGlasses = (clamped / 0.25).round();

    return _healthCollection.doc(docId).set(
        {'waterLiters': clamped, 'water': legacyGlasses},
        SetOptions(merge: true));
  }

  Future<void> saveWaterGoalLiters(DateTime date, double goalLiters) {
    final docId = dateToDocumentId(date);
    final clamped = goalLiters <= 0 ? 2.5 : goalLiters;
    return _healthCollection
        .doc(docId)
        .set({'waterGoalLiters': clamped}, SetOptions(merge: true));
  }

  Future<void> addWaterIntake(DateTime date, int ml, DateTime time) async {
    final safeMl = ml <= 0 ? 0 : ml;
    if (safeMl == 0) return;

    final docId = dateToDocumentId(date);
    final docRef = _healthCollection.doc(docId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      final current = HealthData.fromMap(snapshot.data());
      final updatedLiters = current.waterLiters + (safeMl / 1000);
      final updatedLogs = [
        ...current.waterLogs,
        WaterLogEntry(ml: safeMl, time: time),
      ].map((e) => e.toMap()).toList();

      transaction.set(
        docRef,
        {
          'waterLiters': updatedLiters,
          'water': (updatedLiters / 0.25).round(),
          'waterLogs': updatedLogs,
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> saveSteps(DateTime date, int steps) {
    final docId = dateToDocumentId(date);
    return _healthCollection
        .doc(docId)
        .set({'steps': steps}, SetOptions(merge: true));
  }

  Future<void> saveMeal(DateTime date, String mealKey, bool completed) {
    final docId = dateToDocumentId(date);
    final timeKey = '${mealKey}At';

    return _healthCollection.doc(docId).set({
      mealKey: completed,
      timeKey: completed ? DateTime.now().toIso8601String() : null,
    }, SetOptions(merge: true));
  }

  Future<void> saveMealNote(DateTime date, String mealKey, String note) {
    final docId = dateToDocumentId(date);
    final trimmed = note.trim();
    return _healthCollection.doc(docId).set(
      {'${mealKey}Note': trimmed},
      SetOptions(merge: true),
    );
  }

  Future<int> syncStepsFromSensor(DateTime date, int rawSensorSteps) async {
    final docId = dateToDocumentId(date);
    final docRef = _healthCollection.doc(docId);

    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      final map = snapshot.data() ?? <String, dynamic>{};
      final base = (map['stepsBase'] as num?)?.toInt() ?? rawSensorSteps;
      final tracked = rawSensorSteps - base;
      final normalized = tracked < 0 ? 0 : tracked;

      transaction.set(
          docRef,
          {
            'stepsBase': base,
            'stepsSensorRaw': rawSensorSteps,
            'steps': normalized,
            'stepsUpdatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));

      return normalized;
    });
  }

  Future<List<DailyHealthEntry>> fetchRecentHealthData(
      {required int days}) async {
    final today = DateTime.now();
    final start = today.subtract(Duration(days: days - 1));

    final querySnapshot = await _healthCollection.get();

    final mapped =
        querySnapshot.docs.where((doc) => _isDateDocId(doc.id)).map((doc) {
      return DailyHealthEntry(
        date: _parseDocumentDate(doc.id),
        data: HealthData.fromMap(doc.data()),
      );
    }).where((entry) {
      final d = DateTime(entry.date.year, entry.date.month, entry.date.day);
      return d.isAtSameMomentAs(DateTime(start.year, start.month, start.day)) ||
          d.isAfter(start);
    }).toList();

    mapped.sort((a, b) => b.date.compareTo(a.date));
    return mapped;
  }

  Future<List<DailyHealthEntry>> fetchAllHealthData() async {
    final querySnapshot = await _healthCollection.get();
    final entries =
        querySnapshot.docs.where((doc) => _isDateDocId(doc.id)).map((doc) {
      return DailyHealthEntry(
        date: _parseDocumentDate(doc.id),
        data: HealthData.fromMap(doc.data()),
      );
    }).toList();

    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  DateTime _parseDocumentDate(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return DateTime.now();

    final year = int.tryParse(parts[0]) ?? 0;
    final month = int.tryParse(parts[1]) ?? 1;
    final day = int.tryParse(parts[2]) ?? 1;
    return DateTime(year, month, day);
  }

  bool _isDateDocId(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return false;

    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return false;
    if (y < 1900 || m < 1 || m > 12 || d < 1 || d > 31) return false;
    return true;
  }
}
