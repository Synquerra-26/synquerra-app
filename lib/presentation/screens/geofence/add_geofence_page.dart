import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/app_logger.dart';
import '../../../data/datasources/graphql/mode_conditions_query.dart';
import '../../../domain/entities/geofence/geofence_entity.dart';
import '../../../domain/entities/geofence_mode/mode_condition_entity.dart';
import '../../app/app_router.dart';
import '../../blocs/geofence/geofence_bloc.dart';
import '../../blocs/mode_condition/mode_condition_bloc.dart';
import '../../themes/app_tokens.dart';
import '../../themes/colors.dart';
import '../../utils/colour_util.dart' as colour_utils;
import '../../widgets/app_button.dart';
import '../../widgets/app_motion_widgets.dart';
import '../../widgets/app_overlays.dart';
import 'utils/map_bounds_util.dart';
import 'widgets/geofence_address_section.dart';
import 'widgets/geofence_area_card.dart';
import 'widgets/geofence_details_card.dart';
import 'widgets/geofence_mode_dropdown_field.dart';

class AddGeofencePage extends StatefulWidget {
  final String deviceId;
  final String carrier;
  final LatLng initialCenter;
  final GeofenceEntity? existing;
  final ModeConditionEntity? existingCondition;

  const AddGeofencePage({
    super.key,
    required this.deviceId,
    required this.carrier,
    required this.initialCenter,
    this.existing,
    this.existingCondition,
  });

  @override
  State<AddGeofencePage> createState() => _AddGeofencePageState();
}

