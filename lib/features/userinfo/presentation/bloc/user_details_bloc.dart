import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api.dart';
import '../../domain/entities/user.dart';
import '../../domain/usecases/user_usecases.dart';

sealed class UserDetailsEvent {}
class FetchUserDetails extends UserDetailsEvent {
  FetchUserDetails(this.id);
  final int id;
}
class UserDetailsState {
  const UserDetailsState({this.loading = false, this.user, this.error});
  final bool loading;
  final UserInfo? user;
  final String? error;
}
class UserDetailsBloc extends Bloc<UserDetailsEvent, UserDetailsState> {
  UserDetailsBloc(this.load) : super(const UserDetailsState()) {
    on<FetchUserDetails>((event, emit) async {
      emit(const UserDetailsState(loading: true));
      try {
        emit(UserDetailsState(user: await load(event.id)));
      } catch (error) {
        emit(UserDetailsState(error: readableApiError(error)));
      }
    });
  }
  final LoadUserDetails load;
}
