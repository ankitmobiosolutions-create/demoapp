import '../entities/user.dart';

abstract class UserRepository {
  Future<UserPage> fetchUsers({required int skip, int limit = 10});
  Future<UserInfo> fetchUser(int id);
}
