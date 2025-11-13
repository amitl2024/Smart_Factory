import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/validators.dart';

class RequestSparePartsPage extends StatefulWidget {
  const RequestSparePartsPage({super.key});

  @override
  State<RequestSparePartsPage> createState() => _RequestSparePartsPageState();
}

class _RequestSparePartsPageState extends State<RequestSparePartsPage> {
  final _formKey = GlobalKey<FormState>();
  final _partNameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _machineIdController = TextEditingController();
  final _machineNameController = TextEditingController();
  final _priorityController = TextEditingController();
  final _remarksController = TextEditingController();

  String _priority = 'medium'; // low, medium, high, urgent
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _partNameController.dispose();
    _quantityController.dispose();
    _machineIdController.dispose();
    _machineNameController.dispose();
    _priorityController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw Exception('User not authenticated');
      }

      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final technicianName = userDoc.data()?['name'] ?? 'Unknown Technician';

      await FirebaseFirestore.instance.collection('spare_part_requests').add({
        'partName': _partNameController.text.trim(),
        'quantity': int.tryParse(_quantityController.text.trim()) ?? 1,
        'machineId':
            _machineIdController.text.trim().isEmpty
                ? null
                : _machineIdController.text.trim(),
        'machineName':
            _machineNameController.text.trim().isEmpty
                ? null
                : _machineNameController.text.trim(),
        'priority': _priority,
        'remarks': _remarksController.text.trim(),
        'technicianId': uid,
        'technicianName': technicianName,
        'status': 'pending', // pending, approved, rejected, fulfilled
        'requestedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Spare part request submitted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        // Clear form
        _partNameController.clear();
        _quantityController.clear();
        _machineIdController.clear();
        _machineNameController.clear();
        _remarksController.clear();
        setState(() => _priority = 'medium');
      }
    } catch (e) {
      setState(() => _error = e.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
      case 'low':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Spare Parts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'View My Requests',
            onPressed: () {
              // Navigate to request history
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MySparePartRequestsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info Card
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Request spare parts when stock is low or unavailable',
                          style: TextStyle(color: Colors.blue.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Part Name
              TextFormField(
                controller: _partNameController,
                decoration: const InputDecoration(
                  labelText: 'Part Name *',
                  hintText: 'e.g., Bearing, Belt, Filter',
                  prefixIcon: Icon(Icons.build),
                ),
                textInputAction: TextInputAction.next,
                validator:
                    (v) => Validators.required(v, fieldName: 'Part Name'),
              ),
              const SizedBox(height: 16),

              // Quantity
              TextFormField(
                controller: _quantityController,
                decoration: const InputDecoration(
                  labelText: 'Quantity *',
                  hintText: 'Number of parts needed',
                  prefixIcon: Icon(Icons.numbers),
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator:
                    (v) => Validators.positiveNumber(v, fieldName: 'Quantity'),
              ),
              const SizedBox(height: 16),

              // Machine (Optional)
              TextFormField(
                controller: _machineNameController,
                decoration: const InputDecoration(
                  labelText: 'Machine Name (Optional)',
                  hintText: 'Which machine needs this part?',
                  prefixIcon: Icon(Icons.precision_manufacturing),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _machineIdController,
                decoration: const InputDecoration(
                  labelText: 'Machine ID (Optional)',
                  hintText: 'Machine identifier',
                  prefixIcon: Icon(Icons.tag),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),

              // Priority
              DropdownButtonFormField<String>(
                value: _priority,
                decoration: const InputDecoration(
                  labelText: 'Priority *',
                  prefixIcon: Icon(Icons.priority_high),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'low',
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_downward,
                          size: 16,
                          color: Colors.grey,
                        ),
                        SizedBox(width: 8),
                        Text('Low'),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'medium',
                    child: Row(
                      children: [
                        Icon(Icons.remove, size: 16, color: Colors.blue),
                        SizedBox(width: 8),
                        Text('Medium'),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'high',
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_upward,
                          size: 16,
                          color: Colors.orange,
                        ),
                        SizedBox(width: 8),
                        Text('High'),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'urgent',
                    child: Row(
                      children: [
                        Icon(Icons.warning, size: 16, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Urgent'),
                      ],
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _priority = v!),
              ),
              const SizedBox(height: 16),

              // Remarks
              TextFormField(
                controller: _remarksController,
                decoration: const InputDecoration(
                  labelText: 'Remarks (Optional)',
                  hintText: 'Additional information about the request',
                  prefixIcon: Icon(Icons.note),
                ),
                maxLines: 3,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 24),

              // Priority Indicator
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getPriorityColor(_priority).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _getPriorityColor(_priority),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _priority == 'urgent'
                          ? Icons.warning
                          : _priority == 'high'
                          ? Icons.arrow_upward
                          : _priority == 'medium'
                          ? Icons.remove
                          : Icons.arrow_downward,
                      color: _getPriorityColor(_priority),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Priority: ${_priority.toUpperCase()}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _getPriorityColor(_priority),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Error message
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.red.shade900),
                  ),
                ),
              const SizedBox(height: 16),

              // Submit Button
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitRequest,
                icon:
                    _isLoading
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.send),
                label: Text(_isLoading ? 'Submitting...' : 'Submit Request'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Page to view technician's own requests
class MySparePartRequestsPage extends StatelessWidget {
  const MySparePartRequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Not authenticated')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Spare Part Requests')),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('spare_part_requests')
                .where('technicianId', isEqualTo: uid)
                .orderBy('requestedAt', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'No requests yet',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          final requests = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final data = requests[index].data() as Map<String, dynamic>;
              final status = data['status'] ?? 'pending';
              final priority = data['priority'] ?? 'medium';

              Color getStatusColor(String status) {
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

              Color getPriorityColor(String priority) {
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

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: getStatusColor(status),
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
                    data['partName'] ?? 'Unknown Part',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Quantity: ${data['quantity'] ?? 1}'),
                      if (data['machineName'] != null)
                        Text('Machine: ${data['machineName']}'),
                      Text('Status: ${status.toUpperCase()}'),
                    ],
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: getPriorityColor(priority),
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
                ),
              );
            },
          );
        },
      ),
    );
  }
}
