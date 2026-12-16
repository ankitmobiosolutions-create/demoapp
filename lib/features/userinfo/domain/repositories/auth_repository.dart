abstract class AuthRepository {
  Future<bool> hasSession();
  Future<void> login({required String username, required String password});
  Future<void> logout();
  Future<String?> token();
}
