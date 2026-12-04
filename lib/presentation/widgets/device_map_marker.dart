import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import 'user_avatar.dart';

/// Pin with a user avatar. Use directly, or via [DeviceMapMarker.marker]
/// inside a flutter_map MarkerLayer.
class DeviceMapMarker extends StatelessWidget {
  static const double width = 54;
  static const double height = 64;

  final String? name;
  final String? photoUrl;
  final Color color;
  final VoidCallback? onTap;
  final double radius;

  const DeviceMapMarker({
    super.key,
    required this.name,
    required this.color,
    this.photoUrl,
    this.onTap,
    this.radius = 12,
  });

  /// Ready-made flutter_map Marker (pin tip sits on [point]).
  static Marker marker({
    required LatLng point,
    required String? name,
    required Color color,
    String? photoUrl,
    VoidCallback? onTap,
  }) => Marker(
    point: point,
    width: width,
    height: height,
    alignment: Alignment.center,
    child: DeviceMapMarker(
      name: name,
      photoUrl: photoUrl,
      color: color,
      onTap: onTap,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    final hasInitials = UserAvatar.initialsOf(name).isNotEmpty;
    // Circle border only when a letter is shown (no photo)
    final showInnerBorder = !hasPhoto && hasInitials;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: showInnerBorder ? Colors.white : Colors.transparent,
                  width: 1,
                ),
              ),
              child: UserAvatar(
                name: name,
                photoUrl: photoUrl,
                radius: radius,
                backgroundColor: color,
                textColor: Colors.white,
              ),
            ),
          ),
          CustomPaint(size: const Size(12, 8), painter: _TailPainter(color)),
        ],
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  final Color color;
  const _TailPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TailPainter old) => old.color != color;
}
