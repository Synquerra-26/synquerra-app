// domain/repositories/schedule_execution_repository.dart
import 'package:dartz/dartz.dart';
import '../entities/schedule/schedule_execution_entity.dart';
import '../failures/failure.dart';

abstract class ScheduleExecutionRepository {
  Future<Either<Failure, List<ScheduleExecutionEntity>>> getScheduleExecutions({
    required String deviceId,
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  });
}
