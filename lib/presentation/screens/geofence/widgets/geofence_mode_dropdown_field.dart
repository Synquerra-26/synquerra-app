import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../domain/entities/geofence_mode/geofence_mode_entity.dart';
import '../../../blocs/mode_condition/mode_condition_bloc.dart';
import '../../../themes/app_text_styles.dart';
import '../../../themes/app_tokens.dart';
import '../../../widgets/app_dropdown_field.dart';

/// Required trigger-mode dropdown for the add/edit geofence page.
/// Expects the modes for [conditionType] to be loaded via
/// `ModeConditionLoadModes(conditionType)` by the parent.
class GeofenceModeDropdownField extends StatelessWidget {
  final String conditionType;
  final String? value;
  final ValueChanged<String?> onChanged;

  const GeofenceModeDropdownField({
    super.key,
    required this.conditionType,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ModeConditionBloc, ModeConditionState>(
      buildWhen: (_, s) => s is ModeConditionLoaded,
      builder: (context, state) {
        final ready =
            state is ModeConditionLoaded &&
            state.modesCategory == conditionType;
        final modes = state is ModeConditionLoaded && ready
            ? state.modes
            : const <GeofenceModeEntity>[];

        final selected = modes.where((m) => m.id == value).firstOrNull;

        final label = !ready
            ? 'Trigger mode (loading...)'
            : modes.isEmpty
            ? 'No modes available'
            : 'Trigger mode';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            AppDropdownField<String>(
              label: label,
              value: value,
              items: [for (final m in modes) m.id],
              itemLabel: (id) => modes.firstWhere((m) => m.id == id).name,
              onChanged: ready && modes.isNotEmpty ? onChanged : (_) {},
              validator: (v) => v == null ? 'Select a trigger mode' : null,
            ),
            if (selected != null)
              Text(
                selected.displayDescription,
                style: AppTextStyles.metaWithColor(context),
              ),
          ],
        );
      },
    );
  }
}
