// lib/presentation/screens/device_list/device_list_screen.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/device/device_entity.dart';
import '../../../domain/utils/alert_device_matcher.dart';
import '../../app/app_router.dart';
import '../../blocs/alerts/alerts_bloc.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/device_list/device_list_bloc.dart';
import '../../themes/app_tokens.dart';
import '../../themes/colors.dart';
import 'device_list_skeleton.dart';
import 'post_link_assign_flow.dart';
import 'widgets/device_card.dart';
import 'widgets/devices_overview_map.dart';
import 'widgets/notification_bell.dart';
import 'widgets/profile_menu_button.dart';

/// Hosted as the "Devices" tab inside MainShellScreen.
/// Back handling and auth redirect are owned by the shell.
class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({super.key});
  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  bool _promptChecked = false;
  bool _mapExpanded = true;

  @override
  void initState() {
    super.initState();
    context.read<DeviceListBloc>().add(const DeviceListLoadRequested());
    context.read<AlertsBloc>().add(const AlertsLoadRequested());
  }

  Future<void> _onRefresh() async {
    final completer = Completer<void>();
    context.read<DeviceListBloc>().add(
      DeviceListRefreshRequested(completer: completer),
    );
    await completer.future;
  }

  static const List<MapEntry<String, String>> _relationshipOrder = [
    MapEntry('both', 'My Devices'),
    MapEntry('owned', 'Lent to'),
    MapEntry('assigned', 'Assigned to Me'),
  ];

  Map<String, List<DeviceEntity>> _groupByRelationship(
    List<DeviceEntity> devices,
  ) {
    final grouped = <String, List<DeviceEntity>>{
      for (final entry in _relationshipOrder) entry.key: [],
    };
    for (final device in devices) {
      grouped.putIfAbsent(device.relationship, () => []).add(device);
    }
    return grouped;
  }

  void _refreshAfter(Future<dynamic> navigation) {
    navigation.then((_) {
      if (mounted) {
        context.read<DeviceListBloc>().add(const DeviceListRefreshRequested());
      }
    });
  }

  void _maybePromptCarrier(DeviceListLoaded state) {
    if (_promptChecked || PostLinkAssignFlow.isRunning) return;
    _promptChecked = true;
    final missing = state.devices.unassignedDevices; // owned + no carrier
    if (missing.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      PostLinkAssignFlow.promptForUnassigned(context, missing);
    });
  }

  void _onDeviceTap(DeviceEntity device) => _refreshAfter(
    AppRouter.pushDeviceDetail(
      context,
      device: device,
      deviceListBloc: context.read<DeviceListBloc>(),
    ),
  );

  void _onModesTap(DeviceEntity device) => _refreshAfter(
    AppRouter.pushModes(
      context,
      deviceId: device.id,
      currentModeName: device.currentMode,
    ),
  );

  // void _onAddDeviceTap() => _refreshAfter(AppRouter.pushLinkDevice(context));

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Devices'),
        automaticallyImplyLeading: false,
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(_mapExpanded ? Icons.map_rounded : Icons.map_outlined),
            tooltip: _mapExpanded ? 'Hide map' : 'Show map',
            onPressed: () => setState(() => _mapExpanded = !_mapExpanded),
          ),
          const NotificationBell(),
          ProfileMenuButton(
            user: user,
            onLogout: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
        ],
      ),
      // floatingActionButton: AddDeviceFab(onTap: _onAddDeviceTap),
      body: BlocListener<DeviceListBloc, DeviceListState>(
        listenWhen: (p, c) => c is DeviceListLoaded,
        listener: (context, state) =>
            _maybePromptCarrier(state as DeviceListLoaded),
        child: BlocBuilder<DeviceListBloc, DeviceListState>(
          builder: (context, state) {
            if (state is DeviceListLoading || state is DeviceListInitial) {
              return const DeviceListSkeleton();
            }
            if (state is DeviceListError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      style: TextStyle(color: AppColors.danger),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<DeviceListBloc>().add(
                        const DeviceListLoadRequested(),
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            if (state is DeviceListLoaded) {
              final grouped = _groupByRelationship(state.devices);
              final alertsState = context.watch<AlertsBloc>().state;
              final allAlerts = alertsState is AlertsLoaded
                  ? alertsState.alerts
                  : const [];

              return RefreshIndicator(
                onRefresh: _onRefresh,
                color: AppColors.primary(context),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        alignment: Alignment.topCenter,
                        child: _mapExpanded
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  0,
                                ),
                                child: DevicesOverviewMap(
                                  devices: state.devices,
                                  allAlerts: allAlerts,
                                  onDeviceTap: _onDeviceTap,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(
                          '${state.devices.length} Device${state.devices.length != 1 ? 's' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                    ),
                    if (state.devices.isEmpty)
                      SliverFillRemaining(
                        child: Center(
                          child: Text(
                            'No devices found.',
                            style: TextStyle(
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ),
                      )
                    else
                      for (final entry in _relationshipOrder)
                        if (grouped[entry.key]?.isNotEmpty ?? false)
                          ..._buildSection(
                            context,
                            title: entry.value,
                            devices: grouped[entry.key]!,
                            user: user,
                            allAlerts: allAlerts,
                          ),
                    const SliverToBoxAdapter(child: SizedBox(height: 48)),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  List<Widget> _buildSection(
    BuildContext context, {
    required String title,
    required List<DeviceEntity> devices,
    required dynamic user,
    required List allAlerts,
  }) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary(context),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '(${devices.length})',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final device = devices[index];
          final deviceAlerts = alertsForDevice(device, allAlerts.cast());
          return DeviceCard(
            device: device,
            currentUserFullName: user?.fullName ?? '—',
            deviceAlerts: deviceAlerts.cast(),
            onTap: () => _onDeviceTap(device),
            onViewModesTap: () => _onModesTap(device),
            onSettingsTap: () {},
          );
        }, childCount: devices.length),
      ),
    ];
  }
}
