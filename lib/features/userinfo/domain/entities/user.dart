class UserInfo {
  const UserInfo({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.image = '',
    this.phone = '',
    this.gender = '',
    this.address = '',
  });

  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String image;
  final String phone;
  final String gender;
  final String address;

  String get fullName => '$firstName $lastName'.trim();
}

class UserPage {
  const UserPage({required this.users, required this.total, required this.skip});
  final List<UserInfo> users;
  final int total;
  final int skip;
}
