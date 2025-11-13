import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:printing/printing.dart';
import '../provider/admin_provider.dart';
import '../utils/pdf_report.dart';
import 'add_daily_reading_page.dart';

class DetailedMachinePage extends StatefulWidget {
  final Map<String, dynamic> machine;
  const DetailedMachinePage({super.key, required this.machine});

  @override
  State<DetailedMachinePage> createState() => _DetailedMachinePageState();
}

class _DetailedMachinePageState extends State<DetailedMachinePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _dateFmt = DateFormat('dd MMM, yyyy');
  late Map<String, dynamic> _machine;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _machine = Map<String, dynamic>.from(widget.machine);
    // load logs and spare parts (admin provider holds maintenance logs)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final admin = context.read<AdminProvider>();
      admin.loadLogs();
      final id = widget.machine['id'];
      if (id != null) {
        admin.loadSparePartsForMachine(id);
      }
      _refreshMachine();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshMachine() async {
    try {
      final id = widget.machine['id'];
      if (id == null) return;
      final snap =
          await FirebaseFirestore.instance.collection('machine').doc(id).get();
      if (snap.exists && mounted) {
        final data = snap.data() ?? {};
        setState(() {
          _machine.addAll(data);
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final machine = _machine;
    final prov = context.watch<AdminProvider>();
    final logs =
        prov.logs
            .where(
              (l) =>
                  (l['machineId'] ?? l['machine_id'] ?? l['machine']) ==
                  machine['id'],
            )
            .toList();

    final title = (machine['name'] ?? 'Machine Details').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: Builder(
          builder: (ctx) {
            final canPop = Navigator.of(ctx).canPop();
            if (canPop) {
              return IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(ctx).pop(),
              );
            }
            // if there's no back history show a safe history icon action
            return IconButton(
              icon: const Icon(Icons.history),
              onPressed: () {
                // try to navigate to a named history route; if not available show a message
                try {
                  Navigator.of(ctx).pushNamed('/history', arguments: machine);
                } catch (e) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('No history route configured'),
                    ),
                  );
                }
              },
            );
          },
        ),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, machine),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Material(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  labelColor: Theme.of(context).colorScheme.onSurface,
                  unselectedLabelColor: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                  indicator: UnderlineTabIndicator(
                    borderSide: BorderSide(
                      width: 3.0,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    insets: const EdgeInsets.symmetric(horizontal: 24.0),
                  ),
                  tabs: const [
                    Tab(text: 'Maintenance Logs'),
                    Tab(text: 'Spare Parts'),
                  ],
                ),
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildLogsTab(context, logs, prov.isLoading),
                  _buildSparePartsTab(context),
                ],
              ),
            ),

            _buildActionBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Map<String, dynamic> m) {
    final name = m['name'] ?? 'Unnamed Machine';
    final id = m['id'] ?? m['machineId'] ?? '';
    final location = m['location'] ?? m['locationName'] ?? 'Unknown';
    final assigned =
        m['assignedToName'] ??
        m['assignedTo'] ??
        m['assignedTechnician'] ??
        'Not Assigned';
    final lastMaint =
        m['lastMaintenance'] ?? m['last_maintenance'] ?? m['lastMaint'];
    final nextMaint =
        m['nextMaintenanceDate'] ??
        m['nextMaintenance'] ??
        m['next_maintenance'] ??
        m['nextMaint'];

    final lastText = _formatMaybeDate(lastMaint);
    final nextText = _formatMaybeDate(nextMaint);

    // Check if due soon (within 2 days)
    bool isDueSoon = false;
    bool isOverdue = false;
    try {
      if (nextMaint != null) {
        DateTime? dt;
        if (nextMaint.runtimeType.toString().contains('Timestamp')) {
          dt = nextMaint.toDate();
        } else if (nextMaint is String) {
          dt = DateTime.tryParse(nextMaint);
        } else if (nextMaint is DateTime) {
          dt = nextMaint;
        }
        if (dt != null) {
          final now = DateTime.now();
          if (dt.isBefore(now)) {
            isOverdue = true;
          } else {
            final daysUntil = dt.difference(now).inDays;
            isDueSoon = daysUntil <= 2;
          }
        }
      }
    } catch (_) {}

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Hero(
        tag: 'machine-card-${m['id'] ?? name}',
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary.withOpacity(0.95),
                  Colors.grey.shade800,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.precision_manufacturing,
                      size: 56,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Machine ID: $id',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Location: $location',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Assigned Technician: $assigned',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.calendar_today,
                                color: Colors.white70,
                                size: 14,
                              ),
                              SizedBox(width: 6),
                              // label provided below with value
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 20.0, top: 2),
                            child: Text(
                              'Last: $lastText',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 20.0, top: 2),
                            child: Text(
                              'Next: $nextText',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // status badge (wrapped to avoid RenderFlex overflow)
                if (isOverdue)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade600,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning, color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'OVERDUE',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (isDueSoon)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule, color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'DUE SOON',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade600,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check, color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'OK',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatMaybeDate(dynamic value) {
    try {
      if (value == null) return 'N/A';
      if (value is String) return value;
      if (value is DateTime) return _dateFmt.format(value);
      if (value is int) {
        return _dateFmt.format(DateTime.fromMillisecondsSinceEpoch(value));
      }
      // Firestore Timestamp has toDate(); check at runtime
      if (value.runtimeType.toString().contains('Timestamp')) {
        final dt = DateTime.parse(value.toDate().toString());
        return _dateFmt.format(dt);
      }
    } catch (_) {}
    return value.toString();
  }

  Widget _buildLogsTab(
    BuildContext context,
    List<Map<String, dynamic>> logs,
    bool loading,
  ) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (logs.isEmpty) return const Center(child: Text('No maintenance logs.'));

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: ListView.builder(
        itemCount: logs.length,
        itemBuilder: (context, i) {
          final log = logs[i];
          final date = log['createdAt'] ?? log['date'] ?? log['timestamp'];
          final cost = log['cost'] ?? log['amount'] ?? '';

          // Parse date for display
          DateTime? logDate;
          try {
            final dateValue = log['date'] ?? log['createdAt'];
            if (dateValue != null) {
              if (dateValue.runtimeType.toString().contains('Timestamp')) {
                logDate = dateValue.toDate();
              } else if (dateValue is String) {
                logDate = DateTime.tryParse(dateValue);
              }
            }
          } catch (_) {}

          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 300 + (i * 50)),
            builder: (context, v, child) {
              return Opacity(
                opacity: v,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - v)),
                  child: child,
                ),
              );
            },
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                leading: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_month,
                      color: Colors.blue,
                      size: 24,
                    ),
                    if (logDate != null)
                      Text(
                        DateFormat('dd').format(logDate),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatMaybeDate(logDate ?? date),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    // Show type badge
                    if (log['type'] == 'daily_reading')
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Daily Reading',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Show spare parts - prioritize list format over string
                    if (log['spareParts'] != null &&
                        log['spareParts'] is List &&
                        (log['spareParts'] as List).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Row(
                          children: [
                            Icon(
                              Icons.inventory_2,
                              size: 14,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Parts Replaced: ${(log['spareParts'] as List).join(', ')}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (log['partsReplaced'] != null &&
                        log['partsReplaced'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Row(
                          children: [
                            Icon(
                              Icons.build,
                              size: 14,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Parts Replaced: ${log['partsReplaced']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Show remarks
                    if (log['remarks'] != null &&
                        log['remarks'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          log['remarks'].toString(),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                trailing:
                    cost != null && cost.toString().isNotEmpty
                        ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '\₹${(cost is num ? cost.toDouble() : double.tryParse(cost.toString()) ?? 0.0).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        )
                        : null,
                isThreeLine:
                    ((log['spareParts'] != null &&
                            log['spareParts'] is List &&
                            (log['spareParts'] as List).isNotEmpty) ||
                        (log['partsReplaced'] != null &&
                            log['partsReplaced'].toString().isNotEmpty)) &&
                    (log['remarks'] != null &&
                        log['remarks'].toString().isNotEmpty),
                onTap: () => _openLogDetails(context, log),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSparePartsTab(BuildContext context) {
    final prov = context.watch<AdminProvider>();
    final machineId = widget.machine['id'] ?? '';
    final parts = prov.sparePartsFor(machineId);
    if (prov.isLoading && parts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (parts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No spare parts history',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ],
        ),
      );
    }

    // Calculate total cost
    double totalCost = 0.0;
    for (final item in parts) {
      final cost = item['cost'];
      if (cost is num) {
        totalCost += cost.toDouble();
      } else if (cost is String) {
        totalCost += double.tryParse(cost) ?? 0.0;
      }
    }

    return Column(
      children: [
        // Summary Card
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text(
                    parts.length.toString(),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    'Total Parts',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(
                        context,
                      ).colorScheme.onPrimaryContainer.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
              Container(
                width: 1,
                height: 40,
                color: Theme.of(
                  context,
                ).colorScheme.onPrimaryContainer.withOpacity(0.3),
              ),
              Column(
                children: [
                  Text(
                    '\u20B9${totalCost.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    'Total Cost',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(
                        context,
                      ).colorScheme.onPrimaryContainer.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Parts List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            itemCount: parts.length,
            itemBuilder: (context, i) {
              final item = parts[i];
              final name = item['partName']?.toString() ?? 'Unknown Part';
              final date = item['date'];
              final source = item['source'] ?? 'maintenance';
              DateTime? dt;
              try {
                if (date != null &&
                    date.runtimeType.toString().contains('Timestamp')) {
                  dt = date.toDate();
                } else if (date is String) {
                  dt = DateTime.tryParse(date);
                } else if (date is DateTime) {
                  dt = date;
                }
              } catch (_) {}
              final cost = item['cost'];
              final costValue =
                  (cost is num)
                      ? cost.toDouble()
                      : (cost is String ? double.tryParse(cost) ?? 0.0 : 0.0);

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color:
                          source == 'daily_reading'
                              ? Colors.blue.shade100
                              : Colors.green.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      source == 'daily_reading'
                          ? Icons.speed
                          : Icons.build_circle_outlined,
                      color:
                          source == 'daily_reading'
                              ? Colors.blue.shade700
                              : Colors.green.shade700,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Replaced: ${dt != null ? _dateFmt.format(dt) : 'N/A'}',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      // Show source badge
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Row(
                          children: [
                            if (source == 'daily_reading')
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Daily Reading',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              )
                            else if (source == 'maintenance_log' ||
                                source == 'maintenance')
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Maintenance Log',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ),
                            // Show if multiple parts were replaced in same maintenance
                            if (item['totalCost'] != null &&
                                item['totalCost'] is num &&
                                item['totalCost'] > costValue)
                              Padding(
                                padding: const EdgeInsets.only(left: 4.0),
                                child: Text(
                                  '(Part of \u20B9${(item['totalCost'] as num).toStringAsFixed(2)} total)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade600,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  trailing:
                      costValue > 0
                          ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '\u20B9${costValue.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          )
                          : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openLogDetails(BuildContext context, Map<String, dynamic> log) {
    // use the same details view as admin logs but with nicer animation
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (ctx, anim, sec) {
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(
                CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
              ),
              child: _LogDetailsScreen(log: log),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                // generate and share PDF
                final prov = context.read<AdminProvider>();
                final logs =
                    prov.logs
                        .where(
                          (l) =>
                              (l['machineId'] ??
                                  l['machine_id'] ??
                                  l['machine']) ==
                              widget.machine['id'],
                        )
                        .toList();
                try {
                  final bytes = await generateMaintenancePdf(
                    widget.machine,
                    List<Map<String, dynamic>>.from(logs),
                  );
                  await Printing.sharePdf(
                    bytes: bytes,
                    filename: '${widget.machine['name'] ?? 'report'}.pdf',
                  );
                } catch (e) {
                  if (context.mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error generating PDF: $e')),
                    );
                }
              },
              icon: const Icon(Icons.description),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14.0),
                child: Text('Generate Report'),
              ),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: () {
              // open Add Daily Reading form
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder:
                      (_) => AddDailyReadingPage(
                        machineId: widget.machine['id'] ?? '',
                        machineName:
                            widget.machine['name'] ??
                            widget.machine['machineName'] ??
                            '',
                      ),
                ),
              );
              final id = widget.machine['id'];
              if (id != null) {
                context.read<AdminProvider>().loadSparePartsForMachine(id);
              }
            },
            icon: const Icon(Icons.add),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14.0, horizontal: 6.0),
              child: Text('Add Maintenance Log'),
            ),
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> log;
  const _LogDetailsScreen({required this.log});

  String _pretty(String key) {
    final parts = key
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (m) => '${m[1]}_${m[2]}',
        )
        .replaceAll('_', ' ')
        .split(' ');
    return parts
        .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final title = log['title'] ?? log['machineName'] ?? 'Maintenance Log';

    final entries = log.entries.where((e) => e.key != 'id').toList();

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children:
              entries.map((e) {
                final k = _pretty(e.key);
                final v = e.value;
                String text;
                if (v == null) {
                  text = '-';
                } else if (v.runtimeType.toString().contains('Timestamp')) {
                  text = v.toDate().toString();
                } else {
                  text = v.toString();
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(k, style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 6),
                      Text(text),
                    ],
                  ),
                );
              }).toList(),
        ),
      ),
    );
  }
}
