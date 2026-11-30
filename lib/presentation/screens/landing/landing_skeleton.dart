import 'package:flutter/material.dart';
import '../../themes/app_tokens.dart';
import '../../themes/colors.dart';
import '../../widgets/app_surfaces.dart';

/// Shared building blocks, handed out by [SkeletonPulse] on every frame.
class SkeletonPalette {
  final Color base; // grey pulse for blocks on white cards
  final Color onGradient; // translucent pulse for blocks on the hero gradient
  const SkeletonPalette(this.base, this.onGradient);

  Widget block({
    required Color color,
    double? width,
    double height = AppSize.skeletonLine,
    bool circle = false,
    BorderRadius? radius,
  }) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : (radius ?? AppRadius.pillAll),
    ),
  );

  /// Pill-shaped text line, left aligned, as a fraction of the width.
  Widget line(
    double factor, {
    Color? color,
    double height = AppSize.skeletonLine,
  }) => FractionallySizedBox(
    widthFactor: factor,
    alignment: Alignment.centerLeft,
    child: block(color: color ?? base, height: height),
  );

  /// Rounded icon tile, tinted like the real solid tiles.
  Widget tile(Color color) => block(
    color: color,
    width: AppSize.tile,
    height: AppSize.tile,
    radius: AppRadius.mdAll,
  );

  Widget chevron() => block(
    color: base,
    width: AppSize.iconLg,
    height: AppSize.iconLg,
    circle: true,
  );
}

/// Owns the pulse animation and rebuilds [builder] on every tick.
class SkeletonPulse extends StatefulWidget {
  final Widget Function(BuildContext context, SkeletonPalette p) builder;
  const SkeletonPulse({super.key, required this.builder});

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: AppMotion.slow * 3,
  );
  late final Animation<double> _anim = CurvedAnimation(
    parent: _ctrl,
    curve: AppMotion.curve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final t = _anim.value;

        final base = Color.lerp(
          AppColors.surfaceVariant(context),
          AppColors.outlineVariant(context),
          t * AppAlpha.overlay,
        )!;

        final onP = AppColors.onPrimary(context);
        final onGradient = Color.lerp(
          AppAlpha.withAlpha(onP, AppAlpha.fill),
          AppAlpha.withAlpha(onP, AppAlpha.overlay),
          t,
        )!;

        return widget.builder(context, SkeletonPalette(base, onGradient));
      },
    );
  }
}

/// Attention banner: tinted tile, two lines, stacked avatars.
class SkeletonBanner extends StatelessWidget {
  const SkeletonBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      builder: (context, p) {
        const step = AppSize.avatarSm - AppSpacing.sm;
        return AppCard(
          child: Row(
            spacing: AppSpacing.md,
            children: [
              p.tile(AppColors.successContainer),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [p.line(0.7), p.line(0.4)],
                ),
              ),
              SizedBox(
                width: AppSize.avatarSm + step,
                height: AppSize.avatarSm,
                child: Stack(
                  children: [
                    p.block(
                      color: p.base,
                      width: AppSize.avatarSm,
                      height: AppSize.avatarSm,
                      circle: true,
                    ),
                    Positioned(
                      left: step,
                      child: p.block(
                        color: AppColors.primaryContainer(context),
                        width: AppSize.avatarSm,
                        height: AppSize.avatarSm,
                        circle: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Hero: gradient card like the real one.
class SkeletonHero extends StatelessWidget {
  const SkeletonHero({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      builder: (context, p) {
        final g = p.onGradient;
        return Container(
          padding: AppSpacing.mdAll,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient(context),
            borderRadius: AppRadius.lgAll,
            boxShadow: AppShadow.glow(AppColors.primary(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.md,
                children: [
                  p.block(
                    color: g,
                    width: AppSize.avatarLg,
                    height: AppSize.avatarLg,
                    circle: true,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: [
                        // Name — online status
                        Row(
                          spacing: AppSpacing.md,
                          children: [
                            Expanded(
                              flex: 3,
                              child: p.block(color: g, height: AppSize.icon),
                            ),
                            Expanded(child: p.block(color: g)),
                          ],
                        ),
                        // Mode
                        p.line(0.35, color: g),
                        // Speed pill, movement pill
                        Row(
                          spacing: AppSpacing.sm,
                          children: [
                            Expanded(
                              flex: 3,
                              child: p.block(color: g, height: AppSize.iconLg),
                            ),
                            Expanded(
                              flex: 4,
                              child: p.block(color: g, height: AppSize.iconLg),
                            ),
                            const Spacer(flex: 2),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Alert line, full width
              Row(
                spacing: AppSpacing.sm,
                children: [
                  p.block(
                    color: g,
                    width: AppSize.icon,
                    height: AppSize.icon,
                    circle: true,
                  ),
                  Expanded(child: p.line(0.6, color: g)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

enum SkeletonTile { success, primary, info }

/// Collapsible card: tinted tile, title line, chevron.
class SkeletonCollapsible extends StatelessWidget {
  final SkeletonTile kind;
  const SkeletonCollapsible({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      builder: (context, p) {
        final color = switch (kind) {
          SkeletonTile.success => AppColors.successContainer,
          SkeletonTile.primary => AppColors.primaryContainer(context),
          SkeletonTile.info => AppColors.infoContainer,
        };
        return AppCard(
          child: Row(
            spacing: AppSpacing.smd,
            children: [
              p.tile(color),
              Expanded(child: p.line(0.5)),
              p.chevron(),
            ],
          ),
        );
      },
    );
  }
}

/// Full-page skeleton, used only for [LandingInitial].
class LandingSkeleton extends StatelessWidget {
  const LandingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.smd,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: const Column(
        spacing: AppSpacing.md,
        children: [
          SkeletonBanner(),
          SkeletonHero(),
          SkeletonCollapsible(kind: SkeletonTile.success), // status
          SkeletonCollapsible(kind: SkeletonTile.primary), // schedule
          SkeletonCollapsible(kind: SkeletonTile.info), // activity
        ],
      ),
    );
  }
}
