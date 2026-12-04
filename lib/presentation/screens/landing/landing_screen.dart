// lib/presentation/screens/landing/landing_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/alerts/alert_entity.dart';
import '../../../domain/entities/analytics/analytics_entity.dart';
import '../../../domain/entities/device/device_entity.dart';
import '../../../domain/entities/schedule/schedule_execution_entity.dart';
import '../../../domain/utils/alert_device_matcher.dart';
import '../../../domain/utils/schedule_timing_calculator.dart';
import '../../blocs/analytics/analytics_bloc.dart';
import '../../blocs/device_list/device_list_bloc.dart';
import '../../blocs/landing/landing_bloc.dart';
import '../../themes/colors.dart';
import '../../utils/colour_util.dart';
import '../../utils/date_time_formatter.dart';
import '../../widgets/app_motion_widgets.dart';
import '../../widgets/async_state_view.dart';
// Must expose: LandingSkeleton, SkeletonBanner, SkeletonHero,
// SkeletonCollapsible, SkeletonTile
import 'landing_skeleton.dart';
import 'widgets/activity_feed_card.dart';
import 'widgets/attention_banner.dart';
import 'widgets/bottom_status_bar.dart';
import 'widgets/hero_section.dart';
import 'widgets/today_schedule_card.dart';
import 'widgets/today_status_card.dart';
import '../../themes/app_tokens.dart';

class LandingScreen extends StatefulWidget {
  final DeviceEntity device;
  final VoidCallback? onAttentionTap;
  const LandingScreen({super.key, required this.device, this.onAttentionTap});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  @override
  void initState() {
    super.initState();
    context.read<LandingBloc>().add(LandingLoadRequested(widget.device));
  }

