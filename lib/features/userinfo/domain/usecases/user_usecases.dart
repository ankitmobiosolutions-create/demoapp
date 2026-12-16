import '../entities/user.dart';
import '../repositories/user_repository.dart';

class LoadUsers {
  const LoadUsers(this.repository);
  final UserRepository repository;
  Future<UserPage> call({required int skip, int limit = 10}) =>
      repository.fetchUsers(skip: skip, limit: limit);
}

class LoadUserDetails {
  const LoadUserDetails(this.repository);
  final UserRepository repository;
  Future<UserInfo> call(int id) => repository.fetchUser(id);
}
