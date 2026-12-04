import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/device/device_entity.dart';
import '../../../domain/entities/relationship/relationship_entity.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/device_list/device_list_bloc.dart';
import '../../blocs/manage_devices/manage_devices_bloc.dart';
import '../../widgets/app_overlays.dart';
import 'manage_device_screen.dart';

class ManageDevicesPage extends StatefulWidget {
  const ManageDevicesPage({super.key});

  @override
  State<ManageDevicesPage> createState() => _ManageDevicesPageState();
}

class _ManageDevicesPageState extends State<ManageDevicesPage> {
  @override
  void initState() {
    super.initState();
    context.read<ManageDevicesBloc>().add(const ManageDevicesLoadRequested());
  }

  Future<void> _onRefresh() async {
    final deviceListBloc = context.read<DeviceListBloc>();
    final manageBloc = context.read<ManageDevicesBloc>();
    deviceListBloc.add(const DeviceListRefreshRequested());
    manageBloc.add(const ManageDevicesLoadRequested());
    await Future.wait([
      deviceListBloc.stream.firstWhere((s) => s is! DeviceListLoading),
      manageBloc.stream.firstWhere((s) => s is! ManageDevicesLoading),
    ]);
  }

  /// Waits until the bloc finishes processing [deviceId].
  /// Returns true only if it finished without an error.
  /// A timeout is treated as failure so the UI never hangs.
  Future<bool> _awaitDone(String deviceId) async {
    final bloc = context.read<ManageDevicesBloc>();
    final s = await bloc.stream
        .firstWhere(
          (s) =>
              (s is ManageDevicesLoaded && s.processingDeviceId != deviceId) ||
              s is ManageDevicesError,
        )
        .timeout(const Duration(seconds: 30), onTimeout: () => bloc.state);
    return s is ManageDevicesLoaded && s.errorMessage == null;
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    final deviceListState = context.watch<DeviceListBloc>().state;
    final manageState = context.watch<ManageDevicesBloc>().state;

    final List<DeviceEntity> devices = deviceListState is DeviceListLoaded
        ? deviceListState.devices
        : const [];
    final List<RelationshipEntity> relationships =
        manageState is ManageDevicesLoaded
        ? manageState.relationships
        : const [];

    final resolvedPersonId = user?.personId ?? '';

    return ManageDevicesScreen(
      devices: devices,
      relationships: relationships,
      currentUserId: resolvedPersonId,
      currentUserFullName: user?.fullName ?? '',
      isLoading:
          deviceListState is DeviceListLoading ||
          manageState is ManageDevicesLoading,
      onRefresh: _onRefresh,
      onAssignDevice: (deviceId, personId, associationType) async {
        final targetPersonId = personId.isNotEmpty
            ? personId
            : resolvedPersonId;
        if (targetPersonId.isEmpty) {
          AppSnackBar.error(context, 'Cannot assign: User ID is missing.');
          return false;
        }

        context.read<ManageDevicesBloc>().add(
          ManageDevicesAssignRequested(
            deviceId: deviceId,
            personId: targetPersonId,
            associationType: associationType,
          ),
        );
        return _awaitDone(deviceId);
      },
      onUnassignDevice: (deviceId, personId, associationType) async {
        final targetPersonId = personId.isNotEmpty
            ? personId
            : resolvedPersonId;
        if (targetPersonId.isEmpty) {
          AppSnackBar.error(context, 'Cannot unassign: User ID is missing.');
          return false;
        }

        context.read<ManageDevicesBloc>().add(
          ManageDevicesUnassignRequested(
            deviceId: deviceId,
            personId: targetPersonId,
            associationType: associationType,
          ),
        );
        return _awaitDone(deviceId);
      },
    );
  }
}
