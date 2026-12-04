import 'package:equatable/equatable.dart';

class ScheduleExecutionEntity extends Equatable {
  final String status;
  final DateTime? firstEntryTime;
  final DateTime? lastExitTime;
  final ScheduleInfoEntity? schedule;

  const ScheduleExecutionEntity({
    required this.status,
    this.firstEntryTime,
    this.lastExitTime,
    this.schedule,
  });

  @override
  List<Object?> get props => [status, firstEntryTime, lastExitTime, schedule];
}

class ScheduleInfoEntity extends Equatable {
  final String title;
  final String startTime;
  final String endTime;

  const ScheduleInfoEntity({
    required this.title,
    required this.startTime,
    required this.endTime,
  });

  @override
  List<Object?> get props => [title, startTime, endTime];
}
