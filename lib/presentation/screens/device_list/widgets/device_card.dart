import 'package:flutter/material.dart';

import '../../../../domain/entities/device/device_entity.dart';
import '../../../themes/app_text_styles.dart';
import '../../../themes/app_tokens.dart';
import '../../../themes/colors.dart';
import '../../../utils/app_icons.dart';
import '../../../utils/colour_util.dart';
import '../../../utils/unit_formatter.dart';
import '../../../widgets/app_surfaces.dart';
import '../../../widgets/user_avatar.dart'; // adjust path

class DeviceCard extends StatelessWidget {
  final DeviceEntity device;
  final String currentUserFullName; // unused
  final List deviceAlerts;
  final VoidCallback onTap;
  final VoidCallback? onSettingsTap; // unused
  final VoidCallback? onViewModesTap; // unused

  const DeviceCard({
    super.key,
    required this.device,
    required this.currentUserFullName,
    required this.deviceAlerts,
    required this.onTap,
    this.onSettingsTap,
    this.onViewModesTap,
  });

  bool get _isOnline => device.isOnline ?? false;

  @override
  Widget build(BuildContext context) {
    final secondary = AppColors.textSecondary(context);
    final statusColor = _isOnline ? AppColors.success : AppColors.offline;
    final temp = device.temperature;
    final charging = device.isCharging ?? false;

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Stack(
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---------- Row 1: avatar + name | temp, signal, battery, status
                  Row(
                    children: [
                      UserAvatar(
                        name: device.displayOwnerName,
                        photoUrl: device.displayProfilePhoto,
                        radius: AppSize.avatarSm / 2,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          device.displayOwnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (temp != null) ...[
                        Icon(
                          AppIcons.temperature(temp),
                          size: AppSize.icon,
                          color: temperatureColor(temp),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      _SignalBars(signal: device.signal),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        charging
                            ? AppIcons.charging
                            : AppIcons.battery(device.battery),
                        size: AppSize.icon,
                        color: charging
                            ? AppColors.success
                            : batteryColor(device.battery),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      InfoPill(
                        label: _isOnline ? 'ONLINE' : 'OFFLINE',
                        fontSize: AppTextStyles.nanoSize,
                        dotColor: statusColor,
                        background: AppAlpha.withTint(statusColor),
                        foreground: statusColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // ---------- Row 2: zone | mode
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.address,
                              size: AppSize.iconSm,
                              color: secondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                'Zone : ${device.geoidLocation ?? 'N/A'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.mono.copyWith(
                                  fontSize: 11,
                                  color: secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: InfoPill(
                          label: device.currentMode,
                          background: AppAlpha.withTint(AppColors.info),
                          foreground: AppColors.info,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Severity accent on the left edge
            Positioned(
              left: 0,
              top: AppSpacing.md,
              bottom: AppSpacing.md,
              width: AppSize.stroke * 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: deviceSeverityColor(deviceAlerts),
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(AppSpacing.xs),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  final int? signal;
  const _SignalBars({required this.signal});

  static const _heights = [6.0, 9.0, 12.0, 15.0];
  static const _barWidth = 3.0;

  @override
  Widget build(BuildContext context) {
    final filled = UnitFormatter.signalBarsFilled(signal);
    final active = signalColor(signal);
    final inactive = AppAlpha.withAlpha(
      AppColors.textSecondary(context),
      AppAlpha.fill,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (i) {
        return Container(
          width: _barWidth,
          height: _heights[i],
          margin: EdgeInsets.only(left: i == 0 ? 0 : AppSpacing.xs / 2),
          decoration: BoxDecoration(
            color: i < filled ? active : inactive,
            borderRadius: AppRadius.smAll,
          ),
        );
      }),
    );
  }
}
