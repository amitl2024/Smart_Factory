import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../provider/maintenance_provider.dart';
import '../provider/machine_provider.dart';

class AddDailyReadingPage extends StatefulWidget {
  final String machineId;
  final String machineName;

  const AddDailyReadingPage({
    Key? key,
    required this.machineId,
    required this.machineName,
  }) : super(key: key);

  @override
  State<AddDailyReadingPage> createState() => _AddDailyReadingPageState();
}

class _AddDailyReadingPageState extends State<AddDailyReadingPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _readingController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();
  final TextEditingController _partsController = TextEditingController();
  final TextEditingController _costController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _readingController.dispose();
    _unitController.dispose();
    _partsController.dispose();
    _costController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final readingValue = double.tryParse(_readingController.text.trim());
    if (readingValue == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid reading value')),
      );
      return;
    }

    final readingUnit = _unitController.text.trim();
    final parts = _partsController.text.trim();
    // parse comma-separated parts into a list
    final spareParts =
        parts.isEmpty
            ? <String>[]
            : parts
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
    final cost = double.tryParse(_costController.text.trim()) ?? 0.0;
    final remarks = _remarksController.text.trim();

    final prov = Provider.of<MaintenanceProvider>(context, listen: false);
    final machineProv = Provider.of<MachineProvider>(context, listen: false);

    await prov.addDailyReading(
      machineId: widget.machineId,
      machineName: widget.machineName,
      date: _date,
      readingValue: readingValue,
      readingUnit: readingUnit.isEmpty ? null : readingUnit,
      partsReplaced: parts.isEmpty ? null : parts,
      spareParts: spareParts,
      cost: cost == 0.0 ? null : cost,
      remarks: remarks.isEmpty ? null : remarks,
    );

    if (!mounted) return;

    if (prov.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: ${prov.error}')));
      return;
    }

    // Reload machines to reflect updated nextMaintenanceDate if maintenance was performed
    await machineProv.loadMachines();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Daily reading saved. Next maintenance date updated if applicable.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<MaintenanceProvider, bool>(
      (p) => p.isLoading,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Add Daily Reading')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Text(
                'Machine: ${widget.machineName}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _readingController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Reading value'),
                validator:
                    (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _unitController,
                decoration: const InputDecoration(
                  labelText: 'Unit (e.g. RPM, °C, L) - optional',
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _partsController,
                decoration: const InputDecoration(
                  labelText: 'Parts replaced - optional',
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _costController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Cost - optional'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _remarksController,
                decoration: const InputDecoration(
                  labelText: 'Remarks - optional',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Date: ${_date.toLocal().toString().split(' ').first}',
                    ),
                  ),
                  TextButton(onPressed: _pickDate, child: const Text('Change')),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: isLoading ? null : _submit,
                child:
                    isLoading
                        ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
