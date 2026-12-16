import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import 'domain/repositories/auth_repository.dart';
import 'domain/usecases/user_usecases.dart';
import 'presentation/bloc/auth_bloc.dart';
import 'presentation/bloc/user_details_bloc.dart';
import 'presentation/bloc/users_bloc.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/screens/splash_screen.dart';
import 'presentation/screens/user_details_screen.dart';
import 'presentation/screens/users_screen.dart';

class UserInfoApp extends StatefulWidget {
  const UserInfoApp({required this.services, super.key});
  final GetIt services;

  @override
  State<UserInfoApp> createState() => _UserInfoAppState();
}

class _UserInfoAppState extends State<UserInfoApp> {
  late final AuthBloc auth;
  late final _AuthRouterRefresh refresh;
  late final GoRouter router;

  @override
  void initState() {
    super.initState();
    auth = AuthBloc(widget.services<AuthRepository>())..add(CheckSession());
    refresh = _AuthRouterRefresh(auth);
    router = GoRouter(
      initialLocation: '/splash',
      refreshListenable: refresh,
      redirect: (context, state) {
        final status = auth.state.status;
        if (status == AuthStatus.checking) return state.uri.path == '/splash' ? null : '/splash';
        if (status == AuthStatus.loggedIn) {
          if (state.uri.path == '/login' || state.uri.path == '/splash') return '/users';
          return null;
        }
        if (status == AuthStatus.loggedOut || status == AuthStatus.error) {
          if (state.uri.path != '/login') return '/login';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/splash', builder: (_, __) => const UserSplashScreen()),
        GoRoute(path: '/login', builder: (_, __) => const UserLoginScreen()),
        GoRoute(path: '/users', builder: (_, __) => BlocProvider(
          create: (_) => UsersBloc(widget.services<LoadUsers>())..add(LoadFirstPage()),
          child: const UsersScreen(),
        ), routes: [
          GoRoute(path: ':id', builder: (_, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');
            if (id == null || id <= 0) {
              return const Scaffold(body: Center(child: Text('Invalid user ID')));
            }
            return BlocProvider(
              create: (_) => UserDetailsBloc(widget.services<LoadUserDetails>())
                ..add(FetchUserDetails(id)),
              child: UserDetailsScreen(userId: id),
            );
          }),
        ]),
      ],
    );
  }

  @override
  void dispose() {
    router.dispose();
    refresh.dispose();
    auth.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: auth,
    child: MaterialApp.router(
      title: 'People Hub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          secondary: const Color(0xFF14B8A6),
          surface: const Color(0xFFF8FAFC),
          error: const Color(0xFFDC2626),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      routerConfig: router,
    ),
  );
}

class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(AuthBloc auth) {
    subscription = auth.stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<AuthState> subscription;

  @override
  void dispose() {
    subscription.cancel();
    super.dispose();
  }
}
