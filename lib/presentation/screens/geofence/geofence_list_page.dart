import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../../data/datasources/graphql/mode_conditions_query.dart';
import '../../../domain/entities/geofence/geofence_entity.dart';
import '../../../domain/entities/geofence/geofence_slot.dart';
import '../../../domain/entities/geofence_mode/mode_condition_entity.dart';
import '../../app/app_router.dart';
import '../../blocs/geofence/geofence_bloc.dart';
import '../../blocs/mode_condition/mode_condition_bloc.dart';
import '../../themes/app_tokens.dart';
import '../../themes/app_text_styles.dart';
import '../../themes/colors.dart';
import '../../utils/app_icons.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_motion_widgets.dart';
import '../../widgets/app_overlays.dart';
import '../../widgets/app_surfaces.dart';
import '../../widgets/async_state_view.dart';
import 'geofence_list_page_widgets/device_geofence_slots.dart';
import 'geofence_list_page_widgets/geofence_list_tile.dart';
import 'geofence_list_page_widgets/select_cloud_geofence_dialog.dart';
import 'widgets/configure_trigger_mode_dialog.dart';
import 'geofence_list_skeleton.dart';

class GeofenceListPage extends StatefulWidget {
  final String deviceId;
  final String carrier;
  final LatLng initialCenter;

  const GeofenceListPage({
    super.key,
    required this.deviceId,
    required this.carrier,
    required this.initialCenter,
  });

  @override
  State<GeofenceListPage> createState() => _GeofenceListPageState();
}

class _GeofenceListPageState extends State<GeofenceListPage> {
  final _searchController = TextEditingController();
  String _query = '';

  bool _geofencesReady = false;
  bool _conditionsReady = false;
  bool _checking = false;

  // TODO(logic): move cached lists to bloc state (keep last loaded data
  // while loading / operating).
  List<ModeConditionEntity> _conditions = const [];
  List<GeofenceEntity> _geofences = const [];

