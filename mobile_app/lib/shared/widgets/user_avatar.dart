import 'package:flutter/material.dart';

import 'package:mobile_app/core/config/api_constants.dart';

/// A [CircleAvatar] that loads a profile image from the server.
///
/// Falls back to a person icon if the URL is null, empty, or fails to load.
/// Eliminates the broken-image state that occurs when [NetworkImage] errors
/// are not handled by [CircleAvatar.backgroundImage].
class UserAvatar extends StatelessWidget {
  /// Relative selfie path as stored in the DB (e.g. `uploads/abc.jpg`).
  /// Pass `null` to show the fallback icon immediately.
  final String? selfiePath;

  /// Radius of the circle. Defaults to 24.
  final double radius;

  /// Icon shown when no image is available. Defaults to [Icons.person].
  final IconData fallbackIcon;

  /// Size of the fallback icon. Defaults to [radius].
  final double? iconSize;

  const UserAvatar({
    super.key,
    required this.selfiePath,
    this.radius = 24,
    this.fallbackIcon = Icons.person,
    this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final effectiveIconSize = iconSize ?? radius;

    if (selfiePath == null || selfiePath!.isEmpty) {
      return _fallback(cs, effectiveIconSize);
    }

    final url = ApiConstants.getUploadedFileUrl(selfiePath!);

    return CircleAvatar(
      radius: radius,
      backgroundColor: cs.primary.withValues(alpha: 0.1),
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallbackIcon(cs, effectiveIconSize),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return SizedBox(
              width: radius * 2,
              height: radius * 2,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _fallback(ColorScheme cs, double size) => CircleAvatar(
        radius: radius,
        backgroundColor: cs.primary.withValues(alpha: 0.1),
        child: _fallbackIcon(cs, size),
      );

  Widget _fallbackIcon(ColorScheme cs, double size) =>
      Icon(fallbackIcon, color: cs.primary, size: size);
}
