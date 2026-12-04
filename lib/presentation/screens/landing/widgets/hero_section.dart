import 'package:flutter/material.dart';
import '../../../themes/app_text_styles.dart';
import '../../../themes/app_tokens.dart';
import '../../../themes/colors.dart';
import '../../../utils/date_time_formatter.dart';
import '../../../utils/unit_formatter.dart';
import '../../../widgets/app_motion_widgets.dart';
import '../../../widgets/app_surfaces.dart';
import '../../../widgets/user_avatar.dart';
import '../../../../domain/entities/analytics/analytics_entity.dart';
import '../../../../domain/entities/device/device_entity.dart';

class HeroSection extends StatelessWidget {
  final DeviceEntity device;
  final AnalyticsEntity? latest;

  const HeroSection({super.key, required this.device, this.latest});

  @override
  Widget build(BuildContext context) {
    final name = device.displayOwnerName;
    final firstName = name.isEmpty ? name : name.split(RegExp(r'\s+')).first;
    final isOnline = device.isOnline ?? false;
    final onP = AppColors.onPrimary(context);
    final soft = AppAlpha.withAlpha(onP, AppAlpha.strong);
    final pillBg = AppAlpha.withAlpha(onP, AppAlpha.fill);
    final speed = latest?.speed;
    final moving = (speed ?? 0) > 0;

    final address = latest?.userAddress ?? 'Address Unavailable';
    final updated = latest?.deviceTimestamp != null
        ? 'Updated ${DateTimeFormatter.formatRelativeTime(latest!.deviceTimestamp)}'
        : 'Awaiting first fix';

    return AnimatedOpacity(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppMotion.base,
      opacity: isOnline ? 1 : 1 - AppAlpha.disabled,
      child: Container(
        padding: AppSpacing.mdAll,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient(context),
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadow.glow(AppColors.primary(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: AppSpacing.xsAll,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: pillBg, width: AppSize.stroke),
                  ),
                  child: UserAvatar(
                    name: name,
                    photoUrl: device.displayProfilePhoto,
                    radius: AppSize.avatarLg / 2,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              firstName,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleWithColor(
                                context,
                                color: onP,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Icon(
                            Icons.circle,
                            size: AppSize.dot,
                            color: isOnline ? AppColors.success : soft,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            isOnline ? 'Online' : 'Offline',
                            style: AppTextStyles.metaWithColor(
                              context,
                              color: onP,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      Text(
                        latest?.modeName ?? 'Unknown Mode',
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyWithColor(
                          context,
                          color: soft,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          InfoPill(
                            label: speed != null
                                ? UnitFormatter.formatSpeed(speed, decimals: 0)
                                : '—',
                            icon: Icons.speed_rounded,
                            background: pillBg,
                            foreground: onP,
                          ),
                          InfoPill(
                            label: moving ? 'Travelling' : 'Stationary',
                            icon: moving
                                ? Icons.directions_walk_rounded
                                : Icons.pause_circle_outline_rounded,
                            background: pillBg,
                            foreground: onP,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, thickness: 1, color: pillBg),
            const SizedBox(height: AppSpacing.md),
            // Address + last updated (replaces the alert row)
            Row(
              children: [
                IconTile(
                  icon: Icons.location_on_rounded,
                  background: pillBg,
                  foreground: onP,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedText(
                        address,
                        style: AppTextStyles.bodyWithColor(
                          context,
                          color: onP,
                        ).copyWith(fontWeight: FontWeight.w600),
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      AnimatedText(
                        updated,
                        style: AppTextStyles.metaWithColor(
                          context,
                          color: soft,
                        ),
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
