import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class SparePartRequestsPage extends StatefulWidget {
  const SparePartRequestsPage({super.key});

  @override
  State<SparePartRequestsPage> createState() => _SparePartRequestsPageState();
}

class _SparePartRequestsPageState extends State<SparePartRequestsPage> {
  String _filterStatus = 'all'; // all, pending, approved, rejected, fulfilled
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot> _getRequests() {
    Query query = FirebaseFirestore.instance
        .collection('spare_part_requests')
        .orderBy('requestedAt', descending: true);

    if (_filterStatus != 'all') {
      query = query.where('status', isEqualTo: _filterStatus);
    }

    return query.snapshots();
  }

  bool _matchesSearch(Map<String, dynamic> data) {
    if (_searchQuery.isEmpty) return true;
    final query = _searchQuery.toLowerCase();
    final partName = (data['partName'] ?? '').toString().toLowerCase();
    final technicianName =
        (data['technicianName'] ?? '').toString().toLowerCase();
    final machineName = (data['machineName'] ?? '').toString().toLowerCase();
    final remarks = (data['remarks'] ?? '').toString().toLowerCase();
    return partName.contains(query) ||
        technicianName.contains(query) ||
        machineName.contains(query) ||
        remarks.contains(query);
  }

  Future<void> _updateRequestStatus(
    String requestId,
    String newStatus,
    String partName,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('spare_part_requests')
          .doc(requestId)
          .update({
            'status': newStatus,
            'updatedAt': FieldValue.serverTimestamp(),
            'updatedBy': 'admin',
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Request for "$partName" marked as ${newStatus.toUpperCase()}',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'fulfilled':
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'urgent':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spare Part Requests'),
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
                            'Filter by Status',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          RadioListTile<String>(
                            title: const Text('All'),
                            value: 'all',
                            groupValue: _filterStatus,
                            onChanged: (v) {
                              setState(() => _filterStatus = v!);
                              Navigator.pop(ctx);
                            },
                          ),
                          RadioListTile<String>(
                            title: const Text('Pending'),
                            value: 'pending',
                            groupValue: _filterStatus,
                            onChanged: (v) {
                              setState(() => _filterStatus = v!);
                              Navigator.pop(ctx);
                            },
                          ),
                          RadioListTile<String>(
                            title: const Text('Approved'),
                            value: 'approved',
                            groupValue: _filterStatus,
                            onChanged: (v) {
                              setState(() => _filterStatus = v!);
                              Navigator.pop(ctx);
                            },
                          ),
                          RadioListTile<String>(
                            title: const Text('Rejected'),
                            value: 'rejected',
                            groupValue: _filterStatus,
                            onChanged: (v) {
                              setState(() => _filterStatus = v!);
                              Navigator.pop(ctx);
                            },
                          ),
                          RadioListTile<String>(
                            title: const Text('Fulfilled'),
                            value: 'fulfilled',
                            groupValue: _filterStatus,
                            onChanged: (v) {
                              setState(() => _filterStatus = v!);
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
                hintText: 'Search by part name, technician, or machine...',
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
          if (_filterStatus != 'all')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Chip(
                    label: Text(_filterStatus.toUpperCase()),
                    onDeleted: () {
                      setState(() => _filterStatus = 'all');
                    },
                  ),
                ],
              ),
            ),
          // Requests list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getRequests(),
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
                          color: Colors.red.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error: ${snapshot.error}',
                          style: TextStyle(color: Colors.red.shade700),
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
                          Icons.inbox,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No requests found',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final allRequests = snapshot.data!.docs;
                final filteredRequests =
                    allRequests.where((doc) {
                      return _matchesSearch(doc.data() as Map<String, dynamic>);
                    }).toList();

                if (filteredRequests.isEmpty) {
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
                    setState(() {});
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredRequests.length,
                    itemBuilder: (context, index) {
                      final doc = filteredRequests[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final requestId = doc.id;
                      final partName = data['partName'] ?? 'Unknown Part';
                      final quantity = data['quantity'] ?? 1;
                      final priority = data['priority'] ?? 'medium';
                      final status = data['status'] ?? 'pending';
                      final technicianName =
                          data['technicianName'] ?? 'Unknown Technician';
                      final machineName = data['machineName'];
                      final remarks = data['remarks'] ?? '';
                      final requestedAt = data['requestedAt'];

                      String formattedDate = 'N/A';
                      if (requestedAt != null) {
                        try {
                          if (requestedAt.runtimeType.toString().contains(
                            'Timestamp',
                          )) {
                            formattedDate = DateFormat.yMMMd().add_jm().format(
                              requestedAt.toDate(),
                            );
                          }
                        } catch (_) {
                          formattedDate = requestedAt.toString();
                        }
                      }

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: _getPriorityColor(priority),
                            width: 2,
                          ),
                        ),
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: _getStatusColor(status),
                            child: Icon(
                              status == 'approved'
                                  ? Icons.check
                                  : status == 'rejected'
                                  ? Icons.close
                                  : status == 'fulfilled'
                                  ? Icons.done_all
                                  : Icons.pending,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            partName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Quantity: $quantity'),
                              Text('By: $technicianName'),
                              Text('Status: ${status.toUpperCase()}'),
                            ],
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getPriorityColor(priority),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              priority.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (machineName != null) ...[
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.precision_manufacturing,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text('Machine: $machineName'),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Row(
                                    children: [
                                      const Icon(Icons.access_time, size: 16),
                                      const SizedBox(width: 8),
                                      Text('Requested: $formattedDate'),
                                    ],
                                  ),
                                  if (remarks.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.note, size: 16),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text('Remarks: $remarks'),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  if (status == 'pending')
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            _updateRequestStatus(
                                              requestId,
                                              'approved',
                                              partName,
                                            );
                                          },
                                          icon: const Icon(Icons.check),
                                          label: const Text('Approve'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            _updateRequestStatus(
                                              requestId,
                                              'rejected',
                                              partName,
                                            );
                                          },
                                          icon: const Icon(Icons.close),
                                          label: const Text('Reject'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.red,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                      ],
                                    )
                                  else if (status == 'approved')
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        _updateRequestStatus(
                                          requestId,
                                          'fulfilled',
                                          partName,
                                        );
                                      },
                                      icon: const Icon(Icons.done_all),
                                      label: const Text('Mark as Fulfilled'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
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
