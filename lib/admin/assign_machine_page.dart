import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../provider/admin_provider.dart';

class AssignMachinePage extends StatefulWidget {
  const AssignMachinePage({super.key});

  @override
  State<AssignMachinePage> createState() => _AssignMachinePageState();
}

class _AssignMachinePageState extends State<AssignMachinePage> {
  String? _selectedMachineId;
  String? _selectedTechnicianId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final prov = context.read<AdminProvider>();
      await prov.loadMachines();
      if (!mounted) return;
      await prov.loadTechnicians();
      if (!mounted) return;
      await prov.loadAssignedMachines();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminProvider>();
    // Filter out machines that are already assigned
    final availableMachines =
        prov.machines.where((m) {
          final mid = (m['id'] ?? '').toString();
          return !prov.assignedMachines.any(
            (a) => (a['machineId'] ?? '').toString() == mid,
          );
        }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Assign Machine')),
      body:
          prov.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Machine'),
                    const SizedBox(height: 8),
                    if (prov.isLoading && availableMachines.isEmpty)
                      const SizedBox(
                        height: 48,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (availableMachines.isEmpty)
                      Row(
                        children: [
                          const Expanded(child: Text('No available machines.')),
                          TextButton(
                            onPressed: () => prov.loadMachines(),
                            child: const Text('Reload'),
                          ),
                        ],
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: _selectedMachineId,
                        isExpanded: true,
                        hint: const Text('Choose a machine'),
                        items:
                            availableMachines.map((m) {
                              final id = m['id'] ?? '';
                              final name = m['name'] ?? 'Unnamed';
                              return DropdownMenuItem<String>(
                                value: id.toString(),
                                child: Text(name),
                              );
                            }).toList(),
                        onChanged:
                            (v) => setState(() => _selectedMachineId = v),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Text('Select Technician'),
                    const SizedBox(height: 8),
                    if (prov.isLoading && prov.technicians.isEmpty)
                      const SizedBox(
                        height: 48,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (prov.technicians.isEmpty)
                      Row(
                        children: [
                          const Expanded(
                            child: Text('No technicians available.'),
                          ),
                          TextButton(
                            onPressed: () => prov.loadTechnicians(),
                            child: const Text('Reload'),
                          ),
                        ],
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: _selectedTechnicianId,
                        isExpanded: true,
                        hint: const Text('Choose a technician'),
                        items:
                            prov.technicians.map((t) {
                              final id = t['id'] ?? '';
                              final name = t['name'] ?? 'Unnamed';
                              return DropdownMenuItem<String>(
                                value: id.toString(),
                                child: Text(name),
                              );
                            }).toList(),
                        onChanged:
                            (v) => setState(() => _selectedTechnicianId = v),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed:
                          (_selectedMachineId == null ||
                                  _selectedTechnicianId == null ||
                                  prov.isLoading)
                              ? null
                              : () async {
                                try {
                                  // find selected machine/tech robustly as strings
                                  final machine = prov.machines.firstWhere(
                                    (m) =>
                                        (m['id'] ?? '').toString() ==
                                        _selectedMachineId,
                                  );
                                  final tech = prov.technicians.firstWhere(
                                    (t) =>
                                        (t['id'] ?? '').toString() ==
                                        _selectedTechnicianId,
                                  );

                                  await prov.assignMachine(
                                    machineId: _selectedMachineId!,
                                    machineName: machine['name'] ?? '',
                                    technicianId: _selectedTechnicianId!,
                                    technicianName: tech['name'] ?? '',
                                  );

                                  // reload assigned list and available machines
                                  await prov.loadAssignedMachines();
                                  await prov.loadMachines();

                                  if (prov.error == null && context.mounted) {
                                    setState(() {
                                      // clear selection so user can assign another
                                      _selectedMachineId = null;
                                      _selectedTechnicianId = null;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Machine assigned'),
                                      ),
                                    );
                                  } else if (prov.error != null &&
                                      context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error: ${prov.error}'),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Error: $e')),
                                    );
                                  }
                                }
                              },
                      icon: const Icon(Icons.assignment_ind),
                      label: const Text('Assign'),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Assigned Machines',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child:
                          prov.assignedMachines.isEmpty
                              ? const Center(
                                child: Text('No assigned machines yet'),
                              )
                              : ListView.builder(
                                itemCount: prov.assignedMachines.length,
                                itemBuilder: (context, index) {
                                  final a = prov.assignedMachines[index];
                                  final mName =
                                      a['machineName'] ?? 'Unknown Machine';
                                  final tName =
                                      a['technicianName'] ?? 'Unknown Tech';
                                  final assignmentId = a['id'] ?? '';
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: ListTile(
                                      leading: const Icon(Icons.assignment),
                                      title: Text(mName),
                                      subtitle: Text('Assigned to: $tName'),
                                      trailing: IconButton(
                                        icon: const Icon(Icons.delete_outline),
                                        color: Colors.red,
                                        onPressed: () async {
                                          final confirmed = await showDialog<
                                            bool
                                          >(
                                            context: context,
                                            builder:
                                                (ctx) => AlertDialog(
                                                  title: const Text(
                                                    'Unassign Machine',
                                                  ),
                                                  content: Text(
                                                    'Are you sure you want to unassign "$mName" from $tName?',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            ctx,
                                                            false,
                                                          ),
                                                      child: const Text(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                    ElevatedButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            ctx,
                                                            true,
                                                          ),
                                                      style:
                                                          ElevatedButton.styleFrom(
                                                            backgroundColor:
                                                                Colors.red,
                                                          ),
                                                      child: const Text(
                                                        'Unassign',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          if (confirmed == true && mounted) {
                                            await prov.unassignMachine(
                                              assignmentId,
                                            );
                                            await prov.loadAssignedMachines();
                                            if (mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Machine unassigned',
                                                  ),
                                                ),
                                              );
                                            }
                                          }
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
    );
  }
}
