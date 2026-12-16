import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/catalog_failure.dart';
import '../../../../core/network/client.dart';
import '../../data/datasources/product_api.dart';
import '../../data/repositories/api_products.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/products.dart';
import '../../domain/usecases/load_products.dart';

final productsProvider = Provider<Products>((ref) {
  final client = createClient();
  ref.onDispose(() => client.close(force: true));
  return ApiProducts(ProductApi(client));
});

final catalogProvider = StateNotifierProvider<CatalogController, Catalog>((ref) {
  return CatalogController(LoadProducts(ref.watch(productsProvider)));
});

class Catalog {
  const Catalog({
    this.items = const [],
    this.offset = 0,
    this.more = true,
    this.busy = false,
    this.error,
    this.refreshFailed = false,
  });

  final List<Product> items;
  final int offset;
  final bool more, busy, refreshFailed;
  final String? error;
}

class CatalogController extends StateNotifier<Catalog> {
  CatalogController(this.load) : super(const Catalog()) {
    unawaited(next());
  }

  final LoadProducts load;

  Future<void> refresh() => next(reset: true);

  Future<void> retry() => next(reset: state.refreshFailed);

  Future<void> next({bool reset = false}) async {
    final old = state;
    if (old.busy || (!reset && !old.more)) return;
    final skip = reset ? 0 : old.offset;
    state = Catalog(
      items: old.items,
      offset: old.offset,
      more: old.more,
      busy: true,
    );
    try {
      final page = await load(skip);
      if (!mounted) return;
      final unique = {
        if (!reset) for (final item in old.items) item.id: item,
        for (final item in page.products) item.id: item,
      };
      final offset = skip + page.products.length;
      state = Catalog(
        items: List.unmodifiable(unique.values),
        offset: offset,
        more: page.products.isNotEmpty && offset < page.total,
      );
    } on CatalogFailure catch (failure) {
      if (!mounted) return;
      state = Catalog(
        items: old.items,
        offset: old.offset,
        more: old.more,
        error: failure.message,
        refreshFailed: reset,
      );
    }
  }
}
