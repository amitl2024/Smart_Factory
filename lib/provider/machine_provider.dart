import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Machine {
  final String id;
  final String name;
  final String status;
  final String dueDate;
  final DateTime? nextMaintenance;
  final bool overdue;

  Machine({
    required this.id,
    required this.name,
    required this.status,
    required this.dueDate,
    this.nextMaintenance,
    this.overdue = false,
  });
}

class MachineProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  List<Machine> _machines = [];

  bool get isLoading => _isLoading;
  List<Machine> get machines => _machines;

  MachineProvider() {
    loadMachines();
    // Reload machines when auth state changes (fixes stale list until hot restart)
    _auth.authStateChanges().listen((user) {
      if (user == null) {
        _machines = [];
        notifyListeners();
      } else {
        loadMachines();
      }
    });
  }

  Future<void> loadMachines() async {
    _isLoading = true;
    notifyListeners();

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      // Assigned machines are stored in 'assigned_machines'. Query those for this technician.
      final query =
          await _firestore
              .collection('assigned_machines')
              .where('technicianId', isEqualTo: uid)
              .get();

      final now = DateTime.now();

      final temp = <Machine>[];
      for (final doc in query.docs) {
        final data = doc.data();
        final machineId = data['machineId'] ?? doc.id;
        String name = data['machineName'] ?? 'Unknown';
        // try fetch machine document for nextMaintenance info
        DateTime? nextMaint;
        bool isOverdue = false;
        try {
          final mSnap =
              await _firestore.collection('machine').doc(machineId).get();
          if (mSnap.exists) {
            final m = mSnap.data();
            if (m != null) {
              name = m['name'] ?? name;
              // Check both nextMaintenanceDate (new) and nextMaintenance (legacy)
              dynamic nm = m['nextMaintenanceDate'] ?? m['nextMaintenance'];
              if (nm != null) {
                if (nm is Timestamp) {
                  nextMaint = nm.toDate();
                } else if (nm is String) {
                  nextMaint = DateTime.tryParse(nm);
                }
              }

              // Update overdue status in Firestore if needed
              if (nextMaint != null) {
                final shouldBeOverdue = nextMaint.isBefore(now);
                final currentOverdue = m['overdue'] ?? false;
                if (shouldBeOverdue != currentOverdue) {
                  await mSnap.reference.update({'overdue': shouldBeOverdue});
                }
                isOverdue = shouldBeOverdue;
              }
            }
          }
        } catch (_) {}

        final status = () {
          if (nextMaint == null) return 'assigned';
          final diff = nextMaint.difference(now).inDays;
          if (nextMaint.isBefore(now)) return 'overdue';
          // Due soon if within 2 days (as per requirements)
          if (diff <= 2) return 'duesoon';
          if (diff <= 7)
            return 'duesoon'; // Keep 7 days for backward compatibility
          return 'ontime';
        }();

        if (nextMaint != null && nextMaint.isBefore(now)) isOverdue = true;

        final dueDateStr =
            nextMaint != null
                ? nextMaint.toIso8601String()
                : (data['assignedAt']?.toString() ?? 'N/A');

        temp.add(
          Machine(
            id: machineId.toString(),
            name: name,
            status: status,
            dueDate: dueDateStr,
            nextMaintenance: nextMaint,
            overdue: isOverdue,
          ),
        );
      }

      _machines = temp;
    } catch (e) {
      debugPrint('⚠️ Error loading machines: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
