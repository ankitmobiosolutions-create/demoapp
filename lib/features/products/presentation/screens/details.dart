import 'package:flutter/material.dart';

import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/photo.dart';
import '../../domain/entities/product.dart';
import '../widgets/product_tile.dart';

class Details extends StatelessWidget {
  const Details(this.product, {super.key});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final available = product.stock > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Product details')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(inset),
              children: [
                AspectRatio(
                  aspectRatio: 1.2,
                  child: Hero(tag: product.id, child: Photo(product.image)),
                ),
                const SizedBox(height: inset),
                Text(product.category.replaceAll('-', ' ').toUpperCase(),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    )),
                Text(product.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: gap),
                Offer(product),
                Wrap(spacing: inset, children: [
                  Text('${product.discount.toStringAsFixed(2)}% off'),
                  Text.rich(TextSpan(children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Icon(Icons.circle,
                          size: gap,
                          color: available ? success : theme.colorScheme.error),
                    ),
                    TextSpan(
                      text: available ? '  ${product.stock} in stock' : '  Sold out',
                    ),
                  ])),
                ]),
                const Divider(height: inset * 2),
                Text(product.description, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
