import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Generate a comprehensive maintenance PDF for a machine and its logs.
Future<Uint8List> generateMaintenancePdf(
  Map<String, dynamic> machine,
  List<Map<String, dynamic>> logs,
) async {
  final doc = pw.Document();
  final dateFormat = DateFormat('dd MMM yyyy');
  final dateTimeFormat = DateFormat('dd MMM yyyy HH:mm');

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (context) {
        final machineName =
            machine['name'] ?? machine['machineName'] ?? 'Unknown Machine';
        final machineId = machine['id'] ?? machine['machineId'] ?? 'N/A';

        // Calculate totals
        double totalCost = 0.0;
        int dailyReadingsCount = 0;
        int maintenanceLogsCount = 0;

        for (final log in logs) {
          final cost = log['cost'];
          if (cost != null) {
            if (cost is num) {
              totalCost += cost.toDouble();
            } else if (cost is String) {
              totalCost += double.tryParse(cost) ?? 0.0;
            }
          }

          final type = log['type'] ?? '';
          if (type == 'daily_reading') {
            dailyReadingsCount++;
          } else {
            maintenanceLogsCount++;
          }
        }

        return [
          // Header
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Maintenance Report',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  dateFormat.format(DateTime.now()),
                  style: pw.TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Machine Information
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey700),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Machine Information',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    pw.Text(
                      'Name: ',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(machineName),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Row(
                  children: [
                    pw.Text(
                      'ID: ',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(machineId),
                  ],
                ),
                if (machine['location'] != null) ...[
                  pw.SizedBox(height: 4),
                  pw.Row(
                    children: [
                      pw.Text(
                        'Location: ',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(machine['location'].toString()),
                    ],
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Summary Statistics
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        logs.length.toString(),
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text('Total Logs', style: pw.TextStyle(fontSize: 10)),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blue100,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        dailyReadingsCount.toString(),
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Daily Readings',
                        style: pw.TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.green100,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        '₹${totalCost.toStringAsFixed(2)}',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text('Total Cost', style: pw.TextStyle(fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // Logs Table
          pw.Text(
            'Maintenance Logs',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          if (logs.isEmpty)
            pw.Text(
              'No maintenance logs found.',
              style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey700),
              columnWidths: {
                0: const pw.FlexColumnWidth(2),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FlexColumnWidth(2),
              },
              children: [
                // Header row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Date',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Type',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Remarks',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Cost',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Parts',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                // Data rows
                ...logs.map((l) {
                  final date = l['date'] ?? l['createdAt'];
                  String dateStr = 'N/A';
                  try {
                    if (date != null) {
                      if (date.runtimeType.toString().contains('Timestamp')) {
                        dateStr = dateTimeFormat.format(date.toDate());
                      } else if (date is DateTime) {
                        dateStr = dateTimeFormat.format(date);
                      } else if (date is String) {
                        final parsed = DateTime.tryParse(date);
                        if (parsed != null) {
                          dateStr = dateTimeFormat.format(parsed);
                        } else {
                          dateStr = date;
                        }
                      } else {
                        dateStr = date.toString();
                      }
                    }
                  } catch (_) {
                    dateStr = date?.toString() ?? 'N/A';
                  }

                  final type = l['type'] ?? 'maintenance';
                  final typeDisplay =
                      type == 'daily_reading' ? 'Daily Reading' : 'Maintenance';
                  final remarks = (l['remarks'] ?? '').toString();
                  final cost = l['cost'];
                  String costStr = '₹0.00';
                  if (cost != null) {
                    if (cost is num) {
                      costStr = '₹${cost.toStringAsFixed(2)}';
                    } else if (cost is String) {
                      final parsed = double.tryParse(cost);
                      if (parsed != null) {
                        costStr = '₹${parsed.toStringAsFixed(2)}';
                      }
                    }
                  }

                  String partsStr = '-';
                  if (l['spareParts'] is List &&
                      (l['spareParts'] as List).isNotEmpty) {
                    partsStr = (l['spareParts'] as List).join(', ');
                  } else if (l['partsReplaced'] != null &&
                      l['partsReplaced'].toString().isNotEmpty) {
                    partsStr = l['partsReplaced'].toString();
                  }

                  // Add reading value if it's a daily reading
                  String remarksDisplay = remarks;
                  if (type == 'daily_reading' && l['readingValue'] != null) {
                    final reading = l['readingValue'];
                    final unit = l['readingUnit'] ?? '';
                    remarksDisplay =
                        'Reading: $reading${unit.isNotEmpty ? ' $unit' : ''}${remarks.isNotEmpty ? '\n$remarks' : ''}';
                  }

                  return pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          dateStr,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          typeDisplay,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          remarksDisplay,
                          style: const pw.TextStyle(fontSize: 9),
                          maxLines: 3,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          costStr,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          partsStr,
                          style: const pw.TextStyle(fontSize: 9),
                          maxLines: 2,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ],
            ),
        ];
      },
    ),
  );

  return doc.save();
}
