import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../provider/admin_provider.dart';
import '../technician/detailed.dart';

class ManageMachinesPage extends StatefulWidget {
  const ManageMachinesPage({super.key});

  @override
  State<ManageMachinesPage> createState() => _ManageMachinesPageState();
}

class _ManageMachinesPageState extends State<ManageMachinesPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final prov = context.read<AdminProvider>();
      await prov.loadMachines();
      if (!mounted) return;
      await prov.loadAssignedMachines();
    });
  }

  List<Map<String, dynamic>> _filterMachines(
    List<Map<String, dynamic>> machines,
  ) {
    if (_searchQuery.isEmpty) return machines;
    final query = _searchQuery.toLowerCase();
    return machines.where((m) {
      final name = (m['name'] ?? '').toString().toLowerCase();
      final type = (m['type'] ?? '').toString().toLowerCase();
      final status = (m['status'] ?? '').toString().toLowerCase();
      return name.contains(query) ||
          type.contains(query) ||
          status.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Machines'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await admin.loadMachines();
              await admin.loadAssignedMachines();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMachineDialog(admin),
        label: const Text('Add Machine'),
        icon: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search machines by name, type, or status...',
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
          // Machine list
          Expanded(
            child:
                admin.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : admin.machines.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.settings_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No machines available.',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () => _showAddMachineDialog(admin),
                            icon: const Icon(Icons.add),
                            label: const Text('Add First Machine'),
                          ),
                        ],
                      ),
                    )
                    : _filterMachines(admin.machines).isEmpty
                    ? Center(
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
                            'No machines found for "$_searchQuery"',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _filterMachines(admin.machines).length,
                      itemBuilder: (context, index) {
                        final machine = _filterMachines(admin.machines)[index];
                        final name = machine['name'] ?? 'Unnamed';
                        final status = machine['status'] ?? 'unknown';
                        final assignment = admin.assignedMachines.firstWhere(
                          (a) => a['machineId'] == machine['id'],
                          orElse: () => {},
                        );
                        final assigned =
                            assignment.isEmpty
                                ? 'Not Assigned'
                                : (assignment['technicianName'] ?? 'Unknown');

                        // compute overdue and due soon badges
                        final nm =
                            machine['nextMaintenanceDate'] ??
                            machine['nextMaintenance'];
                        bool isOverdue = false;
                        bool isDueSoon = false;
                        String nextMaintenanceText = 'Not Scheduled';
                        try {
                          if (nm != null) {
                            DateTime? dt;
                            if (nm.runtimeType.toString().contains(
                              'Timestamp',
                            )) {
                              dt = nm.toDate();
                            } else if (nm is String) {
                              dt = DateTime.tryParse(nm);
                            }
                            if (dt != null) {
                              final now = DateTime.now();
                              nextMaintenanceText =
                                  'Next Maintenance: ${DateFormat('dd MMM, yyyy').format(dt)}';
                              if (dt.isBefore(now)) {
                                isOverdue = true;
                              } else {
                                final daysUntil = dt.difference(now).inDays;
                                isDueSoon = daysUntil <= 2;
                                if (daysUntil <= 2) {
                                  nextMaintenanceText +=
                                      ' (${daysUntil} day${daysUntil == 1 ? '' : 's'} left)';
                                }
                              }
                            }
                          }
                        } catch (_) {}

                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            onTap: () async {
                              // Load spare parts and logs for this machine before navigating
                              final admin = context.read<AdminProvider>();
                              // Fire and forget; the detailed page will refresh itself
                              admin.loadSparePartsForMachine(machine['id']);
                              admin.loadLogs();

                              if (!mounted) return;
                              // Navigate to machine details page
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) =>
                                          DetailedMachinePage(machine: machine),
                                ),
                              );
                            },
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Status: $status'),
                                Text('Technician: $assigned'),
                                const SizedBox(height: 4),
                                Text(
                                  nextMaintenanceText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        isOverdue
                                            ? Colors.red.shade700
                                            : isDueSoon
                                            ? Colors.orange.shade700
                                            : Colors.blue.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            isThreeLine: false,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isOverdue)
                                  Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade600,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'OVERDUE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  )
                                else if (isDueSoon)
                                  Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.orange,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'DUE SOON',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      _editMachineDialog(
                                        context,
                                        admin,
                                        machine,
                                      );
                                    } else if (value == 'delete') {
                                      _deleteMachineWithConfirmation(
                                        context,
                                        admin,
                                        machine['id'],
                                        machine['name'] ?? 'Unknown',
                                      );
                                    }
                                  },
                                  itemBuilder:
                                      (context) => [
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete'),
                                        ),
                                      ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _editMachineDialog(
    BuildContext context,
    AdminProvider provider,
    Map machine,
  ) async {
    final nameController = TextEditingController(text: machine['name']);
    final statusController = TextEditingController(text: machine['status']);
    await showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Edit Machine'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Machine Name'),
                ),
                TextField(
                  controller: statusController,
                  decoration: const InputDecoration(labelText: 'Status'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  await provider.updateMachine(machine['id'], {
                    'name': nameController.text.trim(),
                    'status': statusController.text.trim(),
                  });
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          ),
    );
  }

  Future<void> _deleteMachineWithConfirmation(
    BuildContext context,
    AdminProvider provider,
    String id,
    String machineName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Delete Machine'),
            content: Text(
              'Are you sure you want to delete "$machineName"?\n\nThis action cannot be undone and will remove all associated data.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirmed == true && mounted) {
      await provider.deleteMachine(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Machine "$machineName" deleted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _showAddMachineDialog(AdminProvider admin) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final typeController = TextEditingController();
    String status = 'onTime';
    DateTime dueDate = DateTime.now().add(const Duration(days: 30));

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Add Machine'),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Machine Name',
                        ),
                        validator:
                            (v) =>
                                (v == null || v.isEmpty)
                                    ? 'Enter machine name'
                                    : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: typeController,
                        decoration: const InputDecoration(
                          labelText: 'Machine Type',
                        ),
                        validator:
                            (v) =>
                                (v == null || v.isEmpty)
                                    ? 'Enter machine type'
                                    : null,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const [
                          DropdownMenuItem(
                            value: 'onTime',
                            child: Text('On Time'),
                          ),
                          DropdownMenuItem(
                            value: 'dueSoon',
                            child: Text('Due Soon'),
                          ),
                          DropdownMenuItem(
                            value: 'overdue',
                            child: Text('Overdue'),
                          ),
                        ],
                        onChanged: (v) => setState(() => status = v!),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dueDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) setState(() => dueDate = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Due Date',
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${dueDate.year}-${dueDate.month.toString().padLeft(2, '0')}-${dueDate.day.toString().padLeft(2, '0')}',
                              ),
                              const Icon(Icons.calendar_today_outlined),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed:
                      admin.isLoading
                          ? null
                          : () async {
                            if (!_formKey.currentState!.validate()) return;
                            await admin.addMachine(
                              name: nameController.text.trim(),
                              type: typeController.text.trim(),
                              status: status,
                              dueDate: dueDate,
                            );
                            await admin.loadMachines();
                            if (!mounted) return;
                            if (admin.error == null) {
                              await admin.loadMachines();
                              if (!mounted) return;
                              await admin.loadAssignedMachines();
                              if (!mounted) return;
                              Navigator.of(context).pop();
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Machine added'),
                                  ),
                                );
                              });
                            } else if (admin.error != null) {
                              // close dialog then show error
                              if (!mounted) return;
                              Navigator.of(context).pop();
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error: ${admin.error}'),
                                  ),
                                );
                              });
                            }
                          },
                  icon: const Icon(Icons.save),
                  label:
                      admin.isLoading
                          ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
