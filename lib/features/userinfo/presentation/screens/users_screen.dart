import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/users_bloc.dart';
import '../widgets/user_tile.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(checkScroll);
  }

  void checkScroll() {
    if (!mounted || !scroll.hasClients) return;
    if (scroll.position.extentAfter < 420) {
      context.read<UsersBloc>().add(LoadNextPage());
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<UsersBloc>().state;
    final theme = Theme.of(context);
    if (!state.loading && state.hasMore && !state.loadingMore && state.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) checkScroll();
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('People Hub'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: () => context.read<AuthBloc>().add(SignOut()),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final bloc = context.read<UsersBloc>();
            bloc.add(RefreshUsers());
            await bloc.stream.firstWhere((s) => !s.loading);
          },
          child: CustomScrollView(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (state.loading && state.users.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList.builder(
                    itemCount: 8,
                    itemBuilder: (_, __) => Shimmer.fromColors(
                      baseColor: theme.colorScheme.surfaceContainerHighest,
                      highlightColor: theme.colorScheme.surface,
                      child: const Card(child: SizedBox(height: 78)),
                    ),
                  ),
                ),
              if (state.users.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  sliver: SliverList.builder(
                    itemCount: state.users.length,
                    itemBuilder: (_, index) {
                      final user = state.users[index];
                      return UserTile(user: user, onTap: () => context.push('/users/${user.id}'));
                    },
                  ),
                ),
              if (state.error != null)
                SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.wifi_off, size: 42),
                        const SizedBox(height: 12),
                        Text(state.error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: () => context.read<UsersBloc>().add(
                            state.users.isEmpty ? LoadFirstPage() : LoadNextPage(),
                          ),
                          child: const Text('Retry'),
                        ),
                      ]),
                    ),
                  ),
                ),
              if (!state.loading && state.users.isEmpty && state.error == null)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.people_outline, size: 48),
                      Text('No users found'),
                    ]),
                  ),
                ),
              if (state.loadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(20),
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
