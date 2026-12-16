import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../constants/catalog.dart';

class Photo extends StatelessWidget {
  const Photo(this.url, {super.key});
  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return const Icon(Icons.image_not_supported_outlined);
    return ClipRRect(
      borderRadius: BorderRadius.circular(inset),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}
