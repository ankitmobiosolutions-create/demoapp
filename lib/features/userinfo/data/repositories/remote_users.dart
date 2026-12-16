import 'package:dio/dio.dart';

import '../../core/api.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/user_repository.dart';
import '../models/user_model.dart';

class RemoteUserRepository implements UserRepository {
  const RemoteUserRepository(this.dio);
  final Dio dio;

  @override
  Future<UserPage> fetchUsers({required int skip, int limit = 10}) async {
    final response = await dio.get<Map<String, dynamic>>(
      UserApiEndpoints.users,
      queryParameters: {'limit': limit, 'skip': skip},
    );
    final data = response.data!;
    final entries = (data['users'] as List<dynamic>? ?? const []);
    return UserPage(
      users: entries.map((item) => userFromJson(item as Map<String, dynamic>)).toList(),
      total: (data['total'] as num?)?.toInt() ?? 0,
      skip: (data['skip'] as num?)?.toInt() ?? skip,
    );
  }

  @override
  Future<UserInfo> fetchUser(int id) async {
    final response = await dio.get<Map<String, dynamic>>(UserApiEndpoints.user(id));
    return userFromJson(response.data!);
  }
}
