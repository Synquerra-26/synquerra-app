// lib/domain/entities/schedule/schedule_timing.dart

enum TimingKind { early, onTime, late }

class TimingResult {
  final TimingKind kind;
  final Duration difference; // always positive
  const TimingResult(this.kind, this.difference);

  /// Human-readable label, e.g. "Arrived on time", "Left 12m early".
  String label(String verb) {
    final mins = difference.inMinutes;
    switch (kind) {
      case TimingKind.onTime:
        return '$verb on time';
      case TimingKind.early:
        return '$verb ${mins}m early';
      case TimingKind.late:
        return '$verb ${mins}m late';
    }
  }
}

class ScheduleTiming {
  final TimingResult? arrival;
  final TimingResult? departure;

  const ScheduleTiming({this.arrival, this.departure});

  String get arrivalLabel => arrival?.label('Arrived') ?? '--';
  String get departureLabel => departure?.label('Left') ?? '--';
}
