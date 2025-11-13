import 'package:flutter_test/flutter_test.dart';
import 'package:factory_main/provider/maintenance_provider.dart';

void main() {
  test('computeNextFrom adds interval days correctly', () {
    final base = DateTime(2025, 11, 12);
    final next = MaintenanceProvider.computeNextFrom(base, 30);
    expect(next, DateTime(2025, 12, 12));

    final nextZero = MaintenanceProvider.computeNextFrom(base, 0);
    expect(nextZero, DateTime(2025, 11, 12));
  });
}
