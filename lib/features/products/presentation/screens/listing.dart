import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/theme.dart';
import '../providers/catalog.dart';
import '../widgets/product_tile.dart';

class Listing extends ConsumerStatefulWidget {
  const Listing({super.key});

  @override
  ConsumerState<Listing> createState() => _ListingState();
}

class _ListingState extends ConsumerState<Listing> {
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(checkPage);
  }

  void checkPage() {
    if (!mounted || !scroll.hasClients) return;
    final state = ref.read(catalogProvider);
    if (state.error == null && scroll.position.extentAfter < prefetchDistance) {
      ref.read(catalogProvider.notifier).next();
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(catalogProvider);
    final controller = ref.read(catalogProvider.notifier);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final initial = state.busy && state.items.isEmpty;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    if (!state.busy && state.more && state.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => checkPage());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          IconButton(
            tooltip: 'My Tasks',
            icon: const Icon(Icons.checklist_rounded),
            onPressed: () => context.push('/tasks'),
          ),
          IconButton(
            tooltip: dark ? 'Light mode' : 'Dark mode',
            icon: Icon(dark ? Icons.light_mode : Icons.dark_mode_outlined),
            onPressed: () {
              ref.read(themeProvider.notifier).state =
                  dark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: CustomScrollView(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (initial || state.items.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(inset),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: maxTileWidth * scale.clamp(1, 3),
                      mainAxisExtent: 168 + 124 * scale,
                      mainAxisSpacing: inset,
                      crossAxisSpacing: inset,
                    ),
                    itemCount: initial ? pageSize : state.items.length,
                    itemBuilder: (_, index) {
                      if (initial) {
                        return Shimmer.fromColors(
                          baseColor: theme.colorScheme.surfaceContainerHighest,
                          highlightColor: theme.colorScheme.surface,
                          child: const Card(margin: EdgeInsets.zero),
                        );
                      }
                      return ProductTile(state.items[index]);
                    },
                  ),
                ),
              if (!initial && (state.error != null || state.items.isEmpty))
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(inset),
                    child: Column(children: [
                      Icon(state.error == null
                          ? Icons.inventory_2_outlined
                          : Icons.cloud_off_outlined),
                      Text(state.error ?? 'No products available',
                          textAlign: TextAlign.center),
                      FilledButton.tonal(
                        onPressed: state.error == null ? controller.refresh : controller.retry,
                        child: Text(state.error == null ? 'Refresh' : 'Retry'),
                      ),
                    ]),
                  ),
                ),
              if (state.busy && !initial)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(inset),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
