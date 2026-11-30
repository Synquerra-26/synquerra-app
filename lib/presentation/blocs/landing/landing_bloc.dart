import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import '../../../core/di/injection_container.dart';
import '../../../domain/entities/alerts/alert_entity.dart';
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
    // restartable: a refresh cancels any in-flight load instead of racing it.
    on<LandingLoadRequested>(_onLoad, transformer: restartable());
  }

  Future<void> _onLoad(
    LandingLoadRequested event,
    Emitter<LandingState> emit,
  ) async {
    final personId = _userHolder.user?.personId;
    if (personId == null) {
      emit(const LandingError('User not found. Please log in again.'));
      return;
    }

    // First load: every section starts as "loading".
    // Refresh: keep old data on screen (no skeleton flash), just mark refreshing.
    final current = state;
    emit(
      current is LandingLoaded
          ? current.copyWith(refreshing: true)
          : const LandingLoaded(),
    );

    final now = DateTime.now().toUtc();
    final startDate = DateTime.utc(now.year, now.month, now.day);

    // Each section reads `state` at the moment it emits, so the two
    // concurrent emits never overwrite each other.
    Future<void> loadAlerts() async {
      final result = await _getAlertsUseCase(
        GetAlertsParams(personId, hours: 24),
      );
      if (emit.isDone) return;
      final s = state;
      if (s is! LandingLoaded) return;
      result.fold(
        (_) => emit(s.copyWith(alertsStatus: LoadStatus.failed)),
        (a) => emit(s.copyWith(alerts: a, alertsStatus: LoadStatus.loaded)),
      );
    }

    Future<void> loadSchedules() async {
      final result = await _getScheduleExecutionsUseCase(
        ScheduleExecutionsParams(
          deviceId: event.device.id,
          userId: event.device.displayRealUserId,
          startDate: startDate,
          endDate: now,
        ),
      );
      if (emit.isDone) return;
      final s = state;
      if (s is! LandingLoaded) return;
      result.fold(
        (_) => emit(s.copyWith(schedulesStatus: LoadStatus.failed)),
        (e) => emit(
          s.copyWith(scheduleExecutions: e, schedulesStatus: LoadStatus.loaded),
        ),
      );
    }

    await Future.wait([loadAlerts(), loadSchedules()]);

    if (emit.isDone) return;
    final s = state;
    if (s is LandingLoaded) emit(s.copyWith(refreshing: false));
  }
}