class _AddGeofencePageState extends State<AddGeofencePage> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.existing?.geofenceName ?? '',
  );
  late bool _isActive = widget.existing?.isActive ?? true;
  late Color _selectedColor;
  List<Coordinate>? _coordinates;
  String? _modeId;
  bool _savingMode = false;
  String get _conditionType => widget.existing?.isSyncToDevice == true
      ? ModeConditionType.deviceGeofence
      : ModeConditionType.geofence;

  bool get _isEditing => widget.existing != null;
  late final _addressFields = GeofenceAddressFields(
    address: widget.existing?.address,
    locality: widget.existing?.locality,
    block: widget.existing?.block,
    district: widget.existing?.district,
    state: widget.existing?.state,
    postcode: widget.existing?.postcode,
    country: widget.existing?.country,
    landmark: widget.existing?.landmark,
  );

  @override
  void initState() {
    super.initState();
    _coordinates = widget.existing?.coordinates;
    _selectedColor = widget.existing != null
        ? colour_utils.colorFromHex(widget.existing!.geofenceColor)
        : AppColors.info;
    _modeId = widget.existingCondition?.modeId;
    context.read<ModeConditionBloc>().add(
      ModeConditionLoadModes(_conditionType),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressFields.dispose();
    super.dispose();
  }

  void _saveMode(GeofenceEntity geofence) {
    final bloc = context.read<ModeConditionBloc>();
    final existing = widget.existingCondition;
    final config = {'geofence_id': geofence.id};

    setState(() => _savingMode = true);

    if (existing != null) {
      bloc.add(
        ModeConditionUpdate(
          conditionId: existing.id,
          deviceId: widget.deviceId,
          modeId: _modeId!,
          conditionType: _conditionType,
          config: config,
        ),
      );
    } else {
      bloc.add(
        ModeConditionCreate(
          deviceId: widget.deviceId,
          modeId: _modeId!,
          conditionType: _conditionType,
          config: config,
        ),
      );
    }
  }

  // TODO(logic): route name should come from AppRoutes.
  Future<void> _openMapPicker() async {
    final existingPoints = _coordinates
        ?.map((c) => LatLng(c.lat, c.lng))
        .toList();
    final center = centroidOf(existingPoints ?? []) ?? widget.initialCenter;

    final result = await Navigator.pushNamed<List<Coordinate>>(
      context,
      '/geofence-map-picker',
      arguments: GeofenceMapPickerArgs(
        initialCenter: center,
        initialPoints: _coordinates,
      ),
    );
    if (result != null) {
      setState(() => _coordinates = result);
      AppLogger.d('AddGeofencePage', 'Got ${result.length} coordinates');
    }
  }

  void _onSave() {
    if (!_formKey.currentState!.validate()) return;

    if (_coordinates == null) {
      AppSnackBar.info(context, 'Please pick geofence area on map.');
      return;
    }

    if (_isEditing) {
      context.read<GeofenceBloc>().add(
        GeofenceEdit(
          deviceId: widget.deviceId,
          id: widget.existing!.id,
          carrier: widget.carrier,
          name: _nameController.text.trim(),
          isActive: _isActive,
          coordinates: _coordinates!,
          color: colour_utils.hexFromColor(_selectedColor),
          geofenceNumber: widget.existing!.geofenceNumber,
          locality: _addressFields.locality,
          block: _addressFields.block,
          district: _addressFields.district,
          state: _addressFields.state,
          postcode: _addressFields.postcode,
          country: _addressFields.country,
          landmark: _addressFields.landmark,
          address: _addressFields.address,
        ),
      );
    } else {
      context.read<GeofenceBloc>().add(
        GeofenceCreate(
          deviceId: widget.deviceId,
          carrier: widget.carrier,
          name: _nameController.text.trim(),
          isActive: _isActive,
          coordinates: _coordinates!,
          color: colour_utils.hexFromColor(_selectedColor),
          locality: _addressFields.locality,
          block: _addressFields.block,
          district: _addressFields.district,
          state: _addressFields.state,
          postcode: _addressFields.postcode,
          country: _addressFields.country,
          landmark: _addressFields.landmark,
          address: _addressFields.address,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ModeConditionBloc, ModeConditionState>(
      listener: (context, state) {
        if (!_savingMode) return; // ignore mode-list loading events
        if (state is ModeConditionCreated || state is ModeConditionUpdated) {
          _savingMode = false;
          Navigator.pop(
            context,
          ); // list page already shows "Trigger mode saved."
        } else if (state is ModeConditionOperationError) {
          _savingMode = false;
          AppSnackBar.error(
            context,
            'Safe Zone saved, but its trigger mode could not be saved. '
            'You will be asked to set it again.',
          );
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_isEditing ? 'Edit Zone' : 'New Zone')),
        body: BlocConsumer<GeofenceBloc, GeofenceState>(
          listener: (context, state) {
            if (state is GeofenceCreated) {
              AppSnackBar.success(
                context,
                '${state.geofence.geofenceName} created successfully.',
              );
              _saveMode(state.geofence); // pop happens after mode result
            } else if (state is GeofenceEdited) {
              AppSnackBar.success(
                context,
                '${state.geofence.geofenceName} updated successfully.',
              );
              final unchanged =
                  widget.existingCondition != null &&
                  _modeId == widget.existingCondition!.modeId;
              if (unchanged) {
                Navigator.pop(context);
              } else {
                _saveMode(state.geofence);
              }
            } else if (state is GeofenceOperationError) {
              AppSnackBar.error(context, state.message);
            }
          },
          builder: (context, state) {
            final isLoading = state is GeofenceOperationLoading || _savingMode;

            return Form(
              key: _formKey,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: AppSpacing.mdAll,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    GeofenceDetailsCard(
                      controller: _nameController,
                      addressFields: _addressFields,
                      isActive: _isActive,
                      onActiveChanged: (v) => setState(() => _isActive = v),
                      modeField: GeofenceModeDropdownField(
                        conditionType: _conditionType,
                        value: _modeId,
                        onChanged: (v) => setState(() => _modeId = v),
                      ),
                    ).entrance(context, index: 0),
                    GeofenceAreaCard(
                      coordinates: _coordinates,
                      color: _selectedColor,
                      onColorChanged: (c) => setState(() => _selectedColor = c),
                      onOpenMap: _openMapPicker,
                    ).entrance(context, index: 1),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: AppButton(
                        label: _isEditing ? 'Update Zone' : 'Save Zone',
                        isLoading: isLoading,
                        onPressed: _onSave,
                      ),
                    ).entrance(context, index: 2),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
