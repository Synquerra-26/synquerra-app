import '../../../domain/entities/schedule/schedule_execution_entity.dart';
import '../../../presentation/utils/date_time_formatter.dart';

class ScheduleExecutionModel {
  final String status;
  final String? firstEntryTime;
  final String? lastExitTime;
  final ScheduleInfoModel? schedule;

  const ScheduleExecutionModel({
    required this.status,
    this.firstEntryTime,
    this.lastExitTime,
    this.schedule,
  });

  factory ScheduleExecutionModel.fromJson(Map<String, dynamic> json) {
    return ScheduleExecutionModel(
      status: json['status'] as String? ?? '',
      firstEntryTime: json['firstEntryTime'] as String?,
      lastExitTime: json['lastExitTime'] as String?,
      schedule: json['schedule'] != null
          ? ScheduleInfoModel.fromJson(json['schedule'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'firstEntryTime': firstEntryTime,
    'lastExitTime': lastExitTime,
    'schedule': schedule?.toJson(),
  };

  ScheduleExecutionEntity toEntity() => ScheduleExecutionEntity(
    status: status,
    firstEntryTime: DateTimeFormatter.parseUtcToLocal(firstEntryTime),
    lastExitTime: DateTimeFormatter.parseUtcToLocal(lastExitTime),
    schedule: schedule?.toEntity(),
  );
}

class ScheduleInfoModel {
  final String title;
  final String startTime;
  final String endTime;

  const ScheduleInfoModel({
    required this.title,
    required this.startTime,
    required this.endTime,
  });

  factory ScheduleInfoModel.fromJson(Map<String, dynamic> json) {
    return ScheduleInfoModel(
      title: json['title'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'startTime': startTime,
    'endTime': endTime,
  };

  ScheduleInfoEntity toEntity() =>
      ScheduleInfoEntity(title: title, startTime: startTime, endTime: endTime);
}
