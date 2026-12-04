// lib/domain/utils/schedule_timing_calculator.dart

import '../entities/schedule/schedule_execution_entity.dart';
import '../entities/schedule/schedule_timing.dart';

export '../entities/schedule/schedule_timing.dart'
    show TimingKind, TimingResult, ScheduleTiming;

class ScheduleTimingCalculator {
  ScheduleTimingCalculator._();

  /// Compares actual entry/exit against the schedule's start/end.
  /// [graceMinutes]: differences within this window count as "on time".
  ///
  /// Schedule times ("HH:mm") are treated as UTC, like the API. The entity's
  /// DateTimes are local (parseUtcToLocal), so they are converted back to UTC.
  static ScheduleTiming evaluate(
    ScheduleExecutionEntity e, {
    int graceMinutes = 5,
  }) {
    final schedule = e.schedule;
    final entry = e.firstEntryTime?.toUtc();
    final exit = e.lastExitTime?.toUtc();

    // MISSED: nothing to compare.
    if (schedule == null || (entry == null && exit == null)) {
      return const ScheduleTiming();
    }

    final grace = Duration(minutes: graceMinutes);

    TimingResult? side(DateTime? actual, String hhmm) {
      if (actual == null) return null;
      final expected = _nearest(actual, hhmm);
      return expected == null ? null : _compare(actual, expected, grace);
    }

    return ScheduleTiming(
      arrival: side(entry, schedule.startTime),
      departure: side(exit, schedule.endTime),
    );
  }

  /// The occurrence of "HH:mm" (UTC) closest to [actual]. Checking the
  /// previous, same and next day handles overnight schedules and midnight
  /// rollovers.
  static DateTime? _nearest(DateTime actual, String hhmm) {
    final p = hhmm.split(':');
    final h = p.length >= 2 ? int.tryParse(p[0]) : null;
    final m = p.length >= 2 ? int.tryParse(p[1]) : null;
    if (h == null || m == null) return null;

    DateTime? best;
    for (final d in const [-1, 0, 1]) {
      final c = DateTime.utc(actual.year, actual.month, actual.day + d, h, m);
      if (best == null ||
          c.difference(actual).abs() < best.difference(actual).abs()) {
        best = c;
      }
    }
    return best;
  }

  static TimingResult _compare(
    DateTime actual,
    DateTime expected,
    Duration grace,
  ) {
    final diff = actual.difference(expected);
    if (diff.abs() <= grace) {
      return TimingResult(TimingKind.onTime, diff.abs());
    }
    return TimingResult(
      diff.isNegative ? TimingKind.early : TimingKind.late,
      diff.abs(),
    );
  }
}
