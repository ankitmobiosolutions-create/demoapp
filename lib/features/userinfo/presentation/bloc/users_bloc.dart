import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api.dart';
import '../../domain/entities/user.dart';
import '../../domain/usecases/user_usecases.dart';

sealed class UsersEvent {}
class LoadFirstPage extends UsersEvent {}
class LoadNextPage extends UsersEvent {}
class RefreshUsers extends UsersEvent {}

class UsersState {
  const UsersState({
    this.users = const [],
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.error,
  });
  final List<UserInfo> users;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final String? error;
}

class UsersBloc extends Bloc<UsersEvent, UsersState> {
  UsersBloc(this.loadUsers) : super(const UsersState()) {
    on<LoadFirstPage>((event, emit) => _loadInitial(emit));
    on<RefreshUsers>((event, emit) => _loadInitial(emit));
    on<LoadNextPage>((event, emit) async {
      if (state.loading || state.loadingMore || !state.hasMore || state.error != null) {
        return;
      }
      emit(UsersState(
        users: state.users,
        loadingMore: true,
        hasMore: state.hasMore,
      ));
      try {
        final page = await loadUsers(skip: state.users.length);
        final ids = state.users.map((user) => user.id).toSet();
        final fresh = page.users.where((user) => ids.add(user.id)).toList();
        final result = [...state.users, ...fresh];
        emit(UsersState(
          users: result,
          hasMore: page.users.isNotEmpty &&
              page.skip + page.users.length < page.total &&
              fresh.isNotEmpty,
        ));
      } catch (error) {
        emit(UsersState(
          users: state.users,
          hasMore: state.hasMore,
          error: readableApiError(error),
        ));
      }
    });
  }

  final LoadUsers loadUsers;

  Future<void> _loadInitial(Emitter<UsersState> emit) async {
    emit(const UsersState(loading: true));
    try {
      final page = await loadUsers(skip: 0);
      emit(UsersState(
        users: page.users,
        hasMore: page.users.isNotEmpty && page.users.length < page.total,
      ));
    } catch (error) {
      emit(UsersState(error: readableApiError(error)));
    }
  }
}
