import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../provider/admin_provider.dart';

class AddMachinePage extends StatefulWidget {
  const AddMachinePage({super.key});

  @override
  State<AddMachinePage> createState() => _AddMachinePageState();
}

class _AddMachinePageState extends State<AddMachinePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _typeController = TextEditingController();
  final _intervalController = TextEditingController(text: '30');
  String _status = 'onTime';
  DateTime _dueDate = DateTime.now().add(const Duration(days: 30));
  String? _selectedTechnicianId;

  @override
  void initState() {
    super.initState();
    // ✅ Load technicians after widget builds
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminProvider>().loadTechnicians();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _submit(AdminProvider provider) async {
    if (!_formKey.currentState!.validate()) return;

    final intervalDays =
        _intervalController.text.trim().isEmpty
            ? null
            : int.tryParse(_intervalController.text.trim());

    await provider.addMachine(
      name: _nameController.text,
      type: _typeController.text,
      status: _status,
      dueDate: _dueDate,
      maintenanceIntervalDays: intervalDays,
      assignedTechnicianId: _selectedTechnicianId,
    );

    if (provider.error == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Machine added successfully')),
      );
      Navigator.pop(context);
    } else if (provider.error != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ ${provider.error}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Machine')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // ✅ Machine Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Machine Name'),
                validator:
                    (v) =>
                        (v == null || v.isEmpty) ? 'Enter machine name' : null,
              ),
              const SizedBox(height: 12),

              // ✅ Machine Type
              TextFormField(
                controller: _typeController,
                decoration: const InputDecoration(labelText: 'Machine Type'),
                validator:
                    (v) =>
                        (v == null || v.isEmpty) ? 'Enter machine type' : null,
              ),
              const SizedBox(height: 12),

              // ✅ Status Dropdown
              DropdownButtonFormField<String>(
                value: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'onTime', child: Text('On Time')),
                  DropdownMenuItem(value: 'dueSoon', child: Text('Due Soon')),
                  DropdownMenuItem(value: 'overdue', child: Text('Overdue')),
                ],
                onChanged: (v) => setState(() => _status = v!),
              ),
              const SizedBox(height: 12),

              // ✅ Due Date Picker
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Due Date'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat('yyyy-MM-dd').format(_dueDate)),
                      const Icon(Icons.calendar_today_outlined),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ✅ Maintenance Interval (days)
              TextFormField(
                controller: _intervalController,
                decoration: const InputDecoration(
                  labelText: 'Maintenance Interval (days)',
                  hintText: 'Default: 30 days',
                  helperText: 'Days between maintenance cycles',
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return null; // Optional
                  final days = int.tryParse(v);
                  if (days == null || days <= 0) {
                    return 'Enter a valid number of days';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // ✅ Technician Dropdown (reactive)
              Builder(
                builder: (_) {
                  if (admin.isLoading && admin.technicians.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12.0),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  if (admin.error != null) {
                    return Text(
                      'Error: ${admin.error}',
                      style: TextStyle(color: theme.colorScheme.error),
                    );
                  }
                  if (admin.technicians.isEmpty) {
                    return const Text('⚠️ No technicians available.');
                  }

                  return DropdownButtonFormField<String>(
                    value: _selectedTechnicianId,
                    decoration: const InputDecoration(
                      labelText: 'Assign Technician',
                    ),
                    items:
                        admin.technicians.map((tech) {
                          final name = tech['name'] ?? 'Unnamed';
                          final id = tech['id'] ?? '';
                          return DropdownMenuItem<String>(
                            value: id,
                            child: Text(name),
                          );
                        }).toList(),
                    onChanged: (v) => setState(() => _selectedTechnicianId = v),
                  );
                },
              ),

              const SizedBox(height: 24),

              // ✅ Submit Button
              ElevatedButton.icon(
                onPressed: admin.isLoading ? null : () => _submit(admin),
                icon: const Icon(Icons.save),
                label:
                    admin.isLoading
                        ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Text('Save Machine'),
              ),

              // ✅ Error message
              if (admin.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    admin.error!,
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
