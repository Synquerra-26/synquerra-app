// domain/usecases/schedule/get_schedule_executions_usecase.dart
import 'package:dartz/dartz.dart';
import '../../entities/schedule/schedule_execution_entity.dart';
import '../../failures/failure.dart';
import '../../repositories/schedule_execution_repository.dart';
import '../base_usecase.dart';

class ScheduleExecutionsParams {
  final String deviceId;
  final DateTime startDate;
  final DateTime endDate;
  final String userId;

  const ScheduleExecutionsParams({
    required this.deviceId,
    required this.startDate,
    required this.endDate,
    required this.userId,
  });
}

class GetScheduleExecutionsUseCase
    implements
        UseCase<List<ScheduleExecutionEntity>, ScheduleExecutionsParams> {
  final ScheduleExecutionRepository _repository;

  GetScheduleExecutionsUseCase(this._repository);

  @override
  Future<Either<Failure, List<ScheduleExecutionEntity>>> call(
    ScheduleExecutionsParams params,
  ) {
    return _repository.getScheduleExecutions(
      deviceId: params.deviceId,
      startDate: params.startDate,
      endDate: params.endDate,
      userId: params.userId,
    );
  }
}
