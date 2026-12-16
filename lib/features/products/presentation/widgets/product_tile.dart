import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/catalog.dart';
import '../../../../core/widgets/photo.dart';
import '../../domain/entities/product.dart';

class Offer extends StatelessWidget {
  const Offer(this.product, {super.key});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '\$${product.price.toStringAsFixed(2)}',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text('★ ${product.rating.toStringAsFixed(1)}',
            style: theme.textTheme.labelMedium),
      ],
    );
  }
}

class ProductTile extends StatelessWidget {
  const ProductTile(this.product, {super.key});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/products/${product.id}', extra: product),
        child: Padding(
          padding: const EdgeInsets.all(gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(fit: StackFit.expand, children: [
                  Hero(tag: product.id, child: Photo(product.thumbnail)),
                  Align(
                    alignment: Alignment.topLeft,
                    child: Badge(
                      backgroundColor: theme.colorScheme.primary,
                      textColor: theme.colorScheme.onPrimary,
                      label: Text('-${product.discount.toStringAsFixed(1)}%'),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: gap),
              Text(product.title,
                  style: theme.textTheme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: gap),
              Offer(product),
            ],
          ),
        ),
      ),
    );
  }
}
