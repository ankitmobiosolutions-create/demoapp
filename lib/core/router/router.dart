import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/products/domain/entities/product.dart';
import '../../features/products/presentation/screens/details.dart';
import '../../features/products/presentation/screens/listing.dart';
import '../../tasks.dart';
import '../theme/theme.dart';

final routerProvider = Provider((ref) {
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const Listing(),
      routes: [
        GoRoute(
          path: 'tasks',
          builder: (context, _) => TaskHomePage(
            isDark: Theme.of(context).brightness == Brightness.dark,
            onThemeChanged: (dark) {
              ref.read(themeProvider.notifier).state =
                  dark ? ThemeMode.dark : ThemeMode.light;
            },
          ),
        ),
        GoRoute(
          path: 'products/:id',
          redirect: (_, state) => state.extra is Product ? null : '/',
          builder: (_, state) => Details(state.extra! as Product),
        ),
      ],
    ),
  ]);
  ref.onDispose(router.dispose);
  return router;
});
