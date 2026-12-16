import 'package:demoapp/features/userinfo/data/models/user_model.dart';
import 'package:demoapp/features/userinfo/domain/entities/user.dart';
import 'package:demoapp/features/userinfo/domain/repositories/user_repository.dart';
import 'package:demoapp/features/userinfo/domain/usecases/user_usecases.dart';
import 'package:demoapp/features/userinfo/presentation/bloc/users_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeUsers implements UserRepository {
  FakeUsers({this.fail = false});
  bool fail;
  @override
  Future<UserPage> fetchUsers({required int skip, int limit = 10}) async {
    if (fail) throw StateError('offline');
    return UserPage(
      users: List.generate(
        skip == 0 ? 10 : 2,
        (index) => UserInfo(id: skip + index + 1, firstName: 'Test',
          lastName: '${skip + index}', email: 'test@example.com'),
      ),
      total: 12,
      skip: skip,
    );
  }

  @override
  Future<UserInfo> fetchUser(int id) async =>
      UserInfo(id: id, firstName: 'Test', lastName: 'User', email: 'test@example.com');
}

void main() {
  test('maps user details including address', () {
    final result = userFromJson({
      'id': 4, 'firstName': 'Alex', 'lastName': 'Morgan',
      'email': 'alex@example.com',
      'address': {'city': 'Ahmedabad', 'state': 'Gujarat'},
    });
    expect(result.fullName, 'Alex Morgan');
    expect(result.address, 'Ahmedabad, Gujarat');
  });

  test('loads details from repository', () async {
    final result = await LoadUserDetails(FakeUsers())(3);
    expect(result.id, 3);
  });

  test('pagination appends without duplication', () async {
    final bloc = UsersBloc(LoadUsers(FakeUsers()));
    bloc.add(LoadFirstPage());
    await bloc.stream.firstWhere((state) => !state.loading && state.users.length == 10);
    bloc.add(LoadNextPage());
    final result = await bloc.stream.firstWhere((state) => state.users.length == 12);
    expect(result.hasMore, false);
    expect(result.users.map((user) => user.id).toSet().length, 12);
    await bloc.close();
  });

  test('repository failure emits retryable error', () async {
    final fake = FakeUsers(fail: true);
    final bloc = UsersBloc(LoadUsers(fake));
    bloc.add(LoadFirstPage());
    final failed = await bloc.stream.firstWhere((state) => state.error != null);
    expect(failed.users, isEmpty);
    fake.fail = false;
    bloc.add(LoadFirstPage());
    final succeeded = await bloc.stream.firstWhere((state) => state.users.length == 10);
    expect(succeeded.error, null);
    await bloc.close();
  });
}
