// landing_state.dart
part of 'landing_bloc.dart';

enum LoadStatus { loading, loaded, failed }

abstract class LandingState extends BaseState {
  const LandingState();
}

class LandingInitial extends LandingState {
  const LandingInitial();
}

class LandingLoaded extends LandingState {
  final List<AlertEntity> alerts;
  final LoadStatus alertsStatus;
  final List<ScheduleExecutionEntity> scheduleExecutions;
  final LoadStatus schedulesStatus;
  final bool refreshing;

  const LandingLoaded({
    this.alerts = const [],
    this.alertsStatus = LoadStatus.loading,
    this.scheduleExecutions = const [],
    this.schedulesStatus = LoadStatus.loading,
    this.refreshing = false,
  });

  LandingLoaded copyWith({
    List<AlertEntity>? alerts,
    LoadStatus? alertsStatus,
    List<ScheduleExecutionEntity>? scheduleExecutions,
    LoadStatus? schedulesStatus,
    bool? refreshing,
  }) => LandingLoaded(
    alerts: alerts ?? this.alerts,
    alertsStatus: alertsStatus ?? this.alertsStatus,
    scheduleExecutions: scheduleExecutions ?? this.scheduleExecutions,
    schedulesStatus: schedulesStatus ?? this.schedulesStatus,
    refreshing: refreshing ?? this.refreshing,
  );

  @override
  List<Object?> get props => [
    alerts,
    alertsStatus,
    scheduleExecutions,
    schedulesStatus,
    refreshing,
  ];
}

class LandingError extends LandingState with ErrorState {
  @override
  final String message;
  const LandingError(this.message);
  @override
  List<Object?> get props => [message];
}
