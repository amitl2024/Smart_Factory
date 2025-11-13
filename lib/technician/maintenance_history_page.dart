import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MaintenanceHistoryPage extends StatefulWidget {
  const MaintenanceHistoryPage({super.key});

  @override
  State<MaintenanceHistoryPage> createState() => _MaintenanceHistoryPageState();
}

class _MaintenanceHistoryPageState extends State<MaintenanceHistoryPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _filterType = 'all'; // all, maintenance, daily_reading

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _getLogs() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Stream.empty();
    }

    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('maintenance_logs')
        .where('technicianId', isEqualTo: uid);

    // Filter by type if needed
    if (_filterType != 'all') {
      query = query.where('type', isEqualTo: _filterType);
    }

    return query.orderBy('date', descending: true).snapshots();
  }

  bool _matchesSearch(Map<String, dynamic> data) {
    if (_searchQuery.isEmpty) return true;
    final query = _searchQuery.toLowerCase();
    final machineName = (data['machineName'] ?? '').toString().toLowerCase();
    final remarks = (data['remarks'] ?? '').toString().toLowerCase();
    final parts = (data['partsReplaced'] ?? '').toString().toLowerCase();
    return machineName.contains(query) ||
        remarks.contains(query) ||
        parts.contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder:
                    (ctx) => Container(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Filter by Type',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          RadioListTile<String>(
                            title: const Text('All'),
                            value: 'all',
                            groupValue: _filterType,
                            onChanged: (v) {
                              setState(() => _filterType = v!);
                              Navigator.pop(ctx);
                            },
                          ),
                          RadioListTile<String>(
                            title: const Text('Maintenance Logs'),
                            value: 'maintenance',
                            groupValue: _filterType,
                            onChanged: (v) {
                              setState(() => _filterType = v!);
                              Navigator.pop(ctx);
                            },
                          ),
                          RadioListTile<String>(
                            title: const Text('Daily Readings'),
                            value: 'daily_reading',
                            groupValue: _filterType,
                            onChanged: (v) {
                              setState(() => _filterType = v!);
                              Navigator.pop(ctx);
                            },
                          ),
                        ],
                      ),
                    ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by machine, remarks, or parts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon:
                    _searchQuery.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                        )
                        : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),
          // Filter chip
          if (_filterType != 'all')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Chip(
                    label: Text(
                      _filterType == 'daily_reading'
                          ? 'Daily Readings'
                          : 'Maintenance',
                    ),
                    onDeleted: () {
                      setState(() => _filterType = 'all');
                    },
                  ),
                ],
              ),
            ),
          // Logs list
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _getLogs(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error: ${snapshot.error}',
                          style: TextStyle(color: theme.colorScheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No maintenance logs found.',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final allLogs = snapshot.data!.docs;
                final filteredLogs =
                    allLogs.where((doc) {
                      return _matchesSearch(doc.data());
                    }).toList();

                if (filteredLogs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No results found for "$_searchQuery"',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    // Force refresh by rebuilding
                    setState(() {});
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredLogs.length,
                    itemBuilder: (context, index) {
                      final doc = filteredLogs[index];
                      final data = doc.data();
                      final machine = data['machineName'] ?? 'Unknown Machine';
                      final type = data['type'] ?? 'maintenance';
                      final isDailyReading = type == 'daily_reading';
                      final parts = data['partsReplaced'] ?? '-';
                      final cost = data['cost'] ?? 0;
                      final date = (data['date'] as Timestamp?)?.toDate();
                      final formattedDate =
                          date != null
                              ? DateFormat.yMMMd().format(date)
                              : 'N/A';
                      final remarks = data['remarks'] ?? '';
                      final readingValue = data['readingValue'];
                      final readingUnit = data['readingUnit'] ?? '';

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                isDailyReading
                                    ? Colors.blue.shade100
                                    : theme.colorScheme.primaryContainer,
                            child: Icon(
                              isDailyReading ? Icons.speed : Icons.build,
                              color:
                                  isDailyReading
                                      ? Colors.blue.shade700
                                      : Colors.white,
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  machine,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (isDailyReading)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Daily Reading',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.blue.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isDailyReading && readingValue != null)
                                Text(
                                  'Reading: $readingValue${readingUnit.isNotEmpty ? ' $readingUnit' : ''}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              if (parts != '-' && parts.toString().isNotEmpty)
                                Text('Parts: $parts'),
                              if (cost > 0) Text('Cost: ₹$cost'),
                              Text('Date: $formattedDate'),
                              if (remarks.isNotEmpty)
                                Text(
                                  'Remarks: $remarks',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                            ],
                          ),
                          isThreeLine: false,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
