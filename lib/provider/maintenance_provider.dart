import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class MaintenanceProvider with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void _setError(String? m) {
    _error = m;
    notifyListeners();
  }

  /// For now, this just creates a maintenance log record in Firestore.
  /// Later we’ll add Supabase image upload.
  Future<void> addMaintenanceLog({
    required String machineId,
    required String machineName,
    required DateTime date,
    required String partsReplaced,
    List<String>? spareParts,
    required double cost,
    String? remarks,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      final logRef = await _db.collection('maintenance_logs').add({
        'machineId': machineId,
        'machineName': machineName,
        'technicianId': uid,
        'date': Timestamp.fromDate(date),
        'partsReplaced': partsReplaced,
        'spareParts': spareParts ?? [],
        'cost': cost,
        'remarks': remarks ?? '',
        'imageUrl': '', // placeholder for Supabase later
        'createdAt': FieldValue.serverTimestamp(),
      });

      final parts = <String>[];
      if (spareParts != null) parts.addAll(spareParts);
      if (partsReplaced.isNotEmpty) {
        parts.addAll(
          partsReplaced
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
      }

      // Distribute cost evenly across parts (or use total cost if only one part)
      final partCost =
          parts.isEmpty
              ? 0.0
              : (parts.length == 1 ? cost : cost / parts.length);

      for (final p in parts) {
        await _db.collection('spare_parts').add({
          'machineId': machineId,
          'machineName': machineName,
          'partName': p.trim(),
          'date': Timestamp.fromDate(date),
          'cost': partCost,
          'totalCost': cost, // Store total cost for reference
          'technicianId': uid,
          'logId': logRef.id,
          'source': 'maintenance_log',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Update machine document with new maintenance dates
      final docRef = _db.collection('machine').doc(machineId);
      final snap = await docRef.get();

      // Use maintenance interval if available, otherwise default to 10 days (as per requirements)
      int intervalDays = 10; // Default to 10 days as per requirements
      if (snap.exists) {
        final data = snap.data();
        if (data != null && data['maintenanceIntervalDays'] != null) {
          final v = data['maintenanceIntervalDays'];
          if (v is int) intervalDays = v;
          if (v is String) intervalDays = int.tryParse(v) ?? intervalDays;
        }
      }

      // Calculate next maintenance date: maintenance date + interval days
      final nextMaintenanceDate = date.add(Duration(days: intervalDays));
      final now = DateTime.now();

      // Update machine document with new maintenance dates
      await docRef.update({
        'lastMaintenance': Timestamp.fromDate(date),
        'nextMaintenanceDate': Timestamp.fromDate(
          nextMaintenanceDate,
        ), // New field
        'nextMaintenance': Timestamp.fromDate(
          nextMaintenanceDate,
        ), // Legacy field for backward compatibility
        'overdue': nextMaintenanceDate.isBefore(now),
      });
    } catch (e) {
      if (kDebugMode) print('Error adding maintenance log: $e');
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Add a daily reading for a machine. This creates a maintenance_log entry
  /// with type 'daily_reading' and updates the machine document's
  /// `lastMaintenance` and `nextMaintenance` fields. If the machine document
  /// contains `maintenanceIntervalDays` that value will be used to compute
  /// the next maintenance date, otherwise a default of 30 days is used.
  Future<void> addDailyReading({
    required String machineId,
    required String machineName,
    required DateTime date,
    required double readingValue,
    String? readingUnit,
    String? partsReplaced,
    List<String>? spareParts,
    double? cost,
    String? remarks,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      // Create the maintenance log entry
      final logRef = await _db.collection('maintenance_logs').add({
        'machineId': machineId,
        'machineName': machineName,
        'technicianId': uid,
        'type': 'daily_reading',
        'readingValue': readingValue,
        'readingUnit': readingUnit ?? '',
        'date': Timestamp.fromDate(date),
        'partsReplaced': partsReplaced ?? '',
        'spareParts': spareParts ?? [],
        'cost': cost ?? 0.0,
        'remarks': remarks ?? '',
        'imageUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      final parts = <String>[];
      if (spareParts != null) parts.addAll(spareParts);
      if ((partsReplaced ?? '').isNotEmpty) {
        parts.addAll(
          (partsReplaced ?? '')
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
      }

      // Distribute cost evenly across parts (or use total cost if only one part or no cost specified)
      final totalCost = cost ?? 0.0;
      final partCost =
          parts.isEmpty
              ? 0.0
              : (parts.length == 1 ? totalCost : totalCost / parts.length);

      for (final p in parts) {
        await _db.collection('spare_parts').add({
          'machineId': machineId,
          'machineName': machineName,
          'partName': p.trim(),
          'date': Timestamp.fromDate(date),
          'cost': partCost,
          'totalCost': totalCost, // Store total cost for reference
          'technicianId': uid,
          'logId': logRef.id,
          'createdAt': FieldValue.serverTimestamp(),
          'source': 'daily_reading',
        });
      }

      // Fetch machine doc to read maintenance interval (if present)
      final docRef = _db.collection('machine').doc(machineId);
      final snap = await docRef.get();

      // Use maintenance interval if available, otherwise default to 10 days (as per requirements)
      int intervalDays = 10; // Default to 10 days as per requirements
      if (snap.exists) {
        final data = snap.data();
        if (data != null && data['maintenanceIntervalDays'] != null) {
          final v = data['maintenanceIntervalDays'];
          if (v is int) intervalDays = v;
          if (v is String) intervalDays = int.tryParse(v) ?? intervalDays;
        }
      }

      // Calculate next maintenance date: maintenance date + interval days
      final nextMaintenanceDate = date.add(Duration(days: intervalDays));
      final now = DateTime.now();

      // Update machine document with last/next maintenance timestamps
      await docRef.update({
        'lastMaintenance': Timestamp.fromDate(date),
        'nextMaintenanceDate': Timestamp.fromDate(
          nextMaintenanceDate,
        ), // New field
        'nextMaintenance': Timestamp.fromDate(
          nextMaintenanceDate,
        ), // Legacy field for backward compatibility
        'overdue': nextMaintenanceDate.isBefore(now),
      });
    } catch (e) {
      if (kDebugMode) print('Error adding daily reading: $e');
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Compute next maintenance date from given [date] and interval in days.
  /// Extracted to make testing easier.
  static DateTime computeNextFrom(DateTime date, int intervalDays) {
    final base = DateTime(date.year, date.month, date.day);
    return base.add(Duration(days: intervalDays));
  }

  /// Update overdue status for all machines based on nextMaintenanceDate or nextMaintenance
  Future<void> updateOverdueStatus() async {
    try {
      final now = DateTime.now();
      final machinesSnapshot = await _db.collection('machine').get();

      final batch = _db.batch();
      int updateCount = 0;

      for (final doc in machinesSnapshot.docs) {
        final data = doc.data();
        // Check both nextMaintenanceDate (new) and nextMaintenance (legacy)
        dynamic nextMaint =
            data['nextMaintenanceDate'] ?? data['nextMaintenance'];

        if (nextMaint != null) {
          DateTime? nextDate;
          if (nextMaint.runtimeType.toString().contains('Timestamp')) {
            nextDate = nextMaint.toDate();
          } else if (nextMaint is String) {
            nextDate = DateTime.tryParse(nextMaint);
          }

          if (nextDate != null) {
            final isOverdue = nextDate.isBefore(now);
            final currentOverdue = data['overdue'] ?? false;

            if (isOverdue != currentOverdue) {
              batch.update(doc.reference, {'overdue': isOverdue});
              updateCount++;
            }
          }
        }
      }

      if (updateCount > 0) {
        await batch.commit();
        if (kDebugMode) {
          print('Updated overdue status for $updateCount machines');
        }
      }
    } catch (e) {
      if (kDebugMode) print('Error updating overdue status: $e');
    }
  }
}
