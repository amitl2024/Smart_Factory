import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../provider/admin_provider.dart';

class MaintenanceCalendarPage extends StatefulWidget {
  const MaintenanceCalendarPage({super.key});

  @override
  State<MaintenanceCalendarPage> createState() =>
      _MaintenanceCalendarPageState();
}

class _MaintenanceCalendarPageState extends State<MaintenanceCalendarPage> {
  CalendarFormat _format = CalendarFormat.month;
  DateTime _focused = DateTime.now();
  DateTime? _selected;

  Map<DateTime, List<Map<String, dynamic>>> _events = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final prov = context.read<AdminProvider>();
      await prov.loadMachines();
      _buildEventsFromMachines(prov.machines);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh events when provider updates
    final prov = context.read<AdminProvider>();
    if (prov.machines.isNotEmpty) {
      _buildEventsFromMachines(prov.machines);
    }
  }

  void _buildEventsFromMachines(List<Map<String, dynamic>> machines) {
    final events = <DateTime, List<Map<String, dynamic>>>{};
    final now = DateTime.now();

    for (final m in machines) {
      try {
        // Check both nextMaintenanceDate (new) and nextMaintenance (legacy)
        dynamic nm = m['nextMaintenanceDate'] ?? m['nextMaintenance'];
        DateTime? dt;
        if (nm == null) continue;
        if (nm.runtimeType.toString().contains('Timestamp'))
          dt = nm.toDate();
        else if (nm is String)
          dt = DateTime.tryParse(nm);
        if (dt == null) continue;
        final key = DateTime(dt.year, dt.month, dt.day);

        // Mark if overdue or due soon (within 2 days)
        final isOverdue = dt.isBefore(now);
        final daysUntil = dt.difference(now).inDays;
        final isDueSoon = !isOverdue && daysUntil <= 2;

        final machineWithStatus = {
          ...m,
          'isOverdue': isOverdue,
          'isDueSoon': isDueSoon,
        };

        events.putIfAbsent(key, () => []).add(machineWithStatus);
      } catch (_) {}
    }
    if (mounted) {
      setState(() => _events = events);
    }
  }

  List<Map<String, dynamic>> _eventsForDay(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    return _events[key] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Maintenance Calendar')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TableCalendar(
              firstDay: DateTime.now().subtract(const Duration(days: 365)),
              lastDay: DateTime.now().add(const Duration(days: 365 * 2)),
              focusedDay: _focused,
              calendarFormat: _format,
              availableGestures: AvailableGestures.all,
              eventLoader: _eventsForDay,
              selectedDayPredicate: (d) => isSameDay(_selected, d),
              onDaySelected: (selected, focused) {
                setState(() {
                  _selected = selected;
                  _focused = focused;
                });
                final items = _eventsForDay(selected);
                if (items.isNotEmpty) {
                  showModalBottomSheet(
                    context: context,
                    builder:
                        (_) => ListView(
                          padding: const EdgeInsets.all(12),
                          children:
                              items.map((m) {
                                final isOverdue = m['isOverdue'] ?? false;
                                return Card(
                                  color: isOverdue ? Colors.red.shade50 : null,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: ListTile(
                                    title: Text(
                                      m['name'] ??
                                          m['machineName'] ??
                                          'Unnamed',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color:
                                            isOverdue
                                                ? Colors.red.shade900
                                                : null,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('ID: ${m['id'] ?? ''}'),
                                        if (m['assignedTechnicianName'] != null)
                                          Text(
                                            'Technician: ${m['assignedTechnicianName']}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                      ],
                                    ),
                                    trailing:
                                        isOverdue
                                            ? Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius:
                                                    BorderRadius.circular(12),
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
                                            : (m['isDueSoon'] == true
                                                ? Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.orange,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  child: const Text(
                                                    'DUE SOON',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                )
                                                : null),
                                  ),
                                );
                              }).toList(),
                        ),
                  );
                }
              },
              calendarStyle: CalendarStyle(
                markerDecoration: const BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  shape: BoxShape.circle,
                ),
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, date, events) {
                  if (events.isEmpty) return const SizedBox.shrink();

                  // Safely treat events as maps, ignore non-map entries
                  final maps = events.whereType<Map<String, dynamic>>();
                  final hasOverdue = maps.any((e) => e['isOverdue'] == true);
                  final hasDueSoon = maps.any((e) => e['isDueSoon'] == true);

                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color:
                            hasOverdue
                                ? Colors.red
                                : hasDueSoon
                                ? Colors.orange
                                : Colors.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child:
                  prov.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _selected == null
                      ? const Center(
                        child: Text(
                          'Select a date to see scheduled maintenance',
                        ),
                      )
                      : ListView(
                        children:
                            _eventsForDay(_selected!).map((m) {
                              final isOverdue = m['isOverdue'] ?? false;
                              return Card(
                                color: isOverdue ? Colors.red.shade50 : null,
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                child: ListTile(
                                  leading: Icon(
                                    isOverdue ? Icons.warning : Icons.build,
                                    color: isOverdue ? Colors.red : Colors.blue,
                                  ),
                                  title: Text(
                                    m['name'] ?? m['machineName'] ?? 'Unnamed',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          isOverdue
                                              ? Colors.red.shade900
                                              : null,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('ID: ${m['id'] ?? ''}'),
                                      if (m['assignedTechnicianName'] != null)
                                        Text(
                                          'Technician: ${m['assignedTechnicianName']}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing:
                                      isOverdue
                                          ? Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.red,
                                              borderRadius:
                                                  BorderRadius.circular(12),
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
                                          : (m['isDueSoon'] == true
                                              ? Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.orange,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: const Text(
                                                  'DUE SOON',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              )
                                              : null),
                                ),
                              );
                            }).toList(),
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
