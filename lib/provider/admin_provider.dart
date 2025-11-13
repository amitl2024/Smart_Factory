import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AdminProvider with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _machines = [];
  List<Map<String, dynamic>> _assignedMachines = [];
  List<Map<String, dynamic>> _technicians = [];
  List<Map<String, dynamic>> _logs = [];
  Map<String, int> _dashboardStats = {};
  final Map<String, List<Map<String, dynamic>>> _sparePartsByMachine = {};

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get machines => _machines;
  List<Map<String, dynamic>> get assignedMachines => _assignedMachines;
  List<Map<String, dynamic>> get technicians => _technicians;
  List<Map<String, dynamic>> get logs => _logs;
  List<Map<String, dynamic>> sparePartsFor(String machineId) =>
      _sparePartsByMachine[machineId] ?? [];

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void _setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  // 🧭 Load Machines for dashboard
  Future<void> loadMachines() async {
    _setLoading(true);
    try {
      // load available machines from 'machine' collection (singular)
      final snapshot = await _db.collection('machine').get();
      final machinesList = <Map<String, dynamic>>[];

      // Load technicians map for name lookup
      final techniciansSnapshot =
          await _db
              .collection('users')
              .where('role', isEqualTo: 'technician')
              .get();
      final techniciansMap = <String, String>{};
      for (final doc in techniciansSnapshot.docs) {
        techniciansMap[doc.id] = doc.data()['name'] ?? 'Unknown';
      }

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final machine = {'id': doc.id, ...data};

        // Add technician name if assignedTechnicianId exists
        final techId = data['assignedTechnicianId'];
        if (techId != null && techniciansMap.containsKey(techId)) {
          machine['assignedTechnicianName'] = techniciansMap[techId];
        }

        machinesList.add(machine);
      }

      _machines = machinesList;
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  // 🧑‍🔧 Load Technicians for dropdown
  Future<void> loadTechnicians() async {
    _setLoading(true);
    _setError(null);
    try {
      final snapshot =
          await _db
              .collection('users')
              .where('role', isEqualTo: 'technician')
              .get();

      if (snapshot.docs.isEmpty) {
        debugPrint('⚠️ No technicians found in Firestore.');
      }

      _technicians =
          snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'name': data['name'] ?? 'Unnamed',
              'email': data['email'] ?? '',
              'number': data['number'] ?? '',
              'role': data['role'] ?? '',
            };
          }).toList();
      debugPrint('✅ Loaded ${_technicians.length} technicians.');
    } catch (e) {
      debugPrint('❌ loadTechnicians error: $e');
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  // 🏭 Add new machine
  Future<void> addMachine({
    required String name,
    required String type,
    required String status,
    required DateTime dueDate,
    int? maintenanceIntervalDays,
    String? assignedTechnicianId,
  }) async {
    _setLoading(true);
    try {
      final now = DateTime.now();
      final addedDate = now; // Use current date as addedDate

      // Calculate nextMaintenanceDate = addedDate + 10 days (default)
      final nextMaintenanceDate = addedDate.add(const Duration(days: 10));

      // Save machines to 'machine' collection (available machines)
      final machineData = {
        'name': name.trim(),
        'type': type.trim(),
        'status': status.trim(),
        'dueDate': dueDate.toIso8601String(),
        'createdAt': Timestamp.fromDate(now),
        'addedDate': Timestamp.fromDate(addedDate),
        'nextMaintenanceDate': Timestamp.fromDate(nextMaintenanceDate),
        'overdue': nextMaintenanceDate.isBefore(now),
      };

      // Store assigned technician ID if provided
      if (assignedTechnicianId != null && assignedTechnicianId.isNotEmpty) {
        machineData['assignedTechnicianId'] = assignedTechnicianId;
      }

      // Add maintenance interval if provided (for backward compatibility)
      if (maintenanceIntervalDays != null && maintenanceIntervalDays > 0) {
        machineData['maintenanceIntervalDays'] = maintenanceIntervalDays;
        // Also update nextMaintenance for backward compatibility
        final nextMaintenance = dueDate.add(
          Duration(days: maintenanceIntervalDays),
        );
        machineData['nextMaintenance'] = Timestamp.fromDate(nextMaintenance);
        machineData['lastMaintenance'] = Timestamp.fromDate(now);
      }

      await _db.collection('machine').add(machineData);
      // Reload dashboard stats after adding machine
      await loadDashboardStats();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateMachine(String id, Map<String, dynamic> data) async {
    try {
      await _db.collection('machine').doc(id).update(data);
      await loadMachines();
    } catch (e) {
      _setError(e.toString());
    }
  }

  Future<void> loadDashboardStats() async {
    _setLoading(true);
    try {
      // Use the singular 'machine' collection (available machines)
      final machines = await _db.collection('machine').get();
      // Count technicians with a query for accuracy
      final techniciansQuery =
          await _db
              .collection('users')
              .where('role', isEqualTo: 'technician')
              .get();
      final logs = await _db.collection('maintenance_logs').get();

      _dashboardStats = {
        'machines': machines.size,
        'technicians': techniciansQuery.size,
        'logs': logs.size,
      };
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
    notifyListeners();
  }

  // Add getter
  Map<String, int> get dashboardStats => {
    'machines': _dashboardStats['machines'] ?? 0,
    'technicians': _dashboardStats['technicians'] ?? 0,
    'logs': _dashboardStats['logs'] ?? 0,
  };

  Future<void> deleteMachine(String id) async {
    try {
      await _db.collection('machine').doc(id).delete();
      _machines.removeWhere((m) => m['id'] == id);
      // Reload dashboard stats after deleting machine
      await loadDashboardStats();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    }
  }

  // Assigned machines handling (stores assignments in 'assigned_machines')
  Future<void> assignMachine({
    required String machineId,
    required String machineName,
    required String technicianId,
    required String technicianName,
  }) async {
    _setLoading(true);
    try {
      await _db.collection('assigned_machines').add({
        'machineId': machineId,
        'machineName': machineName,
        'technicianId': technicianId,
        'technicianName': technicianName,
        'assignedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  // Unassign machine
  Future<void> unassignMachine(String assignmentId) async {
    _setLoading(true);
    try {
      await _db.collection('assigned_machines').doc(assignmentId).delete();
      _assignedMachines.removeWhere((a) => a['id'] == assignmentId);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadAssignedMachines() async {
    _setLoading(true);
    try {
      final snapshot = await _db.collection('assigned_machines').get();
      _assignedMachines =
          snapshot.docs.map((doc) {
            return {'id': doc.id, ...doc.data()};
          }).toList();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  // Load maintenance logs for admin view
  Future<void> loadLogs() async {
    _setLoading(true);
    try {
      final snapshot =
          await _db
              .collection('maintenance_logs')
              .orderBy('createdAt', descending: true)
              .get();
      _logs =
          snapshot.docs.map((doc) {
            return {'id': doc.id, ...doc.data()};
          }).toList();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadSparePartsForMachine(String machineId) async {
    _setLoading(true);
    try {
      List<Map<String, dynamic>> items = [];
      try {
        final snapshot =
            await _db
                .collection('spare_parts')
                .where('machineId', isEqualTo: machineId)
                .orderBy('date', descending: true)
                .get();
        items =
            snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
      } catch (e) {
        final snapshot =
            await _db
                .collection('spare_parts')
                .where('machineId', isEqualTo: machineId)
                .get();
        items =
            snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
        items.sort((a, b) {
          final da = a['date'];
          final db = b['date'];
          DateTime? ta;
          DateTime? tb;
          try {
            if (da != null && da.runtimeType.toString().contains('Timestamp'))
              ta = da.toDate();
            else if (da is String)
              ta = DateTime.tryParse(da);
            else if (da is DateTime)
              ta = da;
          } catch (_) {}
          try {
            if (db != null && db.runtimeType.toString().contains('Timestamp'))
              tb = db.toDate();
            else if (db is String)
              tb = DateTime.tryParse(db);
            else if (db is DateTime)
              tb = db;
          } catch (_) {}
          if (ta == null && tb == null) return 0;
          if (ta == null) return 1;
          if (tb == null) return -1;
          return tb.compareTo(ta); // desc
        });
      }
      _sparePartsByMachine[machineId] = items;
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  // 📦 Stats
  Future<Map<String, int>> getStats() async {
    try {
      final machines = await _db.collection('machine').get();
      final technicians =
          await _db
              .collection('users')
              .where('role', isEqualTo: 'technician')
              .get();
      final logs = await _db.collection('maintenance_logs').get();
      return {
        'machines': machines.size,
        'technicians': technicians.size,
        'logs': logs.size,
      };
    } catch (e) {
      _setError(e.toString());
      return {'machines': 0, 'technicians': 0, 'logs': 0};
    }
  }
}
