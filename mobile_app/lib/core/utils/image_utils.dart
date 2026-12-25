import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// An image prepared for upload.
class PreparedImage {
  const PreparedImage(this.bytes, this.extension);

  final Uint8List bytes;

  /// Extension of [bytes]: `webp`, or `jpg` when WebP was unavailable.
  final String extension;

  String get mimeSubtype => extension == 'webp' ? 'webp' : 'jpeg';
}

/// Prepares images before they are uploaded.
///
/// The rule, measured on the plugin rather than assumed:
///   1. resize first so the longest side lands on [maxLongSide] — pixel count
///      is the biggest lever on file size;
///   2. then encode WebP at [webpQuality];
///   3. never upload the untouched camera file.
///
/// The target size is computed here instead of passing a fixed
/// `minWidth`/`minHeight`: the plugin scales by
/// `max(1, min(srcW / minWidth, srcH / minHeight))`, so the side that needs the
/// least shrinking lands exactly on its minimum and the other side overshoots
/// it. A 4000x2327 photo asked for 640x480 comes back 826x480 — the plugin's own
/// integration test asserts exactly that. Passing the aspect-correct target
/// makes both sides land where they should.
///
/// Works on every platform because it takes and returns bytes: no `dart:io`
/// file, no temporary directory.
class ImageUtils {
  ImageUtils._();

  /// Longest side of the uploaded image, in pixels.
  static const int maxLongSide = 1024;

  /// WebP quality. 100 does not mean "best quality" here: Android's encoder
  /// treats WebP at quality 100 as a lossless encode, and the file grows
  /// several times larger than the source.
  static const int webpQuality = 80;

  /// Under this size and resolution, re-encoding only costs work.
  static const int skipBelowBytes = 120 * 1024;

  /// Returns the bytes to upload, or `null` when the original is already small
  /// enough (or compression failed) and should be sent untouched.
  static Future<PreparedImage?> prepare(Uint8List source) async {
    if (source.isEmpty) return null;
    try {
      final codec = await ui.instantiateImageCodec(source);
      final frame = await codec.getNextFrame();
      final width = frame.image.width;
      final height = frame.image.height;
      frame.image.dispose();
      codec.dispose();

      final longest = math.max(width, height);
      if (longest <= maxLongSide && source.lengthInBytes <= skipBelowBytes) {
        return null;
      }

      final scale = math.min(1.0, maxLongSide / longest);
      final targetWidth = math.max(1, (width * scale).round());
      final targetHeight = math.max(1, (height * scale).round());

      final webp = await FlutterImageCompress.compressWithList(
        source,
        minWidth: targetWidth,
        minHeight: targetHeight,
        quality: webpQuality,
        format: CompressFormat.webp,
        keepExif: false,
      );
      if (webp.isNotEmpty && webp.length < source.lengthInBytes) {
        return PreparedImage(webp, 'webp');
      }

      // WebP is unsupported on macOS and can fail on old Android encoders.
      final jpeg = await FlutterImageCompress.compressWithList(
        source,
        minWidth: targetWidth,
        minHeight: targetHeight,
        quality: 85,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (jpeg.isNotEmpty && jpeg.length < source.lengthInBytes) {
        return PreparedImage(jpeg, 'jpg');
      }
      return null;
    } catch (e) {
      debugPrint('Image compression error: $e');
      return null;
    }
  }
}
