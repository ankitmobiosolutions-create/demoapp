import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/user_details_bloc.dart';

class UserDetailsScreen extends StatelessWidget {
  const UserDetailsScreen({required this.userId, super.key});
  final int userId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<UserDetailsBloc>().state;
    final user = state.user;
    return Scaffold(
      appBar: AppBar(title: const Text('User details')),
      body: SafeArea(
        child: state.loading
            ? const Center(child: CircularProgressIndicator())
            : state.error != null
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.error_outline, size: 50),
                      const SizedBox(height: 12),
                      Text(state.error!),
                      FilledButton.tonal(
                        onPressed: () => context.read<UserDetailsBloc>().add(FetchUserDetails(userId)),
                        child: const Text('Retry'),
                      ),
                    ]),
                  )
                : user == null
                    ? const Center(child: Text('User not found'))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 650),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  Align(
                                    child: CircleAvatar(
                                      radius: 55,
                                      child: user.image.isEmpty
                                          ? const Icon(Icons.person, size: 52)
                                          : ClipOval(
                                              child: CachedNetworkImage(
                                                imageUrl: user.image,
                                                width: 110,
                                                height: 110,
                                                fit: BoxFit.cover,
                                                errorWidget: (_, __, ___) => const Icon(Icons.person, size: 52),
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                  Text(user.fullName, textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.headlineSmall),
                                  const SizedBox(height: 24),
                                  _InfoRow(icon: Icons.email_outlined, label: 'Email', value: user.email),
                                  _InfoRow(icon: Icons.phone_outlined, label: 'Phone', value: user.phone),
                                  _InfoRow(icon: Icons.person_outline, label: 'Gender', value: user.gender),
                                  _InfoRow(icon: Icons.location_on_outlined, label: 'Address', value: user.address),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              Text(value.isEmpty ? 'Not available' : value),
            ]),
          ),
        ]),
      );
}
