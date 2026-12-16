import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';

class UserSplashScreen extends StatelessWidget {
  const UserSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AuthBloc>().state;
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.people_alt_rounded, size: 78, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 18),
          Text('People Hub', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          if (status.status == AuthStatus.checking) const CircularProgressIndicator(),
          if (status.status == AuthStatus.error) ...[
            Text(status.message ?? 'Unable to check session'),
            TextButton(
              onPressed: () => context.read<AuthBloc>().add(CheckSession()),
              child: const Text('Retry'),
            ),
          ],
        ]),
      ),
    );
  }
}
