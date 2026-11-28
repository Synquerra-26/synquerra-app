// lib/presentation/utils/unit_formatter.dart

import '../../domain/utils/schedule_timing_calculator.dart';

class UnitFormatter {
  UnitFormatter._();

  /// Formats speed in km/h.
  static String formatSpeed(dynamic speed, {int decimals = 1}) {
    if (speed == null) return 'N/A';
    if (speed is num) {
      return '${speed.toStringAsFixed(decimals)} km/h';
    }
    return '$speed km/h';
  }

  /// Converts a 0-23 hour index to 12-hour formatted time (e.g. 0 -> '12:00 AM', 13 -> '1:00 PM')
  static String hourLabel(int hour) {
    final period = hour < 12 ? 'AM' : 'PM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:00 $period';
  }

  /// Calculates filled signal bars (0 to 4) based on percentage strength.
  static int signalBarsFilled(int? s) {
    final sig = s ?? 0;
    if (sig >= 75) return 4;
    if (sig >= 50) return 3;
    if (sig >= 25) return 2;
    if (sig > 0) return 1;
    return 0;
  }

  static String formatDuration(int seconds) =>
      (seconds >= 60 && seconds % 60 == 0)
      ? '${seconds ~/ 60} min'
      : '$seconds sec';

  static String formatTemperature(num value) =>
      '${value % 1 == 0 ? value.toInt() : value.toStringAsFixed(1)} °C';

  /// Display only: 10 digits become "95762 63111". No country code.
  static String formatPhone(String n) => RegExp(r'^\d{10}$').hasMatch(n)
      ? '${n.substring(0, 5)} ${n.substring(5)}'
      : n;

  static const _dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  /// 0 = Sunday. "Every day", "Weekdays", "Weekends" or "Mon, Wed, Fri".
  static String formatDays(List<int> days) {
    final set = days.where((d) => d >= 0 && d <= 6).toSet();
    if (set.isEmpty) return 'No days selected';
    if (set.length == 7) return 'Everyday';
    if (set.length == 5 && set.containsAll(const [1, 2, 3, 4, 5])) {
      return 'Weekdays';
    }
    if (set.length == 2 && set.containsAll(const [0, 6])) return 'Weekends';
    final sorted = set.toList()..sort();
    return sorted.map((d) => _dayNames[d]).join(', ');
  }

  /// 5h 19m -> "5h 19m", 2h -> "2h", 47m -> "47m".
  static String formatDurationHm(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h == 0) return '${m}m';
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  /// "Arrived early by 5m", "Arrived on time", or null when there is no data.
  static String? arrivalLabel(TimingResult? r) => _timingLabel(r, 'Arrived');

  /// "Left late by 12m", "Left on time", or null when there is no data.
  static String? departureLabel(TimingResult? r) => _timingLabel(r, 'Left');

  static String? _timingLabel(TimingResult? r, String verb) {
    if (r == null) return null;
    return switch (r.kind) {
      TimingKind.onTime => '$verb on time',
      TimingKind.early => '$verb early by ${formatDurationHm(r.difference)}',
      TimingKind.late => '$verb late by ${formatDurationHm(r.difference)}',
    };
  }
}
