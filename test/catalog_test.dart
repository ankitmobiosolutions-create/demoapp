import 'dart:async';

import 'package:demoapp/app.dart';
import 'package:demoapp/core/errors/catalog_failure.dart';
import 'package:demoapp/features/products/data/datasources/product_api.dart';
import 'package:demoapp/features/products/data/models/product_json.dart';
import 'package:demoapp/features/products/data/repositories/api_products.dart';
import 'package:demoapp/features/products/domain/entities/product.dart';
import 'package:demoapp/features/products/domain/repositories/products.dart';
import 'package:demoapp/features/products/domain/usecases/load_products.dart';
import 'package:demoapp/features/products/presentation/providers/catalog.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';

const sample = <String, dynamic>{
  'id': 1,
  'title': 'Canvas bag',
  'category': 'bags',
  'description': 'Recycled cotton',
  'price': 25,
  'rating': 4.5,
  'discountPercentage': 10,
  'stock': 2,
  'thumbnail': '',
};

class QueueProducts implements Products {
  final offsets = <int>[];
  final pending = <Completer<ProductPage>>[];

  @override
  Future<ProductPage> fetch(int skip) {
    offsets.add(skip);
    pending.add(Completer<ProductPage>());
    return pending.last.future;
  }

  void respond(List<int> ids, int total) {
    pending.last.complete((
      products: [for (final id in ids) parseProduct({...sample, 'id': id})],
      total: total,
    ));
  }
}

void main() {
  late QueueProducts api;
  setUp(() => api = QueueProducts());

  test('parses integer prices and falls back to thumbnail', () {
    final product = parseProduct({...sample, 'thumbnail': 'small.png'});
    expect(product.price, 25.0);
    expect(product.image, 'small.png');
    expect(product.rating, 4.5);
  });

  test('repository requests ten rows and translates timeouts', () async {
    final client = Dio();
    addTearDown(() => client.close());
    final requests = <RequestOptions>[];
    client.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add(options);
        if (options.queryParameters['skip'] == 10) {
          handler.reject(DioException(
            requestOptions: options,
            type: DioExceptionType.receiveTimeout,
          ));
          return;
        }
        handler.resolve(Response<Map<String, dynamic>>(
          requestOptions: options,
          data: {
            'products': [sample],
            'total': 11,
          },
        ));
      },
    ));
    final repository = ApiProducts(ProductApi(client));
    final page = await repository.fetch(0);
    expect(requests.single.path, '/products');
    expect(requests.single.queryParameters, {'limit': 10, 'skip': 0});
    expect(page.products.single.title, 'Canvas bag');
    expect(page.total, 11);
    await expectLater(repository.fetch(10), throwsA(isA<CatalogFailure>()));
  });

  test('guards requests, retries the same offset and counts raw rows', () async {
    final controller = CatalogController(LoadProducts(api));
    addTearDown(controller.dispose);
    await controller.next();
    expect(api.offsets, [0]);
    api.respond([1, 2], 4);
    await Future<void>.delayed(Duration.zero);

    final failed = controller.next();
    api.pending.last.completeError(const CatalogFailure('Offline'));
    await failed;
    expect(controller.state.items, hasLength(2));
    expect(controller.state.error, 'Offline');

    final retry = controller.retry();
    api.respond([2, 3], 4);
    await retry;
    await controller.next();
    expect(controller.state.items.map((p) => p.id), [1, 2, 3]);
    expect(api.offsets, [0, 2, 2]);
    expect(controller.state.more, isFalse);

    final refresh = controller.refresh();
    api.respond([5], 1);
    await refresh;
    expect(api.offsets.last, 0);
    expect(controller.state.items.single.id, 5);
  });

  Widget app() => ProviderScope(
        overrides: [productsProvider.overrideWithValue(api)],
        child: const StoreApp(),
      );

  testWidgets('shows loading, empty and refreshed products', (tester) async {
    await tester.pumpWidget(app());
    expect(find.byType(Shimmer), findsWidgets);
    api.respond([], 0);
    await tester.pumpAndSettle();
    expect(find.text('No products available'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.offsets, [0, 0]);
    api.respond([1], 1);
    await tester.pumpAndSettle();
    expect(find.text('Canvas bag'), findsOneWidget);
    await tester.tap(find.text('Canvas bag'));
    await tester.pumpAndSettle();
    expect(find.text('Recycled cotton'), findsOneWidget);
  });

  testWidgets('retries initial errors', (tester) async {
    await tester.pumpWidget(app());
    api.pending.last.completeError(const CatalogFailure('Offline'));
    await tester.pumpAndSettle();
    expect(find.text('Offline'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    api.respond([], 0);
    await tester.pumpAndSettle();
    expect(api.offsets, [0, 0]);
  });
}
