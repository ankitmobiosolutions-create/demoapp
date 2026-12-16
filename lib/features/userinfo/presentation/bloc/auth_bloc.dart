import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/api.dart';
import '../../domain/repositories/auth_repository.dart';

sealed class AuthEvent {}
class CheckSession extends AuthEvent {}
class SubmitLogin extends AuthEvent {
  SubmitLogin(this.username, this.password);
  final String username;
  final String password;
}
class SignOut extends AuthEvent {}

enum AuthStatus { checking, loggedOut, loading, loggedIn, error }
class AuthState {
  const AuthState(this.status, {this.message});
  final AuthStatus status;
  final String? message;
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this.repository) : super(const AuthState(AuthStatus.checking)) {
    on<CheckSession>((event, emit) async {
      emit(const AuthState(AuthStatus.checking));
      try {
        final loggedIn = await repository.hasSession();
        emit(AuthState(loggedIn ? AuthStatus.loggedIn : AuthStatus.loggedOut));
      } catch (error) {
        emit(AuthState(AuthStatus.error, message: 'Session check failed. Please retry.'));
      }
    });
    on<SubmitLogin>((event, emit) async {
      emit(const AuthState(AuthStatus.loading));
      try {
        await repository.login(username: event.username, password: event.password);
        emit(const AuthState(AuthStatus.loggedIn));
      } catch (error) {
        emit(AuthState(AuthStatus.error, message: readableApiError(error)));
      }
    });
    on<SignOut>((event, emit) async {
      try {
        await repository.logout();
        emit(const AuthState(AuthStatus.loggedOut));
      } catch (error) {
        emit(AuthState(AuthStatus.error, message: 'Unable to log out. Please retry.'));
      }
    });
  }
  final AuthRepository repository;
}
