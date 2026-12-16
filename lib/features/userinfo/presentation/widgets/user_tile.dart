import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../domain/entities/user.dart';

class UserTile extends StatelessWidget {
  const UserTile({required this.user, required this.onTap, super.key});
  final UserInfo user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: CircleAvatar(
          radius: 27,
          child: user.image.isEmpty
              ? const Icon(Icons.person_outline)
              : ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: user.image,
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const Icon(Icons.person_outline),
                  ),
                ),
        ),
        title: Text(user.fullName),
        subtitle: Text(user.email, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
