import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lottie/lottie.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';

/// Unified image widget that serves backend-hosted cached images when available,
/// and falls back cleanly to local core shell assets or a safe placeholder.
class AppMediaImage extends StatelessWidget {
  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;
  final Widget? placeholder;
  final Color? color;
  final AlignmentGeometry alignment;

  const AppMediaImage(
    this.source, {
    Key? key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.fallback,
    this.placeholder,
    this.color,
    this.alignment = Alignment.center,
  }) : super(key: key);

  Widget _defaultFallback() {
    if (fallback != null) return fallback!;
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: Colors.white24,
          size: (width != null && width! > 0) ? (width! * 0.45).clamp(16.0, 40.0) : 24.0,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clean = source.trim();
    if (clean.isEmpty) return _defaultFallback();

    final resolvedUrl = RemoteAssetService.instance.resolveUrl(clean);
    if (resolvedUrl != null && resolvedUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: resolvedUrl,
        width: width,
        height: height,
        fit: fit,
        color: color,
        alignment: alignment is Alignment ? alignment as Alignment : Alignment.center,
        placeholder: (ctx, url) =>
            placeholder ??
            SizedBox(
              width: width,
              height: height,
            ),
        errorWidget: (ctx, url, err) => _defaultFallback(),
      );
    }

    return Image.asset(
      clean,
      width: width,
      height: height,
      fit: fit,
      color: color,
      alignment: alignment,
      errorBuilder: (ctx, err, stack) => _defaultFallback(),
    );
  }
}

/// Safe DecorationImage provider supporting both remote cached assets and core bundle assets.
DecorationImage appMediaDecorationImage(
  String source, {
  BoxFit fit = BoxFit.cover,
  AlignmentGeometry alignment = Alignment.center,
}) {
  return DecorationImage(
    image: RemoteAssetService.instance.resolveImageProvider(source),
    fit: fit,
    alignment: alignment,
  );
}

/// Lottie loader supporting remote manifest URLs with safe local asset fallback.
class AppLottieWidget extends StatelessWidget {
  final String source;
  final double? width;
  final double? height;
  final bool repeat;
  final BoxFit? fit;

  const AppLottieWidget(
    this.source, {
    Key? key,
    this.width,
    this.height,
    this.repeat = true,
    this.fit,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final clean = source.trim();
    final remote = RemoteAssetService.instance.resolveUrl(clean);
    if (remote != null && remote.isNotEmpty && remote.endsWith('.json')) {
      return Lottie.network(
        remote,
        width: width,
        height: height,
        repeat: repeat,
        fit: fit,
        errorBuilder: (ctx, err, stack) => Lottie.asset(
          clean,
          width: width,
          height: height,
          repeat: repeat,
          fit: fit,
          errorBuilder: (_, __, ___) => SizedBox(width: width, height: height),
        ),
      );
    }
    return Lottie.asset(
      clean,
      width: width,
      height: height,
      repeat: repeat,
      fit: fit,
      errorBuilder: (_, __, ___) => SizedBox(width: width, height: height),
    );
  }
}
