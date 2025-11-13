import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../provider/machine_provider.dart';
import '../provider/maintenance_provider.dart';

class AddMaintenanceLogPage extends StatefulWidget {
  const AddMaintenanceLogPage({super.key});

  @override
  State<AddMaintenanceLogPage> createState() => _AddMaintenanceLogPageState();
}

class _AddMaintenanceLogPageState extends State<AddMaintenanceLogPage> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();
  final _partsController = TextEditingController();
  final _costController = TextEditingController();
  final _remarksController = TextEditingController();
  String? _selectedMachineId;
  String? _selectedMachineName;

  @override
  void dispose() {
    _partsController.dispose();
    _costController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    final maintenance = context.read<MaintenanceProvider>();
    final machineProv = context.read<MachineProvider>();

    if (!_formKey.currentState!.validate()) return;
    if (_selectedMachineId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a machine')));
      return;
    }

    await maintenance.addMaintenanceLog(
      machineId: _selectedMachineId!,
      machineName: _selectedMachineName!,
      date: _selectedDate,
      partsReplaced: _partsController.text.trim(),
      cost: double.tryParse(_costController.text.trim()) ?? 0.0,
      remarks: _remarksController.text.trim(),
    );

    if (maintenance.error == null && mounted) {
      // Reload machines to reflect updated nextMaintenanceDate
      await machineProv.loadMachines();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Maintenance log added successfully. Next maintenance date updated.',
          ),
        ),
      );
      Navigator.pop(context);
    } else if (maintenance.error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${maintenance.error}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maintenance = context.watch<MaintenanceProvider>();
    final machines = context.watch<MachineProvider>().machines;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Maintenance Log')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Machine'),
                items:
                    machines.map((m) {
                      return DropdownMenuItem(value: m.id, child: Text(m.name));
                    }).toList(),
                onChanged: (v) {
                  final sel = machines.firstWhere((m) => m.id == v);
                  setState(() {
                    _selectedMachineId = sel.id;
                    _selectedMachineName = sel.name;
                  });
                },
                validator: (v) => v == null ? 'Select a machine' : null,
              ),
              const SizedBox(height: 12),

              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat.yMMMd().format(_selectedDate)),
                      const Icon(Icons.calendar_today_outlined),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _partsController,
                decoration: const InputDecoration(
                  labelText: 'Parts Replaced',
                  hintText:
                      'Enter parts separated by commas (e.g., Filter, Oil, Belt)',
                  helperText:
                      'Multiple parts can be entered separated by commas',
                ),
                validator:
                    (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _costController,
                decoration: const InputDecoration(
                  labelText: 'Total Cost (₹)',
                  hintText: 'Enter total maintenance cost',
                  helperText:
                      'Cost will be distributed evenly across all parts',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _remarksController,
                decoration: const InputDecoration(labelText: 'Remarks'),
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: maintenance.isLoading ? null : _submit,
                icon: const Icon(Icons.save),
                label:
                    maintenance.isLoading
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Text('Save Log'),
              ),
              if (maintenance.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    maintenance.error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