  Future<void> _onRefresh() async {
    final landingBloc = context.read<LandingBloc>();
    final analyticsBloc = context.read<AnalyticsBloc>();

    landingBloc.add(LandingLoadRequested(widget.device));
    analyticsBloc.add(
      AnalyticsLoadDefault(
        deviceId: widget.device.id,
        imei: widget.device.imei,
      ),
    );

    // Completes when the bloc finishes refreshing (or errors out).
    await landingBloc.stream
        .firstWhere((s) => s is! LandingLoaded || !s.refreshing)
        .timeout(AppMotion.refreshTimeout, onTimeout: () => landingBloc.state);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Image.asset(
          'assets/images/app_name_logo.png',
          height: AppSize.appBarLogo,
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<LandingBloc, LandingState>(
        builder: (context, state) {
          // Only the very first frame (before the bloc starts) shows the
          // full-page skeleton. After that, each section handles its own.
          if (state is LandingInitial) {
            return const LandingSkeleton();
          }

          if (state is LandingError) {
            return AsyncStateView(
              isLoading: false,
              errorMessage: state.message,
              onRetry: () => context.read<LandingBloc>().add(
                LandingLoadRequested(widget.device),
              ),
              builder: () => const SizedBox.shrink(),
            );
          }

          if (state is LandingLoaded) {
            return BlocBuilder<AnalyticsBloc, AnalyticsState>(
              builder: (context, analyticsState) {
                // Latest point from WebSocket or REST fetch.
                final latest =
                    analyticsState is AnalyticsLoaded &&
                        analyticsState.points.isNotEmpty
                    ? analyticsState.points.first
                    : null;

                // Skeleton for the hero only while we have nothing to show.
                // `latest == null` avoids a flash if analytics emits
                // AnalyticsLoading during a refresh while data exists.
                final analyticsLoading =
                    latest == null &&
                    (analyticsState is AnalyticsInitial ||
                        analyticsState is AnalyticsLoading);

                return RefreshIndicator(
                  onRefresh: _onRefresh,
                  color: AppColors.primary(context),
                  child: _LoadedBody(
                    device: widget.device,
                    state: state,
                    latest: latest,
                    analyticsLoading: analyticsLoading,
                    onAttentionTap: widget.onAttentionTap,
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _LoadedBody extends StatelessWidget {
  final DeviceEntity device;
  final LandingLoaded state;
  final AnalyticsEntity? latest;
  final bool analyticsLoading;
  final VoidCallback? onAttentionTap;

  const _LoadedBody({
    required this.device,
    required this.state,
    required this.latest,
    required this.analyticsLoading,
    this.onAttentionTap,
  });

  /// Cross-fades between a section's skeleton and its real content.
  /// Both children must have different keys for the switch to animate.
  Widget _swap(Widget child) =>
      AnimatedSwitcher(duration: AppMotion.slow, child: child);

  List<ActivityFeedEntry> _buildActivityFeed(
    DeviceEntity device,
    List<AlertEntity> allAlerts,
  ) {
    final deviceAlerts = alertsForDevice(device, allAlerts).toList()
      ..sort((a, b) {
        final aTime = DateTimeFormatter.parseUtcToLocal(a.createdAt);
        final bTime = DateTimeFormatter.parseUtcToLocal(b.createdAt);
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime);
      });

    return deviceAlerts
        .map(
          (a) => ActivityFeedEntry(
            title: a.description.isNotEmpty ? a.description : a.code,
            time: DateTimeFormatter.toTimeAmPm(a.createdAt),
            color: alertColor(a),
            date: DateTimeFormatter.parseUtcToLocal(a.createdAt),
          ),
        )
        .toList();
  }

  ({bool looksNormal, List<StatusLogEntry> logs}) _buildScheduleStatus(
    List<ScheduleExecutionEntity> executions,
  ) {
    final logs = <StatusLogEntry>[];
    var normal = true;

    for (final e in executions) {
      // Skip timed executions from other days. MISSED ones have no timestamps.
      final anchor = e.firstEntryTime ?? e.lastExitTime;
      if (anchor != null && !DateTimeFormatter.isToday(anchor)) continue;

      final title = e.schedule?.title ?? 'Schedule';
      final status = e.status.toUpperCase();

      if (status == 'MISSED') {
        normal = false;
        logs.add(
          StatusLogEntry(
            label: '$title: Missed',
            value: DateTimeFormatter.formatUtcTimeStringAsIst(
              e.schedule?.startTime,
            ),
            color: scheduleStatusColor(status),
          ),
        );
        continue;
      }

      final timing = ScheduleTimingCalculator.evaluate(e);

      final arrival = timing.arrival;
      if (arrival != null) {
        if (arrival.kind == TimingKind.late) normal = false;
        logs.add(
          StatusLogEntry(
            label: '$title: ${timing.arrivalLabel}',
            value: DateTimeFormatter.formatTimeAmPm(e.firstEntryTime),
            color: arrivalColor(arrival.kind),
          ),
        );
      }

      final departure = timing.departure;
      if (departure != null) {
        if (departure.kind == TimingKind.early) normal = false;
        logs.add(
          StatusLogEntry(
            label: '$title: ${timing.departureLabel}',
            value: DateTimeFormatter.formatTimeAmPm(e.lastExitTime),
            color: departureColor(departure.kind),
          ),
        );
      }

      if (status == 'OUTSIDE') normal = false;
    }

    return (looksNormal: normal, logs: logs);
  }

  @override
  Widget build(BuildContext context) {
    final deviceListState = context.watch<DeviceListBloc>().state;
    final allDevices = deviceListState is DeviceListLoaded
        ? deviceListState.devices
        : <DeviceEntity>[];

    final alertsLoading = state.alertsStatus == LoadStatus.loading;
    final schedulesLoading = state.schedulesStatus == LoadStatus.loading;

    // Only compute when the data is actually there.
    final scheduleStatus = schedulesLoading
        ? null
        : _buildScheduleStatus(state.scheduleExecutions);

    // NOTE: `failed` currently renders the widget with empty data.
    // Add a retry tile later if you want to surface failures.
    final items = <Widget>[
      _swap(
        alertsLoading
            ? const SkeletonBanner(key: ValueKey('banner-sk'))
            : AttentionBanner(
                key: const ValueKey('banner'),
                devices: allDevices,
                alerts: state.alerts,
                onTap: onAttentionTap ?? () {},
              ),
      ),
      _swap(
        analyticsLoading
            ? const SkeletonHero(key: ValueKey('hero-sk'))
            : HeroSection(
                key: const ValueKey('hero'),
                device: device,
                latest: latest,
              ),
      ),
      // InfoCard(
      //   icon: Icons.location_on_rounded,
      //   iconBg: AppColors.primary(context),
      //   iconColor: AppColors.onPrimary(context),
      //   title: latest?.userAddress ?? 'Address Unavailable',
      //   subtitle: latest?.deviceTimestamp != null
      //       ? 'Updated ${DateTimeFormatter.formatRelativeTime(latest!.deviceTimestamp)}'
      //       : 'Awaiting latest location...',
      // ),
      _swap(
        scheduleStatus == null
            ? const SkeletonCollapsible(
                key: ValueKey('status-sk'),
                kind: SkeletonTile.success,
              )
            : TodayStatusCard(
                key: const ValueKey('status'),
                looksNormal: scheduleStatus.looksNormal,
                logs: scheduleStatus.logs,
              ),
      ),
      TodayScheduleCard(device: device),
      _swap(
        alertsLoading
            ? const SkeletonCollapsible(
                key: ValueKey('feed-sk'),
                kind: SkeletonTile.info,
              )
            : ActivityFeedCard(
                key: const ValueKey('feed'),
                activities: _buildActivityFeed(device, state.alerts),
              ),
      ),
    ];

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.smd,
              AppSpacing.md,
              AppSpacing.md,
            ),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, i) => items[i].entrance(context, index: i),
          ),
        ),
        BottomMetricsBar(
          battery: latest?.battery ?? 0,
          temperature: latest?.temperature ?? 'NA',
          gnssQuality: latest?.gnssQuality ?? 'NA',
        ),
      ],
    );
  }
}
