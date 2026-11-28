import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../core/di/injection_container.dart';
import '../../../domain/entities/alerts/alert_entity.dart';
import '../../../domain/entities/analytics/analytics_entity.dart';
import '../../../domain/entities/device/device_entity.dart';
import '../../../domain/entities/schedule/schedule_execution_entity.dart';
import '../../../domain/usecases/alerts/get_alerts_usecase.dart';
import '../../../domain/usecases/schedule/get_schedule_executions_usecase.dart';
import '../base/base_state.dart';

part 'landing_event.dart';
part 'landing_state.dart';

class LandingBloc extends Bloc<LandingEvent, LandingState> {
  final GetAlertsUseCase _getAlertsUseCase;
  final GetScheduleExecutionsUseCase _getScheduleExecutionsUseCase;
  final UserHolder _userHolder;

  LandingBloc({
    required GetAlertsUseCase getAlertsUseCase,
    required GetScheduleExecutionsUseCase getScheduleExecutionsUseCase,
    required UserHolder userHolder,
  }) : _getAlertsUseCase = getAlertsUseCase,
       _getScheduleExecutionsUseCase = getScheduleExecutionsUseCase,
       _userHolder = userHolder,
       super(const LandingInitial()) {
    on<LandingLoadRequested>(_onLoad);
  }

  Future<void> _onLoad(
    LandingLoadRequested event,
    Emitter<LandingState> emit,
  ) async {
    emit(const LandingLoading());
    final personId = _userHolder.user?.personId;
    if (personId == null) {
      emit(const LandingError('User not found. Please log in again.'));
      return;
    }

    final now = DateTime.now().toUtc();
    final startDate = DateTime.utc(now.year, now.month, now.day);
    final (alertsResult, schedulesResult) = await (
      _getAlertsUseCase(GetAlertsParams(personId, hours: 24)),
      _getScheduleExecutionsUseCase(
        ScheduleExecutionsParams(
          deviceId: event.device.id,
          userId: event.device.displayRealUserId,
          startDate: startDate,
          endDate: now,
        ),
      ),
    ).wait;

    final alerts = alertsResult.fold((_) => <AlertEntity>[], (a) => a);
    final schedules = schedulesResult.fold(
      (_) => <ScheduleExecutionEntity>[],
      (s) => s,
    );

    emit(LandingLoaded(alerts: alerts, scheduleExecutions: schedules));
  }
}
