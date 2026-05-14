import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../services/places_image_service.dart';

/// Drop-in replacement for Image.asset() that auto-fetches a Google Places photo.
/// Falls back to [fallbackAsset] if the API returns nothing.
class PlaceImage extends StatelessWidget {
  final String placeName;
  final String? fallbackAsset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const PlaceImage({
    super.key,
    required this.placeName,
    this.fallbackAsset,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: PlacesImageService.instance.fetchPhotoUrl(placeName),
      builder: (context, snap) {
        Widget child;

        if (snap.connectionState != ConnectionState.done) {
          child = Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(color: Colors.white, width: width, height: height),
          );
        } else if (snap.data != null) {
          child = CachedNetworkImage(
            imageUrl: snap.data!,
            width: width,
            height: height,
            fit: fit,
            placeholder: (_, __) => Container(
              color: Colors.grey[200],
              width: width,
              height: height,
            ),
            errorWidget: (_, __, ___) => _fallback(),
          );
        } else {
          child = _fallback();
        }

        if (borderRadius != null) {
          return ClipRRect(borderRadius: borderRadius!, child: child);
        }
        return child;
      },
    );
  }

  Widget _fallback() {
    if (fallbackAsset != null) {
      return Image.asset(
        fallbackAsset!,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: Colors.grey[200],
        child: const Icon(Icons.image_not_supported, color: Colors.grey, size: 32),
      );
}