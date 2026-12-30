import 'package:flutter_test/flutter_test.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_models.dart';

CheckinStatus status(DateTime? due) => CheckinStatus.fromJson({
      'next_due_at': due?.toUtc().toIso8601String(),
      'checkins': [
        if (due != null)
          {'id': 1, 'weight': 80, 'created_at': '2026-12-22T10:00:00Z', 'analysis': null},
      ],
    });

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  test('sin controles se puede guardar el punto de partida', () {
    final s = status(null);
    expect(s.isFirst, isTrue);
    expect(s.canCheckIn, isTrue);
  });

  test('antes de la fecha cuenta los días de calendario que faltan', () {
    final s = status(DateTime(now.year, now.month, now.day + 7));
    expect(s.isFirst, isFalse);
    expect(s.canCheckIn, isFalse);
    expect(s.daysLeft, 7);
  });

  test('se habilita al empezar el día, aunque la app siguiera abierta', () {
    expect(status(today).canCheckIn, isTrue);
    expect(status(today.subtract(const Duration(days: 3))).daysLeft, 0);
  });
}
