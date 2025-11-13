import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'detailed.dart';
import 'add_daily_reading_page.dart';
import 'request_spare_parts_page.dart';
import '../provider/machine_provider.dart';
import '../theme_provider.dart';

class TechnicianHomePage extends StatelessWidget {
  const TechnicianHomePage({super.key});

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'ontime':
        return Colors.green;
      case 'duesoon':
        return Colors.amber;
      case 'overdue':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _machineSubtitle(
    String status,
    DateTime? nextMaintenance,
    String? due,
  ) {
    // overdue highlight
    if (status.toLowerCase() == 'overdue') {
      if (nextMaintenance != null) {
        return '⚠️ Overdue - Next Maintenance: ${DateFormat('dd MMM, yyyy').format(nextMaintenance)}';
      }
      return '⚠️ Overdue';
    }

    // Show next maintenance date if available
    if (nextMaintenance != null) {
      final daysUntil = nextMaintenance.difference(DateTime.now()).inDays;
      if (daysUntil <= 2 && daysUntil >= 0) {
        return 'Next Maintenance: ${DateFormat('dd MMM, yyyy').format(nextMaintenance)} (${daysUntil} day${daysUntil == 1 ? '' : 's'} left)';
      }
      return 'Next Maintenance: ${DateFormat('dd MMM, yyyy').format(nextMaintenance)}';
    }

    // Fallback to parsing due date string
    if (due == null || due.isEmpty) return 'Next Maintenance: N/A';

    // try parse Firestore Timestamp style: 'Timestamp(seconds=..., nanoseconds=...)'
    final secondsMatch = RegExp(r'seconds\s*=\s*(\d+)').firstMatch(due);
    if (secondsMatch != null) {
      final seconds = int.tryParse(secondsMatch.group(1) ?? '0') ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      return 'Next Maintenance: ${DateFormat('dd MMM, yyyy').format(dt)}';
    }

    // try ISO parse
    final dt = DateTime.tryParse(due);
    if (dt != null)
      return 'Next Maintenance: ${DateFormat('dd MMM, yyyy').format(dt)}';

    // fallback
    return 'Next Maintenance: $due';
  }

