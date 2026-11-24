import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/entities/geofence/geofence_entity.dart';
import '../../../themes/app_text_styles.dart';
import '../../../themes/app_tokens.dart';
import '../../../themes/colors.dart';
import '../../../utils/app_icons.dart';
import '../../../widgets/app_surfaces.dart';
import 'geofence_list_tile.dart';

/// "Smart Safe Places" section: the geofences already on the device, plus one
/// add button. No slot numbers or empty placeholders are shown.
class DeviceGeofenceSlots extends StatelessWidget {
  final List<GeofenceEntity> geofences;

  /// False when every safe place is used (the add tile is shown disabled).
  final bool canAdd;
  final String? Function(GeofenceEntity) modeNameFor;
  final VoidCallback onAdd;
  final void Function(GeofenceEntity) onTap;
  final void Function(GeofenceEntity) onEdit;
  final void Function(GeofenceEntity) onDelete;
  final void Function(GeofenceEntity) onMode;
  final void Function(GeofenceEntity) onUnassign;

  const DeviceGeofenceSlots({
    super.key,
    required this.geofences,
    required this.canAdd,
    required this.modeNameFor,
    required this.onAdd,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onMode,
    required this.onUnassign,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.smd,
      children: [
        for (final g in geofences)
          GeofenceListTile(
            geofence: g,
            modeName: modeNameFor(g),
            onTap: () => onTap(g),
            onEdit: () => onEdit(g),
            onDelete: () => onDelete(g),
            onMode: () => onMode(g),
            onUnassign: () => onUnassign(g),
          ),
        if (canAdd) _AddSafePlaceTile(onTap: onAdd),
      ],
    );
  }
}

class _AddSafePlaceTile extends StatelessWidget {
  final VoidCallback onTap;

  const _AddSafePlaceTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: AppSpacing.mdAll,
            child: Row(
              spacing: AppSpacing.smd,
              children: [
                IconTile(
                  icon: AppIcons.add,
                  circle: true,
                  background: AppColors.primary(context),
                  foreground: AppColors.onPrimary(context),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add to Smart Safe Places',
                        style: AppTextStyles.sectionWithColor(context),
                      ),
                      Text(
                        'Choose from your general geofences',
                        style: AppTextStyles.metaWithColor(context),
                      ),
                    ],
                  ),
                ),
                Icon(
                  AppIcons.chevron,
                  size: AppSize.icon,
                  color: AppColors.primary(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
