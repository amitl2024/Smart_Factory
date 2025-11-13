import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../provider/admin_provider.dart';

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

String _prettyKey(String key) {
  // convert snake_case or camelCase to Title Case
  final parts = key
      .replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
      .replaceAll('_', ' ')
      .split(' ');
  return parts
      .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
      .join(' ');
}

class _LogsPageState extends State<LogsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminProvider>().loadLogs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdminProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Maintenance Logs')),
      body:
          prov.isLoading
              ? const Center(child: CircularProgressIndicator())
              : prov.logs.isEmpty
              ? const Center(child: Text('No maintenance logs found.'))
              : Padding(
                padding: const EdgeInsets.all(12.0),
                child: ListView.separated(
                  itemCount: prov.logs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final log = prov.logs[index];
                    final title =
                        log['title'] ?? log['machineName'] ?? 'Maintenance';
                    final subtitle = log['summary'] ?? log['description'] ?? '';

                    // Simple entrance animation using TweenAnimationBuilder
                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: Duration(milliseconds: 300 + (index * 30)),
                      builder: (context, v, child) {
                        return Opacity(
                          opacity: v,
                          child: Transform.translate(
                            offset: Offset(0, 20 * (1 - v)),
                            child: child,
                          ),
                        );
                      },
                      child: Material(
                        color: Theme.of(context).cardColor,
                        elevation: 2,
                        borderRadius: BorderRadius.circular(12),
                        child: ListTile(
                          title: Text(title),
                          subtitle: Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _openLogDetails(context, log),
                        ),
                      ),
                    );
                  },
                ),
              ),
    );
  }

  void _openLogDetails(BuildContext context, Map<String, dynamic> log) {
    // Custom page route with fade + scale transition
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.95, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
              ),
              child: LogDetailsPage(log: log),
            ),
          );
        },
      ),
    );
  }
}

class LogDetailsPage extends StatelessWidget {
  final Map<String, dynamic> log;
  const LogDetailsPage({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    final title = log['title'] ?? log['machineName'] ?? 'Maintenance Log';

    // Build a list of key/value widgets for all available fields
    final entries = log.entries.where((e) => e.key != 'id').toList();

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: ListView(
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:
                      entries.map((e) {
                        final key = _prettyKey(e.key);
                        final value = e.value ?? '';

                        // Special formatting for dates and cost
                        Widget valueWidget;
                        if (value is Timestamp) {
                          valueWidget = Text(value.toDate().toString());
                        } else if (e.key.toLowerCase().contains('cost') ||
                            e.key.toLowerCase().contains('amount') ||
                            e.key.toLowerCase() == 'price') {
                          valueWidget = Text(
                            '\₹${value.toString()}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          );
                        } else if (e.key.toLowerCase().contains('remarks') ||
                            e.key.toLowerCase().contains('note')) {
                          valueWidget = Text(value.toString());
                        } else {
                          valueWidget = Text(value.toString());
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                key,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              const SizedBox(height: 4),
                              valueWidget,
                            ],
                          ),
                        );
                      }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