  @override
  void initState() {
    super.initState();
    context.read<GeofenceBloc>().add(GeofenceLoad(widget.deviceId));
    context.read<ModeConditionBloc>().add(ModeConditionLoad(widget.deviceId));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // TODO(logic): move search filtering to bloc/utils.
  List<GeofenceEntity> _filtered(List<GeofenceEntity> all) {
    if (_query.isEmpty) return all;
    final q = _query.toLowerCase();
    return all.where((g) => g.geofenceName.toLowerCase().contains(q)).toList();
  }

  // TODO(logic): move condition lookup (synced -> device_geofence,
  // otherwise -> geofence) to bloc/utils.
  ModeConditionEntity? _conditionFor(GeofenceEntity g) {
    final type = g.isSyncToDevice
        ? ModeConditionType.deviceGeofence
        : ModeConditionType.geofence;

    for (final c in _conditions) {
      if (c.conditionType == type && c.geofenceId == g.id) return c;
    }
    return null;
  }

  Future<bool?> _openModeDialog(
    GeofenceEntity geofence, {
    bool forced = false,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: !forced,
      builder: (_) => BlocProvider.value(
        value: context.read<ModeConditionBloc>(),
        child: ConfigureTriggerModeDialog(
          deviceId: widget.deviceId,
          geofence: geofence,
          existing: _conditionFor(geofence),
          dismissible: !forced,
        ),
      ),
    );
  }

  void _scheduleModeCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkMissingModes());
  }

  Future<void> _checkMissingModes() async {
    if (!mounted || _checking) return;
    if (!_geofencesReady || !_conditionsReady) return;

    // Only when this page is on top (no add page / dialog above it).
    if (ModalRoute.of(context)?.isCurrent != true) return;

    // Only on settled data, never mid-load or mid-save.
    final geoState = context.read<GeofenceBloc>().state;
    final modeState = context.read<ModeConditionBloc>().state;
    if (geoState is! GeofenceLoaded) return;
    if (modeState is! ModeConditionLoaded &&
        modeState is! ModeConditionOperationError) {
      return;
    }

    final missing = _geofences.where((g) => _conditionFor(g) == null).toList();
    if (missing.isEmpty) return;

    _checking = true;
    final saved = await _openModeDialog(missing.first, forced: true);
    _checking = false;

    // The reload may have finished while the dialog was closing.
    if (saved == true) _checkMissingModes();
  }

  Future<void> _openAddPage({GeofenceEntity? existing}) async {
    await AppRouter.pushAddGeofence(
      context,
      bloc: context.read<GeofenceBloc>(),
      modeConditionBloc: context.read<ModeConditionBloc>(),
      deviceId: widget.deviceId,
      carrier: widget.carrier,
      initialCenter: widget.initialCenter,
      existing: existing,
      existingCondition: existing == null ? null : _conditionFor(existing),
    );
    // Covers the "geofence created but mode failed" case (no reload happens).
    if (mounted) _checkMissingModes();
  }

  void _confirmDelete(BuildContext context, GeofenceEntity geofence) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Safe Zone'),
        content: Text(
          'Are you sure you want to delete "${geofence.geofenceName}"? /n Note: All related schedules will be deleted',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          AppButton(
            label: 'Delete',
            fullWidth: false,
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.onDanger,
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<GeofenceBloc>().add(
                GeofenceDelete(deviceId: widget.deviceId, id: geofence.id),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Cross button: confirm, then unassign by slot number only.
  void _confirmUnassign(GeofenceEntity geofence) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove from Safe Places'),
        content: Text(
          'Remove "${geofence.geofenceName}" from Smart Safe Places? '
          'It will go back to general geofences.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          AppButton(
            label: 'Remove',
            fullWidth: false,
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.onDanger,
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<GeofenceBloc>().add(
                GeofenceUnassign(
                  deviceId: widget.deviceId,
                  geofenceId: geofence.id,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Plus button on an empty slot: pick a cloud geofence, then assign it.
  /// Picks a general geofence and puts it in the lowest free slot.
  /// Slots are in number order, so the first empty one is the lowest.
  Future<void> _addToSafePlaces(
    List<GeofenceSlot> slots,
    List<GeofenceEntity> cloudGeofences,
  ) async {
    final free = slots.where((s) => s.isEmpty).firstOrNull;
    if (free == null) return;

    final picked = await showSelectCloudGeofenceDialog(
      context,
      cloudGeofences: cloudGeofences,
    );

    if (picked == null || !mounted) return;

    context.read<GeofenceBloc>().add(
      GeofenceAssign(
        deviceId: widget.deviceId,
        geofenceId: picked.id,
        geofenceNumber: free.number,
      ),
    );
  }

  void _onTileTab(GeofenceEntity geofence) {
    if (geofence.coordinates.isEmpty) return;

    Navigator.pushNamed(
      context,
      AppRoutes.geofencePreview,
      arguments: GeofencePreviewArgs(geofence: geofence),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ModeConditionBloc, ModeConditionState>(
      listener: (context, state) {
        if (state is ModeConditionLoaded) {
          setState(() {
            _conditions = state.conditions;
            _conditionsReady = true;
          });
          _scheduleModeCheck();
        } else if (state is ModeConditionCreated) {
          AppSnackBar.success(context, 'Trigger mode saved.');
        } else if (state is ModeConditionUpdated) {
          AppSnackBar.success(context, 'Trigger mode updated.');
        } else if (state is ModeConditionDeleted) {
          AppSnackBar.success(context, 'Trigger mode removed.');
        } else if (state is ModeConditionOperationError) {
          if (ModalRoute.of(context)?.isCurrent == true) {
            AppSnackBar.error(context, state.message);
          }
          _scheduleModeCheck();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Safe Zones')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openAddPage,
          icon: Icon(AppIcons.add),
          label: const Text('New Safe Zone'),
        ),
        body: BlocConsumer<GeofenceBloc, GeofenceState>(
          listener: (context, state) {
            if (state is GeofenceLoaded) {
              setState(() {
                _geofences = state.geofences;
                _geofencesReady = true;
              });
              _scheduleModeCheck();
            } else if (state is GeofenceDeleted) {
              AppSnackBar.success(context, 'Safe Zone deleted.');
            } else if (state is GeofenceAssigned) {
              AppSnackBar.success(context, 'Safe Zone assigned to device.');
            } else if (state is GeofenceUnassigned) {
              AppSnackBar.success(context, 'Safe Zone unassigned from device.');
            } else if (state is GeofenceOperationError) {
              AppSnackBar.error(context, state.message);
            }
          },
          builder: (context, state) {
            final isLoading = state is GeofenceLoading;
            final errorMessage = state is GeofenceError ? state.message : null;
            final geofences = state is GeofenceLoaded
                ? state.geofences
                : _geofences;

            // Device section is a fixed 3-slot layout built from ALL
            // geofences (search does not hide slots).
            final slots = GeofenceSlot.fromGeofences(geofences);
            final safe = [
              for (final s in slots)
                if (s.geofence != null) s.geofence!,
            ];
            final used = safe.length;
            final hasFreeSlot = used < GeofenceSlot.totalSlots;

            final cloudAll = geofences.where((g) => !g.isSyncToDevice).toList();
            final cloudFiltered = _filtered(cloudAll);

            return AsyncStateView(
              isLoading: isLoading,
              loadingWidget: const GeofenceListSkeleton(),
              errorMessage: errorMessage,
              onRetry: () {
                context.read<GeofenceBloc>().add(GeofenceLoad(widget.deviceId));
              },
              builder: () => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Search Safe Zones...',
                        prefixIcon: Icon(AppIcons.search),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                icon: Icon(AppIcons.close),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSize.tapTarget + AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.lg,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.smd,
                            children: [
                              _SectionHeader(
                                title: 'Smart Safe Zones',
                                count: '$used/${GeofenceSlot.totalSlots}',
                                dotColor: AppColors.success,
                                background: AppColors.successContainer,
                              ),
                              DeviceGeofenceSlots(
                                geofences: safe,
                                canAdd: hasFreeSlot,
                                modeNameFor: (g) =>
                                    _conditionFor(g)?.mode?.name,
                                onAdd: () => _addToSafePlaces(slots, cloudAll),
                                onTap: _onTileTab,
                                onEdit: (g) => _openAddPage(existing: g),
                                onDelete: (g) => _confirmDelete(context, g),
                                onMode: _openModeDialog,
                                onUnassign: _confirmUnassign,
                              ),
                            ],
                          ).entrance(context, index: 0),
                          _buildCloudSection(
                            context,
                            items: cloudFiltered,
                            hasAnyCloud: cloudAll.isNotEmpty,
                          ).entrance(context, index: 1),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCloudSection(
    BuildContext context, {
    required List<GeofenceEntity> items,
    required bool hasAnyCloud,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.smd,
      children: [
        _SectionHeader(
          title: 'Safe Zones',
          count: '${items.length}',
          dotColor: AppColors.info,
          background: AppColors.infoContainer,
        ),
        if (items.isEmpty)
          AppEmptyState(
            icon: hasAnyCloud ? AppIcons.search : AppIcons.geofence,
            title: hasAnyCloud ? 'No matches' : 'No Sade Zones yet',
            message: hasAnyCloud
                ? 'No Safe Zones match your search.'
                : 'Tap New Safe Zone to create one.',
          ),
        for (final g in items)
          GeofenceListTile(
            geofence: g,
            modeName: _conditionFor(g)?.mode?.name,
            onTap: () => _onTileTab(g),
            onEdit: () => _openAddPage(existing: g),
            onDelete: () => _confirmDelete(context, g),
            onMode: () => _openModeDialog(g),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String count;
  final Color dotColor;
  final Color background;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.dotColor,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Text(title, style: AppTextStyles.sectionWithColor(context)),
        InfoPill(
          label: count,
          dotColor: dotColor,
          background: background,
          foreground: AppColors.textPrimary(context),
        ),
      ],
    );
  }
}
