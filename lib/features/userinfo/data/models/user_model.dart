import '../../domain/entities/user.dart';

UserInfo userFromJson(Map<String, dynamic> json) {
  final address = json['address'];
  final addressMap = address is Map ? address : const {};
  final location = [
    addressMap['address'],
    addressMap['city'],
    addressMap['state'],
    addressMap['postalCode'],
  ].where((part) => part != null && part.toString().isNotEmpty).join(', ');

  return UserInfo(
    id: (json['id'] as num).toInt(),
    firstName: (json['firstName'] ?? '').toString(),
    lastName: (json['lastName'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    image: (json['image'] ?? '').toString(),
    phone: (json['phone'] ?? '').toString(),
    gender: (json['gender'] ?? '').toString(),
    address: location,
  );
}
