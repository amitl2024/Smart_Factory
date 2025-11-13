import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../provider/admin_provider.dart';
import '../provider/maintenance_provider.dart';
import 'machine_admin_page.dart';
import 'logs_page.dart';
import 'assign_machine_page.dart';
import 'maintenance_calendar_page.dart';
import 'spare_part_requests_page.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _pendingRequestsCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final admin = context.read<AdminProvider>();
      await admin.loadDashboardStats();
      // Update overdue status periodically
      final maintenance = context.read<MaintenanceProvider>();
      await maintenance.updateOverdueStatus();
      // Load pending requests count
      _loadPendingRequestsCount();
    });
  }

  void _loadPendingRequestsCount() {
    FirebaseFirestore.instance
        .collection('spare_part_requests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              _pendingRequestsCount = snapshot.docs.length;
            });
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final theme = Theme.of(context);
    final stats = admin.dashboardStats;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () async {
              if (!mounted) return;
              final admin = context.read<AdminProvider>();
              await admin.loadDashboardStats();
            },
          ),
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body:
          admin.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                padding: const EdgeInsets.all(16.0),
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _buildCard(
                      context,
                      'Machines',
                      stats['machines']!,
                      Icons.settings,
                      theme,
                      route: const ManageMachinesPage(),
                      onRouteReturn: () async {
                        // Reload stats when returning from machines page
                        if (!mounted) return;
                        final admin = context.read<AdminProvider>();
                        await admin.loadDashboardStats();
                      },
                    ),
                    _buildCard(
                      context,
                      'Technicians',
                      stats['technicians']!,
                      Icons.people,
                      theme,
                    ),
                    _buildCard(
                      context,
                      'Logs',
                      stats['logs']!,
                      Icons.list_alt,
                      theme,
                      route: const LogsPage(),
                    ),
                    _buildCard(
                      context,
                      'Calendar',
                      0,
                      Icons.calendar_month,
                      theme,
                      route: const MaintenanceCalendarPage(),
                    ),
                    _buildCard(
                      context,
                      'Requests',
                      _pendingRequestsCount,
                      Icons.shopping_cart,
                      theme,
                      route: const SparePartRequestsPage(),
                      badge:
                          _pendingRequestsCount > 0
                              ? _pendingRequestsCount
                              : null,
                    ),
                  ],
                ),
              ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AssignMachinePage()),
          );
        },
        icon: const Icon(Icons.assignment_ind),
        label: const Text('Assign Technician'),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    String title,
    int count,
    IconData icon,
    ThemeData theme, {
    Widget? route,
    int? badge,
    Future<void> Function()? onRouteReturn,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap:
            route != null
                ? () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => route),
                  );
                  // Call callback when returning from route
                  if (onRouteReturn != null && mounted) {
                    await onRouteReturn();
                  }
                }
                : null,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 40, color: theme.colorScheme.primary),
                  const SizedBox(height: 10),
                  Text(
                    count.toString(),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(title, style: theme.textTheme.titleMedium),
                ],
              ),
            ),
            if (badge != null && badge > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badge > 99 ? '99+' : badge.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
