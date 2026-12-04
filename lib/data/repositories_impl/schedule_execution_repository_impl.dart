// data/repositories_impl/schedule_execution_repository_impl.dart
import 'package:dartz/dartz.dart';
import '../../domain/entities/schedule/schedule_execution_entity.dart';
import '../../domain/failures/failure.dart';
import '../../domain/repositories/schedule_execution_repository.dart';
import '../datasources/remote/schedule_executions_remote_datasource.dart';
import 'repository_helper.dart';

class ScheduleExecutionRepositoryImpl implements ScheduleExecutionRepository {
  final ScheduleExecutionsRemoteDataSource _remote;

  ScheduleExecutionRepositoryImpl({
    required ScheduleExecutionsRemoteDataSource remote,
  }) : _remote = remote;

  @override
  Future<Either<Failure, List<ScheduleExecutionEntity>>> getScheduleExecutions({
    required String deviceId,
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    return safeListCall(
      call: () => _remote.getScheduleExecutions(
        deviceId: deviceId,
        startDate: startDate,
        endDate: endDate,
        userId: userId,
      ),
      toEntity: (m) => m.toEntity(),
    );
  }
}
