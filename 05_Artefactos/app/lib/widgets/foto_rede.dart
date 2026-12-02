import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Fotografia do servidor que fica guardada no telemóvel depois de vista uma vez,
/// para continuar a aparecer sem internet (modo offline).
class FotoRede extends StatelessWidget {
  final String url;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  const FotoRede(this.url, {super.key, this.fit, this.width, this.height, this.errorBuilder});

  @override
  Widget build(BuildContext context) => CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        width: width,
        height: height,
        fadeInDuration: const Duration(milliseconds: 200),
        errorWidget: (ctx, _, erro) =>
            errorBuilder?.call(ctx, erro, null) ?? const Icon(Icons.broken_image_outlined),
      );
}