  @override
  Widget build(BuildContext context) {
    final machineProvider = Provider.of<MachineProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    // debug uid removed to avoid noisy logs

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        leading:
            Navigator.canPop(context)
                ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                )
                : IconButton(
                  icon: const Icon(Icons.history),
                  tooltip: 'Maintenance History',
                  onPressed: () => Navigator.pushNamed(context, '/history'),
                ),
        title: const Text('My Machines'),
        actions: [
          // 🌗 Theme Toggle Button
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(
              isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () => themeProvider.toggle(),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_outlined),
            onPressed: () async {
              final auth = FirebaseAuth.instance;
              await auth.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => machineProvider.loadMachines(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Stats Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatCard(
                    title: "Assigned Machines",
                    value: machineProvider.machines.length.toString(),
                    color: Colors.blueGrey,
                    context: context,
                  ),
                  _buildStatCard(
                    title: "Due Soon",
                    value:
                        machineProvider.machines
                            .where(
                              (m) =>
                                  m.status.toLowerCase() == 'duesoon' ||
                                  m.status.toLowerCase() == 'overdue',
                            )
                            .length
                            .toString(),
                    color: Colors.orange,
                    context: context,
                  ),
                  _buildStatCard(
                    title: "Overdue",
                    value:
                        machineProvider.machines
                            .where((m) => m.overdue)
                            .length
                            .toString(),
                    color: Colors.red,
                    context: context,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Machine List
              Expanded(
                child:
                    machineProvider.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : machineProvider.machines.isEmpty
                        ? const Center(
                          child: Text(
                            "No machines assigned yet.",
                            style: TextStyle(fontSize: 16),
                          ),
                        )
                        : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: machineProvider.machines.length,
                          itemBuilder: (context, index) {
                            final machine = machineProvider.machines[index];
                            final isOverdue =
                                machine.overdue ||
                                machine.status.toLowerCase() == 'overdue';
                            // Check if due soon (within 2 days)
                            final isDueSoon =
                                machine.nextMaintenance != null &&
                                !isOverdue &&
                                machine.nextMaintenance!
                                        .difference(DateTime.now())
                                        .inDays <=
                                    2;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(vertical: 8.0),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color:
                                    isOverdue
                                        ? (isDark
                                            ? Colors.red.shade900.withOpacity(
                                              0.3,
                                            )
                                            : Colors.red.shade50)
                                        : (isDark
                                            ? Colors.grey.shade900
                                            : Colors.white),
                                border:
                                    isOverdue
                                        ? Border.all(
                                          color: Colors.red.shade300,
                                          width: 2,
                                        )
                                        : null,
                                boxShadow: [
                                  if (!isDark)
                                    BoxShadow(
                                      color:
                                          isOverdue
                                              ? Colors.red.shade200
                                              : Colors.grey.shade300,
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                ],
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                leading:
                                    isOverdue
                                        ? Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade100,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.warning,
                                            color: Colors.red,
                                            size: 24,
                                          ),
                                        )
                                        : null,
                                title: Text(
                                  machine.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                    color:
                                        isOverdue ? Colors.red.shade900 : null,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _machineSubtitle(
                                        machine.status,
                                        machine.nextMaintenance,
                                        machine.dueDate,
                                      ),
                                    ),
                                    if (isOverdue)
                                      Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Text(
                                          'OVERDUE - Action Required',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      )
                                    else if (isDueSoon)
                                      Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.orange,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Text(
                                          'DUE SOON',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                onTap: () {
                                  // build a simple map to pass to the detailed page
                                  final machineMap = {
                                    'id': machine.id,
                                    'name': machine.name,
                                    'status': machine.status,
                                    'dueDate': machine.dueDate,
                                    'nextMaintenanceDate':
                                        machine.nextMaintenance,
                                    'nextMaintenance': machine.nextMaintenance,
                                  };
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) => DetailedMachinePage(
                                            machine: machineMap,
                                          ),
                                    ),
                                  );
                                },
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isOverdue)
                                      Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Text(
                                          'OVERDUE',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      )
                                    else if (isDueSoon)
                                      Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.orange,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Text(
                                          'DUE SOON',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    CircleAvatar(
                                      radius: 6,
                                      backgroundColor: _statusColor(
                                        machine.status,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
              ),

              // Bottom Buttons
              Padding(
                padding: const EdgeInsets.only(top: 8.0, bottom: 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.add),
                            label: const Text(
                              'Add Maintenance Log',
                              style: TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pushNamed(context, '/addLog');
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.speed),
                            label: const Text(
                              'Add Daily Reading',
                              style: TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade700,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed:
                                machineProvider.machines.isEmpty
                                    ? null
                                    : () {
                                      _showMachineSelectorForDailyReading(
                                        context,
                                        machineProvider,
                                      );
                                    },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RequestSparePartsPage(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.shopping_cart),
                            label: const Text('Request Spare Parts'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FloatingActionButton(
                          onPressed: () {
                            // TODO: Add QR Scanner Page
                          },
                          backgroundColor: theme.colorScheme.primary,
                          child: const Icon(Icons.qr_code, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required Color color,
    required BuildContext context,
  }) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMachineSelectorForDailyReading(
    BuildContext context,
    MachineProvider machineProvider,
  ) {
    if (machineProvider.machines.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No machines assigned')));
      return;
    }

    showModalBottomSheet(
      context: context,
      builder:
          (ctx) => Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select Machine for Daily Reading',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                ...machineProvider.machines.map((machine) {
                  return ListTile(
                    title: Text(machine.name),
                    subtitle: Text('Status: ${machine.status}'),
                    trailing:
                        machine.overdue
                            ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'OVERDUE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                            : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => AddDailyReadingPage(
                                machineId: machine.id,
                                machineName: machine.name,
                              ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ],
            ),
          ),
    );
  }
}
